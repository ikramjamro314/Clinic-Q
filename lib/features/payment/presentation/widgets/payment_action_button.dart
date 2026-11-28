import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';

/// Clean, modern, high-converting payment action button.
/// Follows intuitive fintech UX with clean centered typography.
class PaymentActionButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final bool isEnabled;
  final VoidCallback? onPressed;
  final VoidCallback? onDisabledPressed;

  const PaymentActionButton({
    super.key,
    required this.label,
    this.isLoading = false,
    this.isEnabled = true,
    required this.onPressed,
    this.onDisabledPressed,
  });

  @override
  Widget build(BuildContext context) {
    final active = isEnabled && !isLoading;

    return Semantics(
      button: true,
      enabled: active,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: active
              ? onPressed
              : (!isLoading && !isEnabled ? onDisabledPressed : null),
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white.withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              gradient: active ? ClinicQColors.gradientPrimary : null,
              color: active ? null : ClinicQColors.buttonDisabledBackground,
              borderRadius: BorderRadius.circular(14),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: ClinicQColors.primaryTeal.withValues(alpha: 0.28),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: isLoading ? _buildLoadingState() : _buildContentState(active),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        SizedBox(width: 10),
        Text(
          'Connecting to checkout...',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildContentState(bool active) {
    final textColor = active ? Colors.white : ClinicQColors.buttonDisabledText;

    return Text(
      label,
      style: TextStyle(
        color: textColor,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      textAlign: TextAlign.center,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

