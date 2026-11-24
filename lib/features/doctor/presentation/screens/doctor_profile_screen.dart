import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/buttons/bookmark_button.dart';
import '../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../core/widgets/feedback/skeleton_box.dart';
import '../../../../core/widgets/feedback/clinicq_error_widget.dart';
import '../../domain/entities/doctor_entity.dart';
import '../doctor_providers.dart';
import '../viewmodels/doctor_profile_state.dart';
import '../widgets/doctor_profile_hero.dart';
import '../widgets/doctor_profile_stats_bar.dart';
import '../widgets/doctor_profile_tab_bar.dart';
import '../widgets/doctor_about_tab_view.dart';
import '../widgets/doctor_documents_tab_view.dart';
import '../widgets/doctor_availability_tab_view.dart';

class DoctorProfileScreen extends ConsumerStatefulWidget {
  final String doctorId;

  const DoctorProfileScreen({super.key, required this.doctorId});

  @override
  ConsumerState<DoctorProfileScreen> createState() =>
      _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends ConsumerState<DoctorProfileScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(
      doctorProfileViewModelProvider(widget.doctorId),
    );

    return Scaffold(
      backgroundColor: ClinicQColors.appBackground,
      appBar: AppBar(
        backgroundColor: ClinicQColors.appBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 8,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 16,
                  color: ClinicQColors.textPrimary,
                ),
                onPressed: () => context.pop(),
              ),
            ),
          ),
        ),
        title: const Text(
          'Doctors Profile',
          style: TextStyle(
            color: ClinicQColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: ClinicQColors.cardBorder, width: 1.2),
            ),
            alignment: Alignment.center,
            child: BookmarkButton(
              entityId: widget.doctorId,
              entityType: 'doctor',
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: profileState.isLoading
            ? _buildSkeletonLoading()
            : profileState.errorMessage != null || profileState.doctor == null
            ? Center(
                child: ClinicQErrorWidget(
                  message: profileState.errorMessage ?? 'Doctor not found.',
                  onRetry: () => ref
                      .read(
                        doctorProfileViewModelProvider(widget.doctorId).notifier,
                      )
                      .refresh(),
                ),
              )
            : _buildDoctorContent(context, profileState.doctor!, profileState),
      ),
      bottomNavigationBar: profileState.doctor != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: ClinicQButton(
                  label: 'Book Now',
                  gradient: ClinicQColors.gradientPrimary,
                  onPressed: () {
                    final clinicId = profileState.doctor!.clinicId ?? '';
                    context.push(
                      '/booking/confirm?doctorId=${profileState.doctor!.id}&clinicId=$clinicId',
                      extra: profileState.doctor!,
                    );
                  },
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildDoctorContent(
    BuildContext context,
    DoctorEntity doctor,
    DoctorProfileState profileState,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top Hero Section (Doctor Info on Left, Doctor Cutout Image on Right)
          DoctorProfileHero(doctor: doctor),
          const SizedBox(height: 18),

          // 2. Reference Unified Horizontal Stats Bar (Avg Duration, Consultation Fees, Daily Tokens, Experience)
          DoctorProfileStatsBar(doctor: doctor),
          const SizedBox(height: 24),

          // 3. Tab Bar: About | Documents | Availability
          DoctorProfileTabBar(
            selectedIndex: _selectedTabIndex,
            onTabSelected: (index) {
              setState(() {
                _selectedTabIndex = index;
              });
            },
          ),
          const SizedBox(height: 20),

          // 4. Tab Content Body
          if (_selectedTabIndex == 0)
            DoctorAboutTabView(doctor: doctor, profileState: profileState)
          else if (_selectedTabIndex == 1)
            DoctorDocumentsTabView(doctor: doctor)
          else
            DoctorAvailabilityTabView(doctor: doctor),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonBox(width: 100, height: 20),
                    SizedBox(height: 12),
                    SkeletonBox(width: 160, height: 26),
                    SizedBox(height: 8),
                    SkeletonBox(width: 100, height: 16),
                    SizedBox(height: 14),
                    SkeletonBox(width: 90, height: 34, borderRadius: 17),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              const SkeletonBox(width: 130, height: 165, borderRadius: 18),
            ],
          ),
          const SizedBox(height: 24),
          const SkeletonBox(
            width: double.infinity,
            height: 64,
            borderRadius: 20,
          ),
          const SizedBox(height: 24),
          Row(
            children: const [
              Expanded(child: SkeletonBox(width: double.infinity, height: 36)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(width: double.infinity, height: 36)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBox(width: double.infinity, height: 36)),
            ],
          ),
          const SizedBox(height: 20),
          const SkeletonBox(width: 140, height: 20),
          const SizedBox(height: 10),
          const SkeletonBox(
            width: double.infinity,
            height: 90,
            borderRadius: 16,
          ),
        ],
      ),
    );
  }
}
