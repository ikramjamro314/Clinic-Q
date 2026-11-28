import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../domain/entities/payment_status.dart';

class PaymentStatusCard extends StatelessWidget {
  final PaymentStatus status;
  final String doctorName;
  final String clinicName;

  const PaymentStatusCard({
    super.key,
    required this.status,
    required this.doctorName,
    required this.clinicName,
  });

  @override
  Widget build(BuildContext context) {
    if (status.isPaid) {
      return _buildPaidCard();
    } else if (status.needsAttention) {
      return _buildNeedsAttentionCard();
    } else if (status.isExpired) {
      return _buildExpiredCard();
    } else if (status.isFailed) {
      return _buildFailedCard();
    } else {
      return _buildPendingCard();
    }
  }

  Widget _buildPaidCard() {
    final tokenStr = status.tokenNumber != null && status.tokenNumber! > 0
        ? status.tokenNumber.toString().padLeft(2, '0')
        : '--';

    final isRebooked = status.isRebooked;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ClinicQColors.successBorder.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: ClinicQColors.successBorder.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: ClinicQColors.successBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 48,
              color: ClinicQColors.successIcon,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isRebooked ? 'Rebooked Successfully!' : 'Payment Verified & Confirmed!',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ClinicQColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            isRebooked
                ? 'Your replacement queue token has been allocated with $doctorName.'
                : 'Your appointment and queue token have been reserved.',
            style: const TextStyle(
              fontSize: 13,
              color: ClinicQColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              gradient: ClinicQColors.gradientBanner,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text(
                  'YOUR ALLOCATED TOKEN',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: ClinicQColors.lightTeal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tokenStr,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.05,
                  ),
                ),
                if (status.formattedEstimatedTime != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Estimated Time: ${status.formattedEstimatedTime}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ] else if (status.slotTime != null && status.slotTime!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Slot Time: ${status.slotTime}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeedsAttentionCard() {
    final isRefundNotified = status.isManualRefundNotified;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ClinicQColors.warningBorder.withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: ClinicQColors.warningBorder.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: ClinicQColors.warningBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_late_rounded,
              size: 48,
              color: ClinicQColors.warningIcon,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isRefundNotified
                ? 'Manual Refund Recorded'
                : 'Payment Received — Needs Clinic Help',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ClinicQColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isRefundNotified
                ? 'The clinic has registered a manual refund decision for your payment. The receptionist will process the refund with you directly.'
                : 'Your payment was successfully received, but the queue closed or was occupied before token allocation. The clinic receptionist has been alerted and will assist you.',
            style: const TextStyle(
              fontSize: 13.5,
              color: ClinicQColors.textSecondary,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildExpiredCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ClinicQColors.errorBorder.withValues(alpha: 0.4), width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: ClinicQColors.errorBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer_off_rounded,
              size: 48,
              color: ClinicQColors.errorIcon,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Booking Failed: Hold Expired',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ClinicQColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'The 5-minute hold on your queue spot expired before payment completed. The hold has been released and no token was booked. Please start a new booking to reserve your spot.',
            style: TextStyle(
              fontSize: 13,
              color: ClinicQColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFailedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ClinicQColors.errorBorder.withValues(alpha: 0.4), width: 1.2),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: ClinicQColors.errorBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cancel_outlined,
              size: 48,
              color: ClinicQColors.errorIcon,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Booking Failed: Payment Rejected',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ClinicQColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your payment was rejected or could not be processed by Safepay. The hold on your queue spot has been released and no token was allocated.',
            style: TextStyle(
              fontSize: 13,
              color: ClinicQColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: ClinicQColors.primaryTeal.withValues(alpha: 0.3), width: 1.2),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(
            color: ClinicQColors.primaryTeal,
            strokeWidth: 3,
          ),
          SizedBox(height: 20),
          Text(
            'Verifying with Safepay...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: ClinicQColors.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Waiting for Safepay callback confirmation. Please do not close this screen.',
            style: TextStyle(
              fontSize: 13,
              color: ClinicQColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
