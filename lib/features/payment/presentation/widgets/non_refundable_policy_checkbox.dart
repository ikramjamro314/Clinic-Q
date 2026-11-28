import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';

/// Compact, accessible checkbox card for non-refundable payment policy consent.
/// Designed to fit comfortably above the fold without causing page overflow.
class NonRefundablePolicyCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const NonRefundablePolicyCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(12),
        splashColor: ClinicQColors.primaryTeal.withValues(alpha: 0.1),
        highlightColor: ClinicQColors.primaryTeal.withValues(alpha: 0.05),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: value
                ? ClinicQColors.primaryTeal.withValues(alpha: 0.05)
                : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: value
                  ? ClinicQColors.primaryTeal.withValues(alpha: 0.45)
                  : ClinicQColors.cardBorder,
              width: 1.1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: value,
                  onChanged: (val) => onChanged(val ?? false),
                  activeColor: ClinicQColors.primaryTeal,
                  checkColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  side: BorderSide(
                    color: value
                        ? ClinicQColors.primaryTeal
                        : ClinicQColors.textTertiary,
                    width: 1.5,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ClinicQColors.textSecondary,
                      height: 1.3,
                    ),
                    children: [
                      const TextSpan(text: 'I acknowledge this fee is '),
                      TextSpan(
                        text: 'non-refundable',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: value
                              ? ClinicQColors.primaryTeal
                              : ClinicQColors.textPrimary,
                        ),
                      ),
                      const TextSpan(text: ' once the token is issued.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
