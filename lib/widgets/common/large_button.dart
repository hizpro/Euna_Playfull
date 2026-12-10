import 'package:flutter/material.dart';

import '../../core/theme/dimensions.dart';

/// Large, forgiving tap target used throughout child mode.
class LargeButton extends StatelessWidget {
  const LargeButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.size = EunaDimensions.touchTargetLarge,
    this.radius = EunaDimensions.radiusButton,
    this.secondary = false,
    this.sublabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;
  final double radius;
  final bool secondary;
  final String? sublabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (secondary) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(size, size),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        child: _content(theme.colorScheme.onSurface),
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: Size(size, size),
        backgroundColor: backgroundColor ?? theme.colorScheme.primary,
        foregroundColor: foregroundColor ?? theme.colorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      child: _content(
        foregroundColor ?? theme.colorScheme.onPrimary,
      ),
    );
  }

  Widget _content(Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Icon(icon, size: 28, color: color),
          ),
        Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        if (sublabel != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              sublabel!,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
      ],
    );
  }
}
