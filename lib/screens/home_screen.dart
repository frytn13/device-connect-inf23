import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/feature_button.dart';
import 'bluetooth_screen.dart';
import 'camera_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isOpening = false;

  Future<void> _openFeature(Widget screen) async {
    if (_isOpening) return;

    setState(() {
      _isOpening = true;
    });

    try {
      await HapticFeedback.lightImpact();

      if (!mounted) return;

      await Navigator.of(context)
          .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Fitur tidak dapat dibuka.')),
        );
    } finally {
      if (mounted) {
        setState(() {
          _isOpening = false;
        });
      }
    }
  }

  void _selectTheme(ThemeMode mode) {
    if (widget.themeMode == mode) return;

    HapticFeedback.selectionClick();

    widget.onThemeChanged(mode);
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
                      scheme.primaryContainer.withValues(alpha: 0.35),
                      scheme.surface,
                    ),

                    Color.alphaBlend(
                      scheme.tertiaryContainer.withValues(alpha: 0.30),
                      scheme.surface,
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              top: -100,
              right: -90,
              child: _BackgroundGlow(color: scheme.primary, size: 320),
            ),

            Positioned(
              bottom: 40,
              left: -120,
              child: _BackgroundGlow(color: scheme.tertiary, size: 340),
            ),

            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildHeader(theme, scheme),

                                    const SizedBox(height: 36),

                                    _buildHeading(theme, scheme),

                                    const SizedBox(height: 32),

                                    FeatureButton(
                                      title: 'Kamera',

                                      subtitle: 'Ambil foto dan rekam video',

                                      icon: Icons.photo_camera_rounded,

                                      containerColor: scheme.primaryContainer,

                                      foregroundColor:
                                          scheme.onPrimaryContainer,

                                      accentColor: scheme.primary,

                                      onAccentColor: scheme.onPrimary,

                                      onPressed: _isOpening
                                          ? null
                                          : () => _openFeature(
                                              const CameraScreen(),
                                            ),
                                    ),

                                    const SizedBox(height: 16),

                                    FeatureButton(
                                      title: 'Bluetooth',

                                      subtitle:
                                          'Temukan dan hubungkan perangkat',

                                      icon: Icons.bluetooth_rounded,

                                      containerColor: scheme.tertiaryContainer,

                                      foregroundColor:
                                          scheme.onTertiaryContainer,

                                      accentColor: scheme.tertiary,

                                      onAccentColor: scheme.onTertiary,

                                      onPressed: _isOpening
                                          ? null
                                          : () => _openFeature(
                                              const BluetoothScreen(),
                                            ),
                                    ),

                                    const SizedBox(height: 32),
                                  ],
                                ),

                                _buildFooter(theme, scheme),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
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
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,

        crossAxisAlignment: WrapCrossAlignment.center,

        spacing: 12,
        runSpacing: 12,

        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(5),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius: BorderRadius.circular(17),

                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),

                child: Image.asset(
                  'assets/images/ukmc_logo.png',

                  fit: BoxFit.contain,

                  semanticLabel: 'Logo Universitas Katolik Musi Charitas',

                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.school_rounded,
                      color: scheme.primary,
                      size: 28,
                    );
                  },
                ),
              ),

              const SizedBox(width: 12),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                mainAxisSize: MainAxisSize.min,

                children: [
                  Text(
                    'UKMC',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: scheme.onSurface,
                    ),
                  ),

                  Text(
                    'INF23',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),

          _buildThemeSwitcher(scheme),
        ],
      ),
    );
  }

  Widget _buildThemeSwitcher(ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.all(4),

      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),

        borderRadius: BorderRadius.circular(32),

        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildThemeButton(
            scheme: scheme,
            mode: ThemeMode.system,
            icon: Icons.brightness_auto_rounded,
            tooltip: 'Ikuti tema sistem',
          ),

          _buildThemeButton(
            scheme: scheme,
            mode: ThemeMode.light,
            icon: Icons.light_mode_rounded,
            tooltip: 'Mode terang',
          ),

          _buildThemeButton(
            scheme: scheme,
            mode: ThemeMode.dark,
            icon: Icons.dark_mode_rounded,
            tooltip: 'Mode gelap',
          ),
        ],
      ),
    );
  }

  Widget _buildThemeButton({
    required ColorScheme scheme,
    required ThemeMode mode,
    required IconData icon,
    required String tooltip,
  }) {
    final isSelected = widget.themeMode == mode;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),

      curve: Curves.easeInOut,

      decoration: BoxDecoration(
        color: isSelected ? scheme.primary : Colors.transparent,

        borderRadius: BorderRadius.circular(isSelected ? 16 : 24),
      ),

      child: Semantics(
        selected: isSelected,

        child: IconButton(
          tooltip: tooltip,

          onPressed: () => _selectTheme(mode),

          iconSize: 21,

          color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant,

          icon: Icon(icon),
        ),
      ),
    );
  }

  Widget _buildHeading(ThemeData theme, ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'Device',
          style: theme.textTheme.displayMedium?.copyWith(
            color: scheme.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: -2,
            height: 1.05,
          ),
        ),

        Text(
          'Connect.',
          style: theme.textTheme.displayMedium?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: -2,
            height: 1.05,
          ),
        ),

        const SizedBox(height: 14),

        Text(
          'Akses fitur perangkat dengan mudah.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(ThemeData theme, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),

      child: Text(
        '© 2026-INF23',

        textAlign: TextAlign.center,

        style: theme.textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,

        decoration: BoxDecoration(
          shape: BoxShape.circle,

          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
