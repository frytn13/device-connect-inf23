import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/camera_media_service.dart';

enum CameraMode { square, photo, video }

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  static const Color _accent = Color(0xFFFFD60A);

  List<CameraDescription> _cameras = [];
  CameraController? _controller;

  CameraMode _mode = CameraMode.photo;

  Future<void> _queue = Future<void>.value();

  bool _busy = false;
  bool _foreground = true;
  bool _disposed = false;
  bool _grid = false;
  bool _showExposure = false;

  String? _error;
  String? _lastPath;

  bool _lastVideo = false;
  bool _lastSaved = true;

  int _cameraIndex = 0;
  int _session = 0;

  double _minZoom = 1;
  double _maxZoom = 1;
  double _zoom = 1;
  double _gestureZoom = 1;

  double _minExposure = 0;
  double _maxExposure = 0;
  double _exposure = 0;

  double _photoRatio = 4 / 3;

  int _timerSeconds = 0;
  int _countdown = 0;

  FlashMode _flash = FlashMode.off;

  Offset? _focusPoint;

  Timer? _recordingTicker;
  final Stopwatch _recordingClock = Stopwatch();

  bool get _alive => mounted && !_disposed;

  bool get _ready => _controller?.value.isInitialized ?? false;

  bool get _recording => _controller?.value.isRecordingVideo ?? false;

  bool get _videoMode => _mode == CameraMode.video;

  bool get _canControl => _ready && !_busy && _foreground;

  double get _captureRatio => _mode == CameraMode.square ? 1 : _photoRatio;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _perform(_initializeCamera);
  }

  void _refresh() {
    if (_alive) {
      setState(() {});
    }
  }

  void _notice(String message) {
    if (!_alive) return;

    final messenger = ScaffoldMessenger.maybeOf(context);

    messenger?.hideCurrentSnackBar();

    messenger?.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _describeError(Object error) {
    if (error is CameraException) {
      switch (error.code) {
        case 'CameraAccessDenied':
        case 'CameraAccessDeniedWithoutPrompt':
        case 'CameraAccessRestricted':
          return 'Akses kamera ditolak. '
              'Izinkan kamera melalui pengaturan aplikasi.';

        case 'AudioAccessDenied':
        case 'AudioAccessDeniedWithoutPrompt':
        case 'AudioAccessRestricted':
          return 'Akses mikrofon ditolak. '
              'Izinkan mikrofon untuk merekam video.';

        default:
          return error.description ??
              'Kamera tidak dapat menjalankan perintah.';
      }
    }

    return error.toString();
  }

  void _enqueue(Future<void> Function() operation) {
    _queue = _queue.then((_) async {
      try {
        await operation();
      } catch (error) {
        _notice(_describeError(error));
      }
    });
  }

  void _perform(Future<void> Function() operation) {
    if (_busy || !_foreground || !_alive) return;

    _busy = true;
    _refresh();

    _enqueue(() async {
      try {
        if (_foreground && _alive) {
          await operation();
        }
      } finally {
        _busy = false;
        _refresh();
      }
    });
  }

  Future<void> _initializeCamera() async {
    if (!_foreground || !_alive) return;

    await _releaseCamera();

    if (!_foreground || !_alive) return;

    _error = null;
    _focusPoint = null;
    _showExposure = false;

    _minZoom = 1;
    _maxZoom = 1;
    _zoom = 1;

    _minExposure = 0;
    _maxExposure = 0;
    _exposure = 0;

    _refresh();

    CameraController? next;

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();

        if (_cameras.isEmpty) {
          throw StateError('Tidak ada kamera yang tersedia.');
        }

        final backIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
        );

        _cameraIndex = backIndex >= 0 ? backIndex : 0;
      }

      if (!_foreground || !_alive) return;

      final camera = CameraController(
        _cameras[_cameraIndex],
        ResolutionPreset.high,
        enableAudio: _videoMode,
      );

      next = camera;

      await camera.initialize();

      try {
        _minZoom = await camera.getMinZoomLevel();
        _maxZoom = await camera.getMaxZoomLevel();

        _zoom = 1.0.clamp(_minZoom, _maxZoom).toDouble();

        await camera.setZoomLevel(_zoom);
      } catch (_) {
        _minZoom = 1;
        _maxZoom = 1;
        _zoom = 1;
      }

      try {
        _minExposure = await camera.getMinExposureOffset();

        _maxExposure = await camera.getMaxExposureOffset();

        _exposure = 0.0.clamp(_minExposure, _maxExposure).toDouble();
      } catch (_) {
        _minExposure = 0;
        _maxExposure = 0;
        _exposure = 0;
      }

      try {
        await camera.setFlashMode(FlashMode.off);
      } catch (_) {
        // Kamera tertentu tidak mendukung flash.
      }

      _flash = camera.value.flashMode;

      if (!_foreground || !_alive) {
        await camera.dispose();
        return;
      }

      _controller = camera;

      _refresh();
    } catch (error) {
      _error = _describeError(error);

      if (next != null) {
        await next.dispose();
      }

      _refresh();
    }
  }

  Future<void> _releaseCamera() async {
    final camera = _controller;

    if (camera == null) return;

    try {
      if (camera.value.isRecordingVideo) {
        await _stopRecording(camera);
      }
    } finally {
      _recordingTicker?.cancel();
      _recordingClock.stop();

      _controller = null;
      _refresh();

      await camera.dispose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;

    final shouldSuspend =
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached ||
        (state == AppLifecycleState.inactive && _controller != null && !_busy);

    if (shouldSuspend && _foreground) {
      _foreground = false;
      _session++;

      _countdown = 0;

      _refresh();

      _enqueue(_releaseCamera);
    }

    if (state == AppLifecycleState.resumed && !_foreground) {
      _foreground = true;

      _refresh();

      _enqueue(() async {
        if (_alive && _foreground && _controller == null && _error == null) {
          await _initializeCamera();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _disposed = true;
    _foreground = false;
    _session++;

    _recordingTicker?.cancel();
    _recordingClock.stop();

    _enqueue(_releaseCamera);

    super.dispose();
  }

  void _changeMode(CameraMode mode) {
    if (_busy || _recording || _mode == mode) {
      return;
    }

    _perform(() async {
      await HapticFeedback.selectionClick();

      final audioChanged = _videoMode != (mode == CameraMode.video);

      _mode = mode;
      _countdown = 0;
      _focusPoint = null;

      _refresh();

      if (audioChanged || !_ready) {
        await _initializeCamera();
      }
    });
  }

  void _switchCamera() {
    if (!_canControl || _recording || _cameras.length < 2) {
      return;
    }

    _perform(() async {
      await HapticFeedback.selectionClick();

      final current = _cameras[_cameraIndex].lensDirection;

      final desired = current == CameraLensDirection.front
          ? CameraLensDirection.back
          : CameraLensDirection.front;

      final nextIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == desired,
      );

      _cameraIndex = nextIndex >= 0
          ? nextIndex
          : (_cameraIndex + 1) % _cameras.length;

      await _initializeCamera();
    });
  }

  void _changeFlash() {
    if (!_canControl || _recording) return;

    _perform(() async {
      final camera = _controller!;

      final modes = _videoMode
          ? [FlashMode.off, FlashMode.torch]
          : [FlashMode.off, FlashMode.auto, FlashMode.always, FlashMode.torch];

      final index = modes.indexOf(_flash);

      final next = modes[(index + 1) % modes.length];

      await camera.setFlashMode(next);

      _flash = next;

      await HapticFeedback.selectionClick();

      _refresh();
    });
  }

  IconData get _flashIcon {
    switch (_flash) {
      case FlashMode.off:
        return Icons.flash_off_rounded;

      case FlashMode.auto:
        return Icons.flash_auto_rounded;

      case FlashMode.always:
        return Icons.flash_on_rounded;

      case FlashMode.torch:
        return Icons.flashlight_on_rounded;
    }
  }

  void _changeTimer() {
    if (_busy || _recording || _videoMode) return;

    const values = [0, 3, 10];

    final index = values.indexOf(_timerSeconds);

    setState(() {
      _timerSeconds = values[(index + 1) % values.length];
    });

    unawaited(HapticFeedback.selectionClick());
  }

  void _changeRatio() {
    if (_busy || _mode != CameraMode.photo) return;

    setState(() {
      _photoRatio = _photoRatio == 4 / 3 ? 16 / 9 : 4 / 3;
    });

    unawaited(HapticFeedback.selectionClick());
  }

  String get _ratioLabel {
    if (_videoMode) return 'VIDEO';

    if (_mode == CameraMode.square) {
      return '1:1';
    }

    return _photoRatio == 4 / 3 ? '4:3' : '16:9';
  }

  void _setZoom(double value) {
    if (!_canControl) return;

    final next = value.clamp(_minZoom, _maxZoom).toDouble();

    if ((next - _zoom).abs() < 0.01) return;

    _perform(() async {
      await _controller!.setZoomLevel(next);

      _zoom = next;

      _refresh();
    });
  }

  void _setFocus(Offset point) {
    if (!_canControl) return;

    _perform(() async {
      final camera = _controller!;

      var supported = false;

      if (camera.value.focusPointSupported) {
        await camera.setFocusPoint(point);
        supported = true;
      }

      if (camera.value.exposurePointSupported) {
        await camera.setExposurePoint(point);
        supported = true;
      }

      if (supported) {
        _focusPoint = point;
        _refresh();

        await HapticFeedback.selectionClick();
      } else {
        _notice(
          'Fokus melalui sentuhan tidak didukung '
          'oleh kamera ini.',
        );
      }
    });
  }

  void _setExposure(double value) {
    if (!_canControl || _recording) return;

    _perform(() async {
      _exposure = await _controller!.setExposureOffset(value);

      _refresh();
    });
  }

  Future<void> _saveLastMedia() async {
    final path = _lastPath;

    if (path == null) return;

    if (_lastVideo) {
      await CameraMediaService.saveVideo(path);
    } else {
      await CameraMediaService.savePhoto(path);
    }

    _lastSaved = true;
    _refresh();

    _notice(
      _lastVideo ? 'Video tersimpan di galeri.' : 'Foto tersimpan di galeri.',
    );
  }

  Future<void> _rememberMedia(String path, {required bool isVideo}) async {
    final previous = _lastPath;
    final previousSaved = _lastSaved;

    _lastPath = path;
    _lastVideo = isVideo;
    _lastSaved = false;

    _refresh();

    if (previous != null && previous != path && previousSaved) {
      try {
        await File(previous).delete();
      } on FileSystemException {
        // Cache sebelumnya dapat dibersihkan oleh sistem.
      }
    }

    await _saveLastMedia();
  }

  Future<void> _takePhoto() async {
    final camera = _controller!;

    final session = _session;

    try {
      for (var remaining = _timerSeconds; remaining > 0; remaining--) {
        if (!_foreground || !_alive || session != _session) {
          return;
        }

        _countdown = remaining;
        _refresh();

        await Future<void>.delayed(const Duration(seconds: 1));
      }
    } finally {
      _countdown = 0;
      _refresh();
    }

    if (!_foreground || !_alive || session != _session) {
      return;
    }

    await HapticFeedback.mediumImpact();

    final raw = await camera.takePicture();

    final prepared = await CameraMediaService.preparePhoto(
      raw.path,
      _captureRatio,
    );

    if (prepared != raw.path) {
      try {
        await File(raw.path).delete();
      } on FileSystemException {
        // Tidak menghalangi penyimpanan foto.
      }
    }

    await _rememberMedia(prepared, isVideo: false);
  }

  Future<void> _startRecording() async {
    final camera = _controller!;

    await camera.startVideoRecording(enablePersistentRecording: false);

    _recordingClock
      ..reset()
      ..start();

    _recordingTicker?.cancel();

    _recordingTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refresh(),
    );

    _refresh();

    await HapticFeedback.mediumImpact();
  }

  Future<void> _stopRecording(CameraController camera) async {
    final video = await camera.stopVideoRecording();

    _recordingTicker?.cancel();
    _recordingClock.stop();

    _refresh();

    await _rememberMedia(video.path, isVideo: true);
  }

  String get _recordingTime {
    final elapsed = _recordingClock.elapsed;

    final hours = elapsed.inHours.toString().padLeft(2, '0');

    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');

    return elapsed.inHours > 0
        ? '$hours:$minutes:$seconds'
        : '$minutes:$seconds';
  }

  void _shutter() {
    if (!_canControl) return;

    if (!_lastSaved && !_recording) {
      _notice(
        'Simpan kembali hasil sebelumnya '
        'melalui tombol galeri.',
      );
      return;
    }

    _perform(() async {
      if (_videoMode) {
        if (_recording) {
          await _stopRecording(_controller!);
          await HapticFeedback.mediumImpact();
        } else {
          await _startRecording();
        }
      } else {
        await _takePhoto();
      }
    });
  }

  void _openGallery() {
    if (_busy || _recording) return;

    _perform(() async {
      if (!_lastSaved) {
        await _saveLastMedia();
      } else {
        await CameraMediaService.openGallery();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: !_busy && !_recording,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.black,
        ),
        child: Theme(
          data: ThemeData.dark(useMaterial3: true),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: SafeArea(
              child: Column(
                children: [
                  _buildToolbar(),

                  Expanded(child: _buildPreview()),

                  _buildAdjustmentPanel(),

                  _buildModeSelector(),

                  _buildBottomControls(),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar() {
    final locked = _busy || _recording;

    return SizedBox(
      height: 60,
      child: Row(
        children: [
          _toolButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Kembali',
            onPressed: locked ? null : () => Navigator.of(context).maybePop(),
          ),

          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _toolButton(
                    icon: _flashIcon,
                    tooltip: 'Flash: ${_flash.name}',
                    active: _flash != FlashMode.off,
                    onPressed: locked || !_ready ? null : _changeFlash,
                  ),

                  _toolButton(
                    icon: _timerSeconds == 0
                        ? Icons.timer_off_rounded
                        : Icons.timer_rounded,
                    tooltip: 'Timer: $_timerSeconds detik',
                    active: _timerSeconds > 0,
                    onPressed: locked || _videoMode ? null : _changeTimer,
                  ),

                  _toolButton(
                    icon: _grid
                        ? Icons.grid_on_rounded
                        : Icons.grid_off_rounded,
                    tooltip: 'Grid',
                    active: _grid,
                    onPressed: _busy
                        ? null
                        : () {
                            setState(() {
                              _grid = !_grid;
                            });
                          },
                  ),

                  _toolButton(
                    icon: Icons.exposure_rounded,
                    tooltip: 'Exposure',
                    active: _showExposure,
                    onPressed: locked || !_ready || _minExposure == _maxExposure
                        ? null
                        : () {
                            setState(() {
                              _showExposure = !_showExposure;
                            });
                          },
                  ),

                  TextButton(
                    onPressed: locked || _mode != CameraMode.photo
                        ? null
                        : _changeRatio,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: Text(_ratioLabel),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    bool active = false,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      color: active ? _accent : Colors.white,
      disabledColor: Colors.white24,
      icon: Icon(icon),
    );
  }

  Widget _buildPreview() {
    final camera = _controller;

    if (camera == null || !camera.value.isInitialized) {
      if (_error != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography_rounded,
                  color: Colors.white54,
                  size: 48,
                ),

                const SizedBox(height: 16),

                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),

                const SizedBox(height: 20),

                FilledButton(
                  onPressed: _busy ? null : () => _perform(_initializeCamera),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }

      return const Center(child: CircularProgressIndicator(color: _accent));
    }

    return ValueListenableBuilder<CameraValue>(
      valueListenable: camera,
      builder: (context, value, child) {
        final orientation =
            value.recordingOrientation ?? value.deviceOrientation;

        final portrait =
            orientation == DeviceOrientation.portraitUp ||
            orientation == DeviceOrientation.portraitDown;

        final previewRatio = portrait
            ? 1 / value.aspectRatio
            : value.aspectRatio;

        return Center(
          child: AspectRatio(
            aspectRatio: previewRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,

                  onTapUp: (details) {
                    final point = Offset(
                      (details.localPosition.dx / constraints.maxWidth)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                      (details.localPosition.dy / constraints.maxHeight)
                          .clamp(0.0, 1.0)
                          .toDouble(),
                    );

                    _setFocus(point);
                  },

                  onScaleStart: (_) {
                    _gestureZoom = _zoom;
                  },

                  onScaleUpdate: (details) {
                    if (details.pointerCount > 1) {
                      _setZoom(_gestureZoom * details.scale);
                    }
                  },

                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(camera),

                      IgnorePointer(
                        child: CustomPaint(
                          painter: _CameraGuidePainter(
                            grid: _grid,
                            focus: _focusPoint,
                            cropRatio: _videoMode
                                ? null
                                : portrait
                                ? 1 / _captureRatio
                                : _captureRatio,
                          ),
                        ),
                      ),

                      if (_recording)
                        Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            margin: const EdgeInsets.all(14),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _recordingTime,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),

                      if (_countdown > 0)
                        Center(
                          child: Text(
                            '$_countdown',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 96,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 12),
                              ],
                            ),
                          ),
                        ),

                      if (_busy && _countdown == 0)
                        const Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: _accent,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                        ),

                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: _buildZoomControls(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildZoomControls() {
    final options = <double>{
      _minZoom,

      if (_minZoom <= 1 && _maxZoom >= 1) 1,

      if (_minZoom <= 2 && _maxZoom >= 2) 2,

      if (_minZoom <= 3 && _maxZoom >= 3) 3,
    }.toList()..sort();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in options)
            TextButton(
              onPressed: _canControl ? () => _setZoom(option) : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(40, 40),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                foregroundColor: (_zoom - option).abs() < 0.05
                    ? _accent
                    : Colors.white,
              ),
              child: Text(
                '${option.toStringAsFixed(option == option.roundToDouble() ? 0 : 1)}x',
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '${_zoom.toStringAsFixed(1)}x',
              style: const TextStyle(
                color: _accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdjustmentPanel() {
    if (!_showExposure || !_ready || _minExposure == _maxExposure) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.exposure_rounded, color: _accent),

          Expanded(
            child: Slider(
              min: _minExposure,
              max: _maxExposure,
              value: _exposure.clamp(_minExposure, _maxExposure).toDouble(),
              activeColor: _accent,
              onChanged: _busy || _recording
                  ? null
                  : (value) {
                      setState(() {
                        _exposure = value;
                      });
                    },
              onChangeEnd: _setExposure,
            ),
          ),

          SizedBox(
            width: 50,
            child: Text(
              _exposure.toStringAsFixed(1),
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return SizedBox(
      height: 56,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in CameraMode.values)
              TextButton(
                onPressed: _busy || _recording ? null : () => _changeMode(mode),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: TextStyle(
                    color: _mode == mode ? _accent : Colors.white70,
                    fontSize: 13,
                    fontWeight: _mode == mode
                        ? FontWeight.w700
                        : FontWeight.w500,
                    letterSpacing: 1,
                  ),
                  child: Text(mode.name.toUpperCase()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    final enabled = _canControl;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: IconButton(
              tooltip: _lastSaved ? 'Buka galeri' : 'Coba simpan kembali',
              onPressed: _busy || _recording ? null : _openGallery,
              icon: !_lastSaved
                  ? const Icon(Icons.save_rounded, color: _accent)
                  : _lastPath != null && !_lastVideo
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(_lastPath!),
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        cacheWidth: 128,
                        errorBuilder: (context, error, stack) {
                          return const Icon(
                            Icons.photo_library_rounded,
                            color: Colors.white,
                          );
                        },
                      ),
                    )
                  : Icon(
                      _lastVideo
                          ? Icons.videocam_rounded
                          : Icons.photo_library_rounded,
                      color: Colors.white,
                    ),
            ),
          ),

          Semantics(
            button: true,
            enabled: enabled,
            label: _videoMode
                ? _recording
                      ? 'Hentikan perekaman'
                      : 'Mulai perekaman'
                : 'Ambil foto',
            child: InkResponse(
              onTap: enabled ? _shutter : null,
              radius: 44,
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: enabled ? Colors.white : Colors.white38,
                    width: 3,
                  ),
                ),
                alignment: Alignment.center,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeInOut,
                  width: _recording ? 32 : 68,
                  height: _recording ? 32 : 68,
                  decoration: BoxDecoration(
                    color: !enabled
                        ? Colors.white38
                        : _videoMode
                        ? Colors.red
                        : Colors.white,
                    borderRadius: BorderRadius.circular(_recording ? 7 : 40),
                  ),
                ),
              ),
            ),
          ),

          SizedBox(
            width: 58,
            height: 58,
            child: IconButton(
              tooltip: 'Ganti kamera',
              onPressed: enabled && !_recording && _cameras.length > 1
                  ? _switchCamera
                  : null,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white12,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.cameraswitch_rounded, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraGuidePainter extends CustomPainter {
  const _CameraGuidePainter({
    required this.grid,
    required this.focus,
    required this.cropRatio,
  });

  final bool grid;
  final Offset? focus;
  final double? cropRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;

    var frame = full;

    final ratio = cropRatio;

    if (ratio != null && size.height > 0) {
      final current = size.width / size.height;

      if (current > ratio) {
        final width = size.height * ratio;

        frame = Rect.fromLTWH((size.width - width) / 2, 0, width, size.height);
      } else {
        final height = size.width / ratio;

        frame = Rect.fromLTWH(
          0,
          (size.height - height) / 2,
          size.width,
          height,
        );
      }

      final mask = Paint()..color = Colors.black.withValues(alpha: 0.58);

      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(full)
        ..addRect(frame);

      canvas.drawPath(path, mask);
    }

    if (grid) {
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..strokeWidth = 0.8;

      for (var i = 1; i < 3; i++) {
        final x = frame.left + frame.width * i / 3;

        final y = frame.top + frame.height * i / 3;

        canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), paint);

        canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), paint);
      }
    }

    if (focus != null) {
      final center = Offset(focus!.dx * size.width, focus!.dy * size.height);

      final rect = Rect.fromCenter(center: center, width: 64, height: 64);

      final paint = Paint()
        ..color = const Color(0xFFFFD60A)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(4)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CameraGuidePainter oldDelegate) {
    return grid != oldDelegate.grid ||
        focus != oldDelegate.focus ||
        cropRatio != oldDelegate.cropRatio;
  }
}
