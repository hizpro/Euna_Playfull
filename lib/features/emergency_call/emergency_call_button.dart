import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/colors.dart';
import '../../widgets/common/large_button.dart';
import 'emergency_call_controller.dart';

/// Parent-controlled emergency call shortcut. Renders nothing unless the
/// parent has enabled it and registered an active contact.
final emergencyCallEnabledProvider = StateProvider<bool>((ref) => false);

final emergencyContactProvider = StateProvider<String?>((ref) => null);

class EmergencyCallButton extends ConsumerWidget {
  const EmergencyCallButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(emergencyCallEnabledProvider);
    final phone = ref.watch(emergencyContactProvider);
    if (!enabled || phone == null) return const SizedBox.shrink();
    return LargeButton(
      label: 'Telepon',
      icon: Icons.phone_in_talk,
      backgroundColor: EunaColors.coralDeep,
      foregroundColor: EunaColors.warmCream,
      size: 56,
      onPressed: () async {
        await ref
            .read(emergencyCallControllerProvider.notifier)
            .launch(phone);
      },
    );
  }
}
