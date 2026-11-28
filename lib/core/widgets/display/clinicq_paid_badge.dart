import 'package:flutter/material.dart';
import '../../../app/theme/clinic_q_colors.dart';

/// Reusable badge indicating that a token or appointment has been paid.
class ClinicQPaidBadge extends StatelessWidget {
  final String label;
  final bool isCompact;

  const ClinicQPaidBadge({
    super.key,
    this.label = 'PAID',
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 6 : 8,
        vertical: isCompact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: ClinicQColors.successBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: ClinicQColors.successBorder.withOpacity(0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_rounded,
            size: isCompact ? 11 : 13,
            color: ClinicQColors.successIcon,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: ClinicQColors.successText,
              fontSize: isCompact ? 10 : 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
