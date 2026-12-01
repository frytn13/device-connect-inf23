import 'dart:ui';

import 'package:material_ui/material_ui.dart';

class FeatureButton extends StatelessWidget {
  const FeatureButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.containerColor,
    required this.foregroundColor,
    required this.accentColor,
    required this.onAccentColor,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color containerColor;
  final Color foregroundColor;
  final Color accentColor;
  final Color onAccentColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final isDark = scheme.brightness == Brightness.dark;

    final borderRadius = BorderRadius.circular(32);

    return SizedBox(
      width: double.infinity,
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: ElevatedButton(
            onPressed: onPressed,
            style: ButtonStyle(
              elevation: const WidgetStatePropertyAll<double>(0),
              shadowColor: const WidgetStatePropertyAll(Colors.transparent),
              surfaceTintColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
              backgroundColor: WidgetStatePropertyAll(
                containerColor.withValues(alpha: isDark ? 0.82 : 0.76),
              ),
              foregroundColor: WidgetStatePropertyAll(foregroundColor),
              minimumSize: const WidgetStatePropertyAll(Size(0, 164)),
              padding: const WidgetStatePropertyAll(EdgeInsets.all(20)),
              animationDuration: const Duration(milliseconds: 220),
              shape: WidgetStateProperty.resolveWith<OutlinedBorder>((states) {
                final pressed = states.contains(WidgetState.pressed);

                return RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(pressed ? 22 : 32),
                );
              }),
              side: WidgetStatePropertyAll(
                BorderSide(color: foregroundColor.withValues(alpha: 0.12)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: foregroundColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 30, color: foregroundColor),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: foregroundColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: foregroundColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.arrow_outward_rounded,
                        color: onAccentColor,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
