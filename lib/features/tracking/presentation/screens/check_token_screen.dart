import 'package:clinic_q/features/doctor/domain/entities/doctor_entity.dart';
import 'package:clinic_q/features/profile/presentation/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../core/widgets/buttons/clinicq_outlined_button.dart';
import '../../../../core/widgets/feedback/clinicq_loader.dart';
import '../../../../core/widgets/feedback/clinicq_error_widget.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../payment/domain/entities/doctor_slots_data.dart';
import '../../../payment/domain/utils/payment_security_utils.dart';
import '../../../payment/presentation/payment_providers.dart';
import '../../../payment/presentation/screens/safepay_checkout_screen.dart';
import '../../../payment/presentation/widgets/non_refundable_policy_checkbox.dart';
import '../../../payment/presentation/widgets/payment_action_button.dart';
import '../utils/booking_date_utils.dart';
import '../widgets/booking_app_bar.dart';
import 'confirm_booking_screen.dart';

class CheckTokenScreen extends ConsumerStatefulWidget {
  final CheckTokenParams params;

  const CheckTokenScreen({super.key, required this.params});

  @override
  ConsumerState<CheckTokenScreen> createState() => _CheckTokenScreenState();
}

class _CheckTokenScreenState extends ConsumerState<CheckTokenScreen> {
  bool _isSubmitting = false;
  bool _agreedToNonRefundable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authRepositoryProvider).getCurrentUser();
      if (user != null) {
        ref.read(paymentViewModelProvider.notifier).checkActiveHold(user.id);
      }
    });
  }

  void _showQueueUnavailableDialog(
    BuildContext context,
    DoctorEntity doctor,
    String message,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              color: ClinicQColors.primaryTeal,
              size: 24,
            ),
            SizedBox(width: 10),
            Text(
              'Schedule Unavailable',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ClinicQColors.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 14,
            color: ClinicQColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
        actions: [
          ClinicQButton(
            label: 'Pick another day',
            gradient: ClinicQColors.gradientPrimary,
            onPressed: () {
              Navigator.pop(ctx);
              context.push(
                '/booking/pick-day?doctorId=${doctor.id}&clinicId=${doctor.clinicId ?? ""}',
                extra: doctor,
              );
            },
          ),
        ],
      ),
    );
  }

  void _showCheckoutPreparationDialog(
    BuildContext context,
    DoctorSlotsData slotsData,
    String holdId,
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        actionsPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ClinicQColors.primaryTeal.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.hourglass_top_rounded,
                color: ClinicQColors.primaryTeal,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Checkout Still Preparing',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: ClinicQColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0), width: 1),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF16A34A),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your spot in the queue is currently held.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'The payment gateway is taking a few extra moments to connect securely. No money has been deducted from your account.',
              style: TextStyle(
                fontSize: 13,
                color: ClinicQColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap "Resume Checkout" to connect again with your reserved spot.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: ClinicQColors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClinicQButton(
                  label: 'Resume Checkout',
                  height: 44,
                  gradient: ClinicQColors.gradientPrimary,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _resumeCheckout(holdId, slotsData);
                  },
                ),
                const SizedBox(height: 8),
                ClinicQOutlinedButton(
                  label: 'Dismiss',
                  borderColor: ClinicQColors.cardBorder,
                  textColor: ClinicQColors.textSecondary,
                  height: 40,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _resumeCheckout(String holdId, DoctorSlotsData slotsData) async {
    final authRepo = ref.read(authRepositoryProvider);
    final currentUser = authRepo.getCurrentUser();
    if (currentUser == null) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final hold = await ref
          .read(paymentViewModelProvider.notifier)
          .resumeCheckout(holdId: holdId, userId: currentUser.id);

      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });

      if (hold != null &&
          hold.checkoutUrl != null &&
          hold.checkoutUrl!.isNotEmpty) {
        context.push(
          '/payment/checkout',
          extra: SafepayCheckoutParams(
            hold: hold,
            doctor: widget.params.doctor,
          ),
        );
      } else {
        _showCheckoutPreparationDialog(context, slotsData, holdId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      _showFriendlyErrorSnackBar(e.toString());
    }
  }

  void _showFriendlyErrorSnackBar(String rawErr) {
    String friendlyMessage =
        'Unable to connect to payment gateway. Please try again.';
    if (rawErr.contains('RATE_LIMIT') ||
        rawErr.contains('Too many') ||
        rawErr.contains('429')) {
      friendlyMessage =
          'Too many attempts. Please wait 30 seconds before trying again.';
    } else if (rawErr.contains('PAYMENT_NOT_ACTIONABLE') ||
        rawErr.contains('expired') ||
        rawErr.contains('no longer payable')) {
      friendlyMessage =
          'Your reservation expired. Please tap Pay to start a new reservation.';
    } else if (rawErr.contains('CHECKOUT_FAILED') ||
        rawErr.toLowerCase().contains('checkout')) {
      friendlyMessage =
          'Checkout could not be prepared at this time. Please tap Pay again.';
    } else if (rawErr.isNotEmpty &&
        !rawErr.contains('Exception') &&
        !rawErr.contains('DioException')) {
      friendlyMessage = rawErr;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                friendlyMessage,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _onConfirm(DoctorSlotsData slotsData) async {
    final authRepo = ref.read(authRepositoryProvider);
    final currentUser = authRepo.getCurrentUser();
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No active user session.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final date = widget.params.selectedDate;
    final formattedDate =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final targetClinicId = widget.params.doctor.clinicId?.trim() ?? '';
    if (targetClinicId.isEmpty) {
      setState(() {
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Error: Doctor is not associated with a valid clinic ID.',
          ),
          backgroundColor: ClinicQColors.errorIcon,
        ),
      );
      return;
    }

    final currentActiveHold = ref.read(paymentViewModelProvider).activeHold;
    final hasHeldSpot =
        currentActiveHold != null &&
        !currentActiveHold.isExpired &&
        (currentActiveHold.date.isEmpty ||
            currentActiveHold.date == formattedDate);

    // If patient already has a held spot with ready checkoutUrl, launch checkout immediately
    if (hasHeldSpot &&
        currentActiveHold.checkoutUrl != null &&
        currentActiveHold.checkoutUrl!.isNotEmpty) {
      debugPrint(
        '[Booking] Existing active hold already has checkoutUrl ready. Launching Safepay immediately...',
      );
      setState(() {
        _isSubmitting = false;
      });
      context.push(
        '/payment/checkout',
        extra: SafepayCheckoutParams(
          hold: currentActiveHold,
          doctor: widget.params.doctor,
        ),
      );
      return;
    }

    // All bookings strictly require online payment hold; legacy direct booking is dropped
    if (!hasHeldSpot &&
        (!slotsData.canBook ||
            (slotsData.availableTokens <= 0 && !slotsData.hasAvailableSlots))) {
      setState(() {
        _isSubmitting = false;
      });
      _showQueueUnavailableDialog(
        context,
        widget.params.doctor,
        'Capacity for ${widget.params.doctor.name}\'s shift has been reached or ended. Please choose another date.',
      );
      return;
    }

    debugPrint(
      '[Booking] _onConfirm started: doctorId=${widget.params.doctor.id}, date=$formattedDate, user=${currentUser.id}',
    );

    final hold = await ref
        .read(paymentViewModelProvider.notifier)
        .createHold(
          doctorId: widget.params.doctor.id,
          date: formattedDate,
          userId: currentUser.id,
        );

    debugPrint(
      '[Booking] createHold result: hold=$hold, tracker=${hold?.tracker}, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(hold?.checkoutUrl)}',
    );

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
    });

    if (hold != null) {
      // If tracker exists but checkoutUrl was omitted, check if it was already paid
      if (hold.tracker != null &&
          (hold.checkoutUrl == null || hold.checkoutUrl!.isEmpty)) {
        try {
          debugPrint(
            '[Booking] Tracker exists without checkoutUrl. Verifying payment status for: ${hold.tracker}',
          );
          final status = await ref
              .read(paymentRepositoryProvider)
              .getPaymentStatus(hold.tracker!);
          if (!mounted) return;
          debugPrint('[Booking] Resumed status check: ${status.status}');
          if (status.isPaid) {
            context.pushReplacement(
              '/payment/status?tracker=${hold.tracker}',
              extra: widget.params.doctor,
            );
            return;
          }
        } catch (e) {
          debugPrint('[Booking] Error verifying resumed status: $e');
        }
      }

      if (hold.checkoutUrl != null && hold.checkoutUrl!.isNotEmpty) {
        debugPrint('[Booking] Launching Safepay Checkout Screen...');
        context.push(
          '/payment/checkout',
          extra: SafepayCheckoutParams(
            hold: hold,
            doctor: widget.params.doctor,
          ),
        );
      } else {
        debugPrint(
          '[Booking] Hold created (${hold.holdId}) but checkoutUrl is not ready yet.',
        );
        _showCheckoutPreparationDialog(context, slotsData, hold.holdId);
      }
    } else {
      final paymentState = ref.read(paymentViewModelProvider);
      final rawErr = paymentState.errorMessage ?? '';
      debugPrint('[Booking] Hold is null! Backend error: $rawErr');

      final isPermanentFailure =
          rawErr.contains('SHIFT_LIMIT_REACHED') ||
          rawErr.contains('SHIFT_ENDED') ||
          rawErr.contains('QUEUE_FULL') ||
          rawErr.contains('closed') ||
          rawErr.contains('full');

      if (isPermanentFailure) {
        ref.read(paymentRepositoryProvider).clearActiveHold(currentUser.id);
        ref
            .read(paymentViewModelProvider.notifier)
            .clearActiveHold(currentUser.id);

        _showQueueUnavailableDialog(
          context,
          widget.params.doctor,
          rawErr.isNotEmpty
              ? rawErr
              : 'Shift capacity reached or ended. Please choose another date.',
        );
      } else {
        _showFriendlyErrorSnackBar(rawErr);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.params.doctor;
    final date = widget.params.selectedDate;

    final formattedDate =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final slotsAsync = ref.watch(
      doctorSlotsProvider(
        DoctorSlotsParams(doctorId: doctor.id, date: formattedDate),
      ),
    );

    return Scaffold(
      backgroundColor: ClinicQColors.appBackground,
      appBar: BookingAppBar(
        title: 'Book a token',
        stepText: '2 of 3',
        onBack: () => context.pop(),
      ),
      body: slotsAsync.when(
        loading: () => const Center(child: ClinicQLoader()),
        error: (err, stack) => Center(
          child: ClinicQErrorWidget(
            message: err.toString(),
            onRetry: () => ref.refresh(
              doctorSlotsProvider(
                DoctorSlotsParams(doctorId: doctor.id, date: formattedDate),
              ),
            ),
          ),
        ),
        data: (slotsData) => _buildContent(context, doctor, slotsData),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    DoctorEntity doctor,
    DoctorSlotsData slotsData,
  ) {
    final date = widget.params.selectedDate;
    final formattedDate =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final dateFormatted = widget.params.isToday
        ? BookingDateUtils.formatFullDate(date, includeTodayPrefix: true)
        : BookingDateUtils.formatFullDate(date);

    final feeAmount = slotsData.amountPkr > 0
        ? slotsData.amountPkr
        : doctor.price.toInt();
    final feeFormatted =
        'PKR ${feeAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}';

    final authRepo = ref.watch(authRepositoryProvider);
    final user = authRepo.getCurrentUser();
    final profileState = ref.watch(profileViewModelProvider);

    String patientName = 'Patient';
    if (profileState.profile?.name != null &&
        profileState.profile!.name.trim().isNotEmpty) {
      patientName = profileState.profile!.name.trim();
    } else if (user?.firstName != null && user!.firstName!.trim().isNotEmpty) {
      final last = user.lastName ?? '';
      patientName = '${user.firstName!} $last'.trim();
    } else if (user?.email != null && user!.email.isNotEmpty) {
      patientName = user.email.split('@').first;
    }

    const tokenFormatted = 'Assigned upon payment confirmation';

    final clinicLocation =
        doctor.clinicAddress != null && doctor.clinicAddress!.isNotEmpty
        ? (doctor.clinicAddress!.contains(doctor.clinicName)
              ? doctor.clinicAddress!
              : '${doctor.clinicName}, ${doctor.clinicAddress}')
        : (doctor.location != null && doctor.location!.isNotEmpty
              ? '${doctor.clinicName}, ${doctor.location}'
              : doctor.clinicName);

    final paymentState = ref.watch(paymentViewModelProvider);
    final activeHold = paymentState.activeHold;
    final hasActiveHoldForThisSession =
        activeHold != null &&
        !activeHold.isExpired &&
        (activeHold.date.isEmpty || activeHold.date == formattedDate);

    final isCapacityFull =
        (!slotsData.canBook ||
            (slotsData.availableTokens <= 0 && !slotsData.hasAvailableSlots)) &&
        !hasActiveHoldForThisSession;

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 4.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Subtitle
                  const Text(
                    'Check your token',
                    style: TextStyle(
                      color: ClinicQColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'One last look before we save your place.',
                    style: TextStyle(
                      color: ClinicQColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Table Card
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: ClinicQColors.cardBorder,
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          label: 'Clinic',
                          value: clinicLocation,
                          isFirst: true,
                        ),
                        _buildDetailRow(label: 'Doctor', value: doctor.name),
                        _buildDetailRow(label: 'Day', value: dateFormatted),
                        if (slotsData.formattedEstimatedTime != null)
                          _buildDetailRow(
                            label: 'Estimated at',
                            value: slotsData.formattedEstimatedTime!,
                          ),
                        _buildDetailRow(
                          label: 'Fee',
                          value: feeFormatted,
                          isHighlight: true,
                        ),
                        _buildDetailRow(label: 'Patient', value: patientName),
                        if (slotsData.availableTokens > 0)
                          _buildDetailRow(
                            label: 'Queue spot',
                            value: '${slotsData.availableTokens} available',
                          ),
                        _buildDetailRow(
                          label: 'Your token',
                          value: tokenFormatted,
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom CTA & Non-Refundable Consent (Always visible above the fold)
          Container(
            padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 14.0),
            decoration: BoxDecoration(
              color: ClinicQColors.appBackground,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasActiveHoldForThisSession) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_clock_rounded,
                          color: Color(0xFF16A34A),
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your spot in the queue is currently held! Tap below to resume.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Non-refundable consent checkbox
                NonRefundablePolicyCheckbox(
                  value: _agreedToNonRefundable,
                  onChanged: (val) {
                    setState(() {
                      _agreedToNonRefundable = val;
                    });
                  },
                ),
                const SizedBox(height: 10),

                // Primary Payment CTA
                if (isCapacityFull)
                  ClinicQButton(
                    label: 'Shift Capacity Reached',
                    gradient: ClinicQColors.gradientPrimary,
                    onPressed: () => _showQueueUnavailableDialog(
                      context,
                      doctor,
                      'Shift capacity reached or ended for this date. Please choose another date.',
                    ),
                  )
                else
                  PaymentActionButton(
                    label: hasActiveHoldForThisSession
                        ? 'Resume Payment (PKR $feeAmount)'
                        : 'Pay PKR $feeAmount & Book Token',
                    isLoading: _isSubmitting,
                    isEnabled: _agreedToNonRefundable,
                    onPressed: () => _onConfirm(slotsData),
                    onDisabledPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please check the non-refundable consent box above to proceed.',
                          ),
                          backgroundColor: ClinicQColors.primaryTeal,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 8),

                // Secondary Change Day Button (compact 40px)
                ClinicQOutlinedButton(
                  label: 'Change day',
                  height: 40,
                  borderColor: ClinicQColors.primaryTeal.withValues(alpha: 0.4),
                  textColor: ClinicQColors.primaryTeal,
                  onPressed: () {
                    context.pop();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    bool isHighlight = false,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8.5),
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
            width: 90,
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
                color: isHighlight
                    ? ClinicQColors.primaryTeal
                    : ClinicQColors.textPrimary,
                fontSize: 13,
                fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w700,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
