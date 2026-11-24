import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../ratings/presentation/widgets/review_card.dart';
import '../../domain/entities/doctor_entity.dart';
import '../viewmodels/doctor_profile_state.dart';

class DoctorAboutTabView extends StatefulWidget {
  final DoctorEntity doctor;
  final DoctorProfileState profileState;

  const DoctorAboutTabView({
    super.key,
    required this.doctor,
    required this.profileState,
  });

  @override
  State<DoctorAboutTabView> createState() => _DoctorAboutTabViewState();
}

class _DoctorAboutTabViewState extends State<DoctorAboutTabView> {
  bool _isAboutExpanded = false;

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctor;
    final profileState = widget.profileState;

    final hasRealAbout =
        doctor.about != null && doctor.about!.trim().isNotEmpty;
    final aboutText = hasRealAbout
        ? doctor.about!.trim()
        : '${doctor.name} is a consultant in ${doctor.specialty} practicing at ${doctor.clinicName}.';

    final shouldTruncate = aboutText.length > 140;
    final displayedText = (!shouldTruncate || _isAboutExpanded)
        ? aboutText
        : '${aboutText.substring(0, 140)}...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // About the doctor Section
        const Text(
          'About the doctor',
          style: TextStyle(
            color: ClinicQColors.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: displayedText,
            style: const TextStyle(
              color: ClinicQColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
            children: [
              if (shouldTruncate)
                WidgetSpan(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isAboutExpanded = !_isAboutExpanded;
                      });
                    },
                    child: Text(
                      _isAboutExpanded ? ' see less' : ' see more...',
                      style: const TextStyle(
                        color: ClinicQColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Reviews & Ratings Section Header with Count Badge
        Builder(
          builder: (context) {
            final effectiveReviewCount = profileState.topReviews.isNotEmpty
                ? (doctor.reviewCount > profileState.topReviews.length
                    ? doctor.reviewCount
                    : profileState.topReviews.length)
                : doctor.reviewCount;

            return Row(
              children: [
                const Text(
                  'Reviews & Ratings',
                  style: TextStyle(
                    color: ClinicQColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (effectiveReviewCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$effectiveReviewCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (profileState.topReviews.isNotEmpty)
                  TextButton(
                    onPressed: () => context.push('/reviews/${doctor.id}'),
                    child: const Text(
                      'See All',
                      style: TextStyle(
                        color: ClinicQColors.primaryTeal,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),

        // Overall Score Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              doctor.rating.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w900,
                color: ClinicQColors.textPrimary,
                height: 1.0,
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: List.generate(5, (index) {
                    final isFull = index < doctor.rating.floor();
                    return Icon(
                      Icons.star_rounded,
                      color: isFull
                          ? const Color(0xFFFFB800)
                          : const Color(0xFFE2E8F0),
                      size: 20,
                    );
                  }),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Overall Ratings',
                  style: TextStyle(
                    color: ClinicQColors.textTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Recent Review Cards list
        if (profileState.topReviews.isNotEmpty)
          ...profileState.topReviews.take(3).map(
                (review) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ReviewCard(review: review, maxLines: 3),
                ),
              )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ClinicQColors.cardBorder),
            ),
            child: const Text(
              'No reviews yet for this doctor. Be the first to share your consultation experience!',
              style: TextStyle(
                color: ClinicQColors.textTertiary,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}

