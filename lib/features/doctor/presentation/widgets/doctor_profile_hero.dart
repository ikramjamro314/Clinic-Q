import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../domain/entities/doctor_entity.dart';

class DoctorProfileHero extends StatelessWidget {
  final DoctorEntity doctor;

  const DoctorProfileHero({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Left Column: Badges, Name, Specialty, Message Button
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rating and Fee badges row
              Row(
                children: [
                  // Rating Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFF59E0B),
                          size: 15,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          doctor.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Fee Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.payments_rounded,
                          color: Color(0xFF10B981),
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Rs. ${doctor.price.toInt()}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF065F46),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Doctor Name
              Text(
                doctor.name,
                style: const TextStyle(
                  color: ClinicQColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),

              // Specialty & Experience
              Text(
                doctor.experience != null
                    ? '${doctor.specialty} • ${doctor.experience} Yrs Exp'
                    : doctor.specialty,
                style: const TextStyle(
                  color: ClinicQColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (doctor.qualification != null &&
                  doctor.qualification!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  doctor.qualification!,
                  style: const TextStyle(
                    color: ClinicQColors.textTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Clinic Name: Simple black small location icon + clinic name
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: Color(0xFF0F172A),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      doctor.clinicName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Right Column: Doctor Portrait Cutout Image
        SizedBox(
          width: 138,
          height: 175,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: doctor.photoUrl != null && doctor.photoUrl!.isNotEmpty
                ? Image.network(
                    doctor.photoUrl!,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) =>
                        Image.asset(
                      'assets/images/doctor.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  )
                : Image.asset(
                    'assets/images/doctor.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
          ),
        ),
      ],
    );
  }
}

