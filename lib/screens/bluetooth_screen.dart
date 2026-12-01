import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/bluetooth_device.dart';
import '../services/device_service.dart';

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen>
    with WidgetsBindingObserver {
  BluetoothSnapshot? _snapshot;

  Timer? _pollTimer;

  bool _busy = false;
  bool _refreshing = false;

  String? _loadError;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _startPolling();
  }

  void _startPolling() {
    _pollTimer?.cancel();

    unawaited(_refresh());

    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_busy) {
        unawaited(_refresh());
      }
    });
  }

  String _describeError(Object error) {
    if (error is PlatformException) {
      return error.message ?? 'Operasi Bluetooth gagal.';
    }

    if (error is MissingPluginException) {
      return 'Fitur Bluetooth hanya tersedia '
          'pada perangkat Android.';
    }

    return error.toString();
  }

  Future<void> _refresh() async {
    if (!mounted || _refreshing) return;

    _refreshing = true;

    try {
      final snapshot = await DeviceService.bluetoothSnapshot();

      if (!mounted) return;

      setState(() {
        _snapshot = snapshot;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = _describeError(error);
      });
    } finally {
      _refreshing = false;
    }
  }

  void _notice(String message) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !mounted) return;

    setState(() {
      _busy = true;
    });

    try {
      await HapticFeedback.selectionClick();

      await action();
    } catch (error) {
      _notice(_describeError(error));
    } finally {
      if (mounted) {
        await _refresh();
      }

      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _requestPermission() {
    _run(() async {
      final granted = await DeviceService.requestBluetoothPermission();

      if (!granted) {
        _notice('Izin perangkat sekitar belum diberikan.');
      }
    });
  }

  Future<void> _changeBluetooth(bool enabled) async {
    final snapshot = _snapshot;

    if (snapshot == null || _busy) return;

    if (enabled) {
      await _run(DeviceService.enableBluetooth);
      return;
    }

    if (!snapshot.canDisableDirectly) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            icon: const Icon(Icons.bluetooth_disabled_rounded),
            title: const Text('Nonaktifkan Bluetooth?'),
            content: const Text(
              'Android membatasi aplikasi untuk '
              'mematikan Bluetooth secara langsung. '
              'Lanjutkan melalui pengaturan sistem.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Lanjutkan'),
              ),
            ],
          );
        },
      );

      if (!mounted || confirmed != true) {
        return;
      }
    }

    await _run(DeviceService.disableBluetooth);
  }

  void _toggleScan() {
    final snapshot = _snapshot;

    if (snapshot == null || _busy) return;

    _run(
      snapshot.scanning
          ? DeviceService.stopBluetoothScan
          : DeviceService.startBluetoothScan,
    );
  }

  void _pair(BluetoothDeviceInfo device) {
    _run(() => DeviceService.pairBluetoothDevice(device.address));
  }

  void _connect(BluetoothDeviceInfo device, String transport) {
    _run(() => DeviceService.connectBluetoothDevice(device.address, transport));
  }

  void _disconnect(BluetoothDeviceInfo device) {
    _run(() => DeviceService.disconnectBluetoothDevice(device.address));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _pollTimer?.cancel();
    }
  }

  Future<void> _stopScanSafely() async {
    try {
      await DeviceService.stopBluetoothScan();
    } catch (_) {
      // Activity Android mungkin sudah ditutup.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _pollTimer?.cancel();

    unawaited(_stopScanSafely());

    super.dispose();
  }

  String _adapterLabel(BluetoothSnapshot snapshot) {
    if (!snapshot.permissionGranted) {
      return 'Izin belum diberikan';
    }

    switch (snapshot.state) {
      case 'on':
        return 'Aktif';

      case 'turningOn':
        return 'Sedang mengaktifkan...';

      case 'turningOff':
        return 'Sedang menonaktifkan...';

      default:
        return 'Tidak aktif';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.surface,
                    Color.alphaBlend(
                      scheme.primaryContainer.withValues(alpha: 0.30),
                      scheme.surface,
                    ),
                    Color.alphaBlend(
                      scheme.tertiaryContainer.withValues(alpha: 0.35),
                      scheme.surface,
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              top: -100,
              right: -100,
              child: IgnorePointer(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.25),
                        scheme.primary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      _buildHeader(theme, scheme),

                      Expanded(child: _buildContent(theme, scheme)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              backgroundColor: scheme.surfaceContainerHighest,
              foregroundColor: scheme.onSurface,
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              'Device Connect',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),

          IconButton(
            tooltip: 'Pengaturan Bluetooth Android',
            onPressed: _busy
                ? null
                : () => _run(DeviceService.openBluetoothSettings),
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ThemeData theme, ColorScheme scheme) {
    final snapshot = _snapshot;

    if (snapshot == null && _loadError == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final connected =
        snapshot?.devices
            .where((device) => device.isAnyConnected || device.isConnecting)
            .toList() ??
        <BluetoothDeviceInfo>[];

    final paired =
        snapshot?.devices
            .where(
              (device) =>
                  device.isPaired &&
                  !device.isAnyConnected &&
                  !device.isConnecting,
            )
            .toList() ??
        <BluetoothDeviceInfo>[];

    final available =
        snapshot?.devices
            .where(
              (device) =>
                  !device.isPaired &&
                  !device.isAnyConnected &&
                  !device.isConnecting,
            )
            .toList() ??
        <BluetoothDeviceInfo>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        Text(
          'Bluetooth.',
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            color: scheme.primary,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Temukan dan kelola perangkat '
          'Bluetooth di sekitar.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 28),

        if (_loadError != null)
          _buildMessage(scheme, _loadError!, isError: true),

        if (snapshot == null)
          FilledButton(onPressed: _refresh, child: const Text('Coba lagi'))
        else if (!snapshot.supported)
          _buildMessage(scheme, 'Perangkat ini tidak mendukung Bluetooth.')
        else ...[
          _buildPowerCard(theme, scheme, snapshot),

          const SizedBox(height: 20),

          if (!snapshot.permissionGranted)
            _buildPermissionCard(theme, scheme)
          else if (!snapshot.enabled)
            _buildDisabledState(theme, scheme)
          else ...[
            _buildScanCard(theme, scheme, snapshot),

            if (snapshot.scanMessage.isNotEmpty) ...[
              const SizedBox(height: 12),

              _buildMessage(scheme, snapshot.scanMessage, isError: true),
            ],

            const SizedBox(height: 28),

            _buildSection(
              title: 'Koneksi aktif',
              emptyMessage: 'Tidak ada koneksi yang terpantau.',
              devices: connected,
              snapshot: snapshot,
              theme: theme,
              scheme: scheme,
            ),

            const SizedBox(height: 24),

            _buildSection(
              title: 'Perangkat dipasangkan',
              emptyMessage: 'Belum ada perangkat dipasangkan.',
              devices: paired,
              snapshot: snapshot,
              theme: theme,
              scheme: scheme,
            ),

            const SizedBox(height: 24),

            _buildSection(
              title: 'Perangkat tersedia',
              emptyMessage: snapshot.scanning
                  ? 'Sedang mencari perangkat...'
                  : 'Tekan Pindai untuk mencari '
                        'perangkat di sekitar.',
              devices: available,
              snapshot: snapshot,
              theme: theme,
              scheme: scheme,
            ),

            const SizedBox(height: 24),

            _buildMessage(
              scheme,
              'Koneksi BLE menggunakan GATT. '
              'Koneksi Classic menggunakan SPP. '
              'Untuk audio, keyboard, mouse, dan '
              'gamepad, gunakan pengaturan sistem '
              'jika profil koneksinya tidak '
              'dapat dikelola aplikasi.',
            ),
          ],
        ],

        const SizedBox(height: 28),

        Text(
          '© 2026-INF23',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildPowerCard(
    ThemeData theme,
    ColorScheme scheme,
    BluetoothSnapshot snapshot,
  ) {
    final enabled = snapshot.enabled;

    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: scheme.onPrimaryContainer.withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  enabled
                      ? Icons.bluetooth_rounded
                      : Icons.bluetooth_disabled_rounded,
                  color: scheme.onPrimary,
                  size: 28,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bluetooth',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _adapterLabel(snapshot),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),

              Switch(
                value: enabled,
                onChanged:
                    _busy ||
                        snapshot.transitioning ||
                        !snapshot.permissionGranted
                    ? null
                    : _changeBluetooth,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionCard(ThemeData theme, ColorScheme scheme) {
    return _surfaceCard(
      scheme: scheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline_rounded, size: 32, color: scheme.primary),

          const SizedBox(height: 14),

          Text('Izin perangkat sekitar', style: theme.textTheme.titleLarge),

          const SizedBox(height: 8),

          Text(
            'Device Connect membutuhkan izin '
            'Bluetooth untuk menemukan dan '
            'menghubungkan perangkat.',
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _busy ? null : _requestPermission,
            icon: const Icon(Icons.bluetooth_rounded),
            label: const Text('Berikan izin'),
          ),

          TextButton(
            onPressed: _busy ? null : () => _run(DeviceService.openAppSettings),
            child: const Text('Buka pengaturan izin aplikasi'),
          ),
        ],
      ),
    );
  }

  Widget _buildDisabledState(ThemeData theme, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 12),
      child: Column(
        children: [
          Icon(
            Icons.bluetooth_disabled_rounded,
            size: 68,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
          ),

          const SizedBox(height: 20),

          Text(
            'Bluetooth tidak aktif',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          Text(
            'Aktifkan Bluetooth untuk mencari '
            'dan menghubungkan perangkat.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          FilledButton(
            onPressed: _busy ? null : () => _changeBluetooth(true),
            child: const Text('Aktifkan Bluetooth'),
          ),
        ],
      ),
    );
  }

  Widget _buildScanCard(
    ThemeData theme,
    ColorScheme scheme,
    BluetoothSnapshot snapshot,
  ) {
    final connecting = snapshot.devices.any((device) => device.isConnecting);

    String subtitle;

    switch (snapshot.scanStage) {
      case 'classic':
        subtitle = 'Memindai Bluetooth Classic...';
        break;

      case 'switching':
        subtitle = 'Menyiapkan BLE scan...';
        break;

      case 'ble':
        subtitle = 'Memindai Bluetooth Low Energy...';
        break;

      default:
        subtitle = 'Classic dan Bluetooth Low Energy';
    }

    return _surfaceCard(
      scheme: scheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cari perangkat',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              FilledButton.icon(
                onPressed: _busy || connecting ? null : _toggleScan,
                icon: Icon(
                  snapshot.scanning
                      ? Icons.stop_rounded
                      : Icons.refresh_rounded,
                ),
                label: Text(snapshot.scanning ? 'Stop' : 'Pindai'),
              ),
            ],
          ),

          if (snapshot.scanning) ...[
            const SizedBox(height: 16),

            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required String emptyMessage,
    required List<BluetoothDeviceInfo> devices,
    required BluetoothSnapshot snapshot,
    required ThemeData theme,
    required ColorScheme scheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${devices.length}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (devices.isEmpty)
          _buildMessage(scheme, emptyMessage)
        else
          for (final device in devices)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildDeviceCard(theme, scheme, snapshot, device),
            ),
      ],
    );
  }

  Widget _buildDeviceCard(
    ThemeData theme,
    ColorScheme scheme,
    BluetoothSnapshot snapshot,
    BluetoothDeviceInfo device,
  ) {
    final locked = _busy || device.isPairing || device.isConnecting;

    final canConnect = !locked && !snapshot.hasAppConnection;

    final details = [
      device.type,
      if (device.rssi != null) '${device.rssi} dBm',
      device.statusLabel,
    ].join(' · ');

    return _surfaceCard(
      scheme: scheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  device.isAnyConnected
                      ? Icons.bluetooth_connected_rounded
                      : Icons.bluetooth_rounded,
                  color: scheme.onSecondaryContainer,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      details,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: device.isAnyConnected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      device.address,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              if (device.isConnecting || device.isPairing)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
            ],
          ),

          if (device.error != null && device.error!.isNotEmpty) ...[
            const SizedBox(height: 12),

            Text(
              device.error!,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (device.isConnected || device.isConnecting)
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _disconnect(device),
                  icon: const Icon(Icons.link_off_rounded),
                  label: Text(device.isConnecting ? 'Batalkan' : 'Putuskan'),
                )
              else ...[
                if (!device.isPaired)
                  OutlinedButton(
                    onPressed: locked ? null : () => _pair(device),
                    child: const Text('Pairing'),
                  ),

                if (device.supportsGatt)
                  FilledButton.tonal(
                    onPressed: canConnect
                        ? () => _connect(device, 'gatt')
                        : null,
                    child: const Text('Hubungkan BLE'),
                  ),

                if (device.supportsSpp)
                  FilledButton.tonal(
                    onPressed: canConnect
                        ? () => _connect(device, 'spp')
                        : null,
                    child: const Text('Hubungkan SPP'),
                  ),
              ],

              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(DeviceService.openBluetoothSettings),
                child: const Text('Pengaturan sistem'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _surfaceCard({required ColorScheme scheme, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: child,
    );
  }

  Widget _buildMessage(
    ColorScheme scheme,
    String message, {
    bool isError = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError
            ? scheme.errorContainer
            : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.info_outline_rounded,
            size: 20,
            color: isError ? scheme.onErrorContainer : scheme.onSurfaceVariant,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isError
                    ? scheme.onErrorContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
