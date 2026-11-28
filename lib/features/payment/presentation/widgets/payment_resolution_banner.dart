import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/clinic_q_colors.dart';

class PaymentResolutionBanner extends StatelessWidget {
  final String? resolution;
  final String? customPhone;

  const PaymentResolutionBanner({
    super.key,
    this.resolution,
    this.customPhone,
  });

  Future<void> _callClinic(String phone) async {
    final uri = Uri.parse('tel:${phone.replaceAll(' ', '')}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = customPhone ?? dotenv.env['SUPPORT_PHONE'] ?? '+92 300 1234567';
    final isManualRefund = resolution?.toLowerCase() == 'manual_refund_notified';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClinicQColors.warningBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ClinicQColors.warningBorder.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                color: ClinicQColors.warningIcon,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isManualRefund
                      ? 'Manual Refund Notice'
                      : 'Clinic Receptionist Assistance',
                  style: const TextStyle(
                    color: ClinicQColors.warningText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isManualRefund
                ? 'The clinic has marked this payment for a manual refund. Please get in touch with the reception desk to receive your funds.'
                : 'Payment was verified, but token allocation requires receptionist attention. Please contact the clinic desk directly with your tracker token.',
            style: const TextStyle(
              color: ClinicQColors.warningText,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => _callClinic(phone),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: ClinicQColors.warningBorder,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone, size: 14, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    'Call Clinic ($phone)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
