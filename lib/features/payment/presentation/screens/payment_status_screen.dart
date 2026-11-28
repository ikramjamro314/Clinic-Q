import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/app_routes.dart';
import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../core/widgets/buttons/clinicq_outlined_button.dart';
import '../../../../core/widgets/feedback/clinicq_error_widget.dart';
import '../../../../core/widgets/feedback/clinicq_loader.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../doctor/domain/entities/doctor_entity.dart';
import '../../../tracking/domain/entities/queue_preview.dart';
import '../../../tracking/domain/entities/token.dart';
import '../../../tracking/presentation/providers.dart';
import '../../../tracking/presentation/screens/booking_success_screen.dart';
import '../../../tracking/presentation/widgets/booking_app_bar.dart';
import '../../domain/entities/payment_status.dart';
import '../payment_providers.dart';
import '../widgets/payment_resolution_banner.dart';
import '../widgets/payment_status_card.dart';

class PaymentStatusScreen extends ConsumerStatefulWidget {
  final String tracker;
  final DoctorEntity? initialDoctor;

  const PaymentStatusScreen({
    super.key,
    required this.tracker,
    this.initialDoctor,
  });

  @override
  ConsumerState<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends ConsumerState<PaymentStatusScreen>
    with WidgetsBindingObserver {
  PaymentStatus? _currentStatus;
  String? _errorMessage;

  Timer? _pollingTimer;
  int _pollCount = 0;
  bool _isDisposed = false;
  bool _isTimedOut = false;
  StreamSubscription? _socketSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenSocketNotifications();
    _startPolling();
  }

