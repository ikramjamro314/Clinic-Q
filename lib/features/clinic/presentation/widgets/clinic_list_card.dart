import 'package:flutter/material.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../domain/entities/clinic_entity.dart';

class ClinicListCard extends StatelessWidget {
  const ClinicListCard({super.key, required this.clinic, this.onTap});

  final ClinicEntity clinic;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: ClinicQColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: ClinicQColors.cardShadow,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Image Area
            Stack(
              children: [
                Container(
                  height: 140,
                  decoration: const BoxDecoration(
                    color: ClinicQColors.secondaryBackground,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: clinic.imageUrl != null && clinic.imageUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                          child: Image.network(
                            clinic.imageUrl!,
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Center(
                                  child: Icon(
                                    Icons.apartment_rounded,
                                    color: ClinicQColors.iconDisabled,
                                    size: 48,
                                  ),
                                ),
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.apartment_rounded,
                            color: ClinicQColors.iconDisabled,
                            size: 48,
                          ),
                        ),
                ),
                // Specialty Badge
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ClinicQColors.specialtyTagBackground
                          .withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      clinic.specialtyTag,
                      style: const TextStyle(
                        color: ClinicQColors.specialtyTagText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Details Area
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Clinic Name
                  Text(
                    clinic.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ClinicQColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Rating and Hours Row
                  Row(
                    children: [
                      if (clinic.rating > 0) ...[
                        const Icon(
                          Icons.star_rounded,
                          color: ClinicQColors.starFilled,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          clinic.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ClinicQColors.textPrimary,
                          ),
                        ),
                        if (clinic.reviewCount > 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '(${clinic.reviewCount})',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: ClinicQColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(width: 14),
                      ],

                      // Hours
                      const Icon(
                        Icons.access_time_rounded,
                        color: ClinicQColors.textSecondary,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          clinic.openingHours,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ClinicQColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Location
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: ClinicQColors.textSecondary,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          clinic.address.isNotEmpty
                              ? (clinic.city != null && clinic.city!.isNotEmpty
                                  ? '${clinic.address}, ${clinic.city}'
                                  : clinic.address)
                              : (clinic.city ?? 'Location not specified'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: ClinicQColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  const Divider(height: 1, color: ClinicQColors.dividerLight),
                  const SizedBox(height: 12),

                  // Bottom Row: Status and Action
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left: Doctors Available / Open Now
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (clinic.doctorCount > 0)
                            Text(
                              '${clinic.doctorCount} ${clinic.doctorCount == 1 ? 'doctor' : 'doctors'} available',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: ClinicQColors.textPrimary,
                              ),
                            )
                          else if (clinic.specialties.isNotEmpty)
                            Text(
                              clinic.specialties.first,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: ClinicQColors.textPrimary,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: clinic.isOpen
                                      ? ClinicQColors.successIcon
                                      : const Color(0xFFDC2626),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                clinic.isOpen ? 'Open Now' : 'Closed',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: clinic.isOpen
                                      ? ClinicQColors.successText
                                      : const Color(0xFFDC2626),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Right: View Clinic Button
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: ClinicQColors.primaryTeal.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: ClinicQColors.primaryTeal.withValues(alpha: 0.2),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View Clinic',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: ClinicQColors.primaryTeal,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: ClinicQColors.primaryTeal,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
