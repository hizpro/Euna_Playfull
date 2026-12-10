import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/dimensions.dart';

/// A larger, more touch-friendly switch than Material's default.
class ToggleSwitch extends StatelessWidget {
  const ToggleSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.subtitle,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    if (label == null) {
      return _switch(context);
    }
    return InkWell(
      onTap: onChanged == null
          ? null
          : () => onChanged!(!value),
      borderRadius: BorderRadius.circular(EunaDimensions.radiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label!, style: Theme.of(context).textTheme.titleMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            _switch(context),
          ],
        ),
      ),
    );
  }

  Widget _switch(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 36,
      child: FittedBox(
        child: Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeColor: EunaColors.mintDeep,
        ),
      ),
    );
  }
}
