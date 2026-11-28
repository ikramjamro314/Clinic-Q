import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../doctor/domain/entities/doctor_entity.dart';

class PaymentSummaryCard extends StatelessWidget {
  final DoctorEntity doctor;
  final String dateText;
  final String? slotTime;
  final int amountPkr;

  const PaymentSummaryCard({
    super.key,
    required this.doctor,
    required this.dateText,
    this.slotTime,
    required this.amountPkr,
  });

  @override
  Widget build(BuildContext context) {
    final feeFormatted =
        'PKR ${amountPkr.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildRow('Doctor', doctor.name, isFirst: true),
          _buildRow('Clinic', doctor.clinicName),
          _buildRow('Date', dateText),
          if (slotTime != null && slotTime!.isNotEmpty)
            _buildRow('Queue Estimated Time', slotTime!),
          _buildRow('Consultation Fee', feeFormatted, isFee: true),
          _buildRow(
            'Payment Gateway',
            'Safepay (Debit / Credit / CyberSource)',
            isLast: true,
            isGateway: true,
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    String label,
    String value, {
    bool isFirst = false,
    bool isLast = false,
    bool isFee = false,
    bool isGateway = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        border: !isLast
            ? const Border(
                bottom: BorderSide(color: ClinicQColors.dividerLight, width: 1),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: ClinicQColors.textTertiary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isFee
                    ? ClinicQColors.primaryTeal
                    : isGateway
                        ? ClinicQColors.primaryBlue
                        : ClinicQColors.textPrimary,
                fontSize: isFee ? 14.5 : 13,
                fontWeight: isFee ? FontWeight.w800 : FontWeight.w700,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
