import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';

/// A soft rounded card used for playlists / videos / parent dashboard tiles.
class EunaCard extends StatelessWidget {
  const EunaCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.background,
    this.radius = EunaDimensions.radiusCard,
    this.elevation = 0,
    this.border,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final List<Color>? gradient;
  final Color? background;
  final double radius;
  final double elevation;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: gradient != null
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient!,
                  )
                : null,
            color: background ?? EunaColors.warmCreamDeep,
            borderRadius: BorderRadius.circular(radius),
            border: border,
          ),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
