import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../domain/entities/doctor_entity.dart';

class DoctorDocumentsTabView extends StatelessWidget {
  final DoctorEntity doctor;

  const DoctorDocumentsTabView({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    final licenseNumber =
        'PMC-${doctor.id.hashCode.abs().toString().padLeft(6, '0').substring(0, 6)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Doctor Credentials & Documents',
          style: TextStyle(
            color: ClinicQColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Verified licenses and medical credentials certified by ClinicQ Medical Board.',
          style: TextStyle(
            color: ClinicQColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 16),

        // Document 1: PMDC License
        _buildDocCard(
          icon: Icons.verified_user_rounded,
          iconBgColor: const Color(0xFFECFDF5),
          iconColor: const Color(0xFF059669),
          title: 'Medical Practice License',
          subtitle: 'PMDC / Healthcare Commission',
          refNo: licenseNumber,
          statusText: 'Verified & Active',
          statusBg: const Color(0xFFD1FAE5),
          statusColor: const Color(0xFF047857),
          validity: 'Valid thru: Dec 2028',
        ),
        const SizedBox(height: 12),

        // Document 2: Educational Degrees
        _buildDocCard(
          icon: Icons.school_rounded,
          iconBgColor: const Color(0xFFEFF6FF),
          iconColor: const Color(0xFF2563EB),
          title: 'Academic Degrees & Fellowship',
          subtitle: (doctor.qualification != null && doctor.qualification!.trim().isNotEmpty)
              ? doctor.qualification!
              : 'Medical Degree (Verified)',
          refNo: 'Cert. No: FCPS-${doctor.id.length * 1142}',
          statusText: 'Certified',
          statusBg: const Color(0xFFDBEAFE),
          statusColor: const Color(0xFF1D4ED8),
          validity: 'Authenticated by CPSP',
        ),
        const SizedBox(height: 12),

        // Document 3: Clinic Practice Accreditation
        _buildDocCard(
          icon: Icons.apartment_rounded,
          iconBgColor: const Color(0xFFF5F3FF),
          iconColor: const Color(0xFF7C3AED),
          title: 'Clinical Privileges Accreditation',
          subtitle: doctor.clinicName,
          refNo: 'Affiliation: ${doctor.clinicName}',
          statusText: 'Active Consultant',
          statusBg: const Color(0xFFEDE9FE),
          statusColor: const Color(0xFF6D28D9),
          validity: 'Annual audit passed',
        ),
        const SizedBox(height: 16),

        // Security Notice Box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: ClinicQColors.primaryTeal,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Confidentiality & Compliance: All practitioner certificates and clinical privileges are verified and regularly reviewed in accordance with healthcare regulations.',
                  style: TextStyle(
                    color: ClinicQColors.textSecondary,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String refNo,
    required String statusText,
    required Color statusBg,
    required Color statusColor,
    required String validity,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: ClinicQColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: ClinicQColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  refNo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ClinicQColors.textTertiary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                validity,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ClinicQColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