  void _listenSocketNotifications() {
    final socketService = ref.read(paymentSocketServiceProvider);
    socketService.connect();
    _socketSub = socketService.notifications.listen((notification) {
      if (!mounted) return;
      if (notification.isBookingConfirmed || notification.isManualRefundNotified) {
        // Immediate authoritative status refresh on notification
        _checkStatus();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Resume polling on foreground
      _startPolling();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // Stop polling on background
      _stopPolling();
    }
  }

  void _startPolling() {
    _stopPolling();
    debugPrint('[PaymentStatus] Starting polling for tracker: ${widget.tracker}');
    _checkStatus();

    // Poll every 2-3 seconds with backoff after 10 attempts
    _scheduleNextPoll();
  }

  void _scheduleNextPoll() {
    if (_isDisposed) return;
    _pollingTimer?.cancel();

    // If status reached terminal state, stop polling
    if (_currentStatus != null &&
        (_currentStatus!.isPaid ||
            _currentStatus!.needsAttention ||
            _currentStatus!.isExpired ||
            _currentStatus!.isFailed)) {
      debugPrint('[PaymentStatus] Stopping polling: Terminal status reached (${_currentStatus!.status})');
      return;
    }

    _pollCount++;

    // Allow up to 18 attempts (~55 seconds total) so delayed Safepay webhooks have time to confirm
    if (_pollCount > 18) {
      debugPrint('[PaymentStatus] Verification timed out after $_pollCount attempts without server confirmation.');
      _stopPolling();
      if (mounted) {
        setState(() {
          _isTimedOut = true;
        });
      }
      return;
    }

    Duration delay = const Duration(seconds: 2);
    if (_pollCount > 10) {
      delay = const Duration(seconds: 4);
    } else if (_pollCount > 5) {
      delay = const Duration(seconds: 3);
    }

    _pollingTimer = Timer(delay, () {
      if (mounted && !_isDisposed) {
        _checkStatus().then((_) {
          _scheduleNextPoll();
        });
      }
    });
  }

  void _stopPolling() {
    if (_pollingTimer != null) {
      debugPrint('[PaymentStatus] Polling timer stopped.');
    }
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  void _handleCancelVerification() {
    _stopPolling();
    final user = ref.read(authRepositoryProvider).getCurrentUser();
    if (user != null) {
      ref.read(paymentRepositoryProvider).clearActiveHold(user.id);
      ref.read(paymentViewModelProvider.notifier).clearActiveHold(user.id);
    }
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Payment verification cancelled. Your reserved spot has been released.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _checkStatus() async {
    if (widget.tracker.isEmpty) {
      debugPrint('[PaymentStatus] Error: Empty tracker provided to PaymentStatusScreen');
      if (mounted) {
        setState(() {
          _errorMessage = 'No tracker token provided.';
        });
      }
      return;
    }

    try {
      debugPrint('[PaymentStatus] Polling status (#$_pollCount) for tracker: ${widget.tracker}...');
      final status = await ref
          .read(paymentRepositoryProvider)
          .getPaymentStatus(widget.tracker);

      if (!mounted || _isDisposed) return;

      debugPrint('[PaymentStatus] Received status: ${status.status}, isPaid=${status.isPaid}, isFailed=${status.isFailed}, isExpired=${status.isExpired}, tokenNumber=${status.tokenNumber}');

      setState(() {
        _currentStatus = status;
        _errorMessage = null;
      });

      // When paid, invalidate cached tokens and redirect to standard BookingSuccessScreen
      if (status.isPaid) {
        debugPrint('[PaymentStatus] Payment is PAID! Navigating to BookingSuccessScreen with token #${status.tokenNumber}');
        final user = ref.read(authRepositoryProvider).getCurrentUser();
        if (user != null) {
          ref.read(paymentRepositoryProvider).clearActiveHold(user.id);
          ref.read(paymentViewModelProvider.notifier).clearActiveHold(user.id);
          ref.read(appointmentViewModelProvider.notifier).fetchTokens(userId: user.id);
        }
        ref.invalidate(tokenInfoLoaderProvider);

        final date = DateTime.tryParse(status.date ?? '');
        final isToday = date != null &&
            date.year == DateTime.now().year &&
            date.month == DateTime.now().month &&
            date.day == DateTime.now().day;

        final effectiveDoctor = widget.initialDoctor ??
            DoctorEntity(
              id: '',
              name: 'Doctor',
              specialty: 'General Practice',
              clinicName: 'Clinic',
              rating: 5.0,
              reviewCount: 0,
              price: status.amountPkr?.toDouble() ?? 0.0,
              durationMinutes: status.reservedMinutes ?? 15,
            );

        final userId = user?.id ?? '';
        final clinicId = effectiveDoctor.clinicId ?? '';

        final token = Token(
          id: status.tokenId ?? '',
          doctorId: effectiveDoctor.id,
          clinicId: clinicId,
          userId: userId,
          tokenNumber: status.tokenNumber,
          doctorName: effectiveDoctor.name,
          clinicName: effectiveDoctor.clinicName,
          appointmentDate: status.date,
          status: 'booked',
          estimatedWaitMinutes: status.reservedMinutes,
          payment: const TokenPaymentInfo(status: 'paid', provider: 'safepay'),
        );

        context.go(
          AppRoutes.bookingSuccess,
          extra: BookingSuccessParams(
            doctor: effectiveDoctor,
            preview: QueuePreview(
              nowServingNumber: 0,
              nextTokenNumber: status.tokenNumber ?? 0,
              patientsAheadCount: 0,
              estimatedWaitMinutes: status.reservedMinutes ?? 0,
            ),
            token: token,
            selectedDate: date ?? DateTime.now(),
            isToday: isToday,
          ),
        );
        return;
      } else if (status.isFailed || status.isExpired) {
        // When payment is rejected or reservation expires, immediately release/clear the hold
        final user = ref.read(authRepositoryProvider).getCurrentUser();
        if (user != null) {
          ref.read(paymentRepositoryProvider).clearActiveHold(user.id);
          ref.read(paymentViewModelProvider.notifier).clearActiveHold(user.id);
        }
      }
    } catch (e) {
      if (!mounted || _isDisposed) return;
      setState(() {
        // Do not infer failure or charge absence; keep retrying on connection errors
        _errorMessage = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stopPolling();
    _socketSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.initialDoctor;
    final doctorName = doctor?.name ?? 'Dr. Specialist';
    final clinicName = doctor?.clinicName ?? 'Clinic';

    final isVerifying = (_currentStatus == null || _currentStatus!.isPending) && !_isTimedOut;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleCancelVerification();
        }
      },
      child: Scaffold(
        backgroundColor: ClinicQColors.appBackground,
        appBar: BookingAppBar(
          title: 'Book a token',
          stepText: '3 of 3',
          onBack: _handleCancelVerification,
        ),
        body: SafeArea(
          child: isVerifying
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ClinicQLoader(),
                        const SizedBox(height: 20),
                        const Text(
                          'Verifying with Safepay...',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ClinicQColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Waiting for server confirmation. Your queue spot is held.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: ClinicQColors.textSecondary,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),
                        OutlinedButton(
                          onPressed: _handleCancelVerification,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 11,
                            ),
                          ),
                          child: const Text(
                            'Cancel Verification & Release Spot',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 16.0,
                  ),
                  child: Column(
                    children: [
                      if (_isTimedOut) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: ClinicQColors.cardBorder),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFEF3C7),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.hourglass_bottom_rounded,
                                  color: Color(0xFFD97706),
                                  size: 36,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Verification Taking Longer',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: ClinicQColors.textPrimary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Safepay takes a moment to deliver webhook confirmations to our server. If your payment was deducted, your token is being created.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: ClinicQColors.textSecondary,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 20),
                              ClinicQButton(
                                label: 'Check Status Again',
                                gradient: ClinicQColors.gradientPrimary,
                                onPressed: () {
                                  setState(() {
                                    _isTimedOut = false;
                                    _pollCount = 0;
                                  });
                                  _startPolling();
                                },
                              ),
                              const SizedBox(height: 10),
                              ClinicQOutlinedButton(
                                label: 'Check My Appointments',
                                borderColor: ClinicQColors.cardBorder,
                                textColor: ClinicQColors.textPrimary,
                                onPressed: () => context.go('/appointments'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ] else if (_currentStatus != null)
                        PaymentStatusCard(
                          status: _currentStatus!,
                          doctorName: doctorName,
                          clinicName: clinicName,
                        )
                      else if (_errorMessage != null)
                        ClinicQErrorWidget(
                          message: _errorMessage!,
                          onRetry: _checkStatus,
                        ),

                      const SizedBox(height: 16),

                      // Needs attention or refund banner
                      if (_currentStatus != null &&
                          _currentStatus!.needsAttention) ...[
                        PaymentResolutionBanner(
                          resolution: _currentStatus!.resolution,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // CTA Actions based on state
                      if (_currentStatus != null) _buildActions(_currentStatus!),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildActions(PaymentStatus status) {
    if (status.isPaid) {
      return Column(
        children: [
          ClinicQButton(
            label: 'View Live Queue Tracking',
            gradient: ClinicQColors.gradientPrimary,
            onPressed: () {
              if (status.tokenId != null && status.tokenId!.isNotEmpty) {
                context.push('/tracking/${status.tokenId}');
              } else {
                context.go('/queue');
              }
            },
          ),
          const SizedBox(height: 10),
          ClinicQOutlinedButton(
            label: 'Back to Home',
            borderColor: ClinicQColors.primaryTeal,
            textColor: ClinicQColors.primaryTeal,
            onPressed: () => context.go('/home'),
          ),
        ],
      );
    } else if (status.needsAttention) {
      return Column(
        children: [
          ClinicQButton(
            label: 'Refresh Verification Status',
            gradient: ClinicQColors.gradientPrimary,
            onPressed: _checkStatus,
          ),
          const SizedBox(height: 10),
          ClinicQOutlinedButton(
            label: 'Back to Home',
            borderColor: ClinicQColors.primaryTeal,
            textColor: ClinicQColors.primaryTeal,
            onPressed: () => context.go('/home'),
          ),
        ],
      );
    } else if (status.isExpired || status.isFailed) {
      return Column(
        children: [
          ClinicQButton(
            label: 'Try Booking Again',
            gradient: ClinicQColors.gradientPrimary,
            onPressed: () {
              if (widget.initialDoctor != null) {
                context.go(
                  '/booking/confirm?doctorId=${widget.initialDoctor!.id}&clinicId=${widget.initialDoctor!.clinicId ?? ""}',
                  extra: widget.initialDoctor,
                );
              } else {
                context.go('/home');
              }
            },
          ),
          const SizedBox(height: 10),
          ClinicQOutlinedButton(
            label: 'Back to Home',
            borderColor: ClinicQColors.primaryTeal,
            textColor: ClinicQColors.primaryTeal,
            onPressed: () => context.go('/home'),
          ),
        ],
      );
    } else {
      // Pending
      return Column(
        children: [
          ClinicQOutlinedButton(
            label: 'Refresh Now',
            borderColor: ClinicQColors.primaryTeal,
            textColor: ClinicQColors.primaryTeal,
            onPressed: _checkStatus,
          ),
        ],
      );
    }
  }
}
