import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:clinic_q/push_service.dart';
import '../../../../app/app_routes.dart';

import '../../../../app/theme/clinic_q_colors.dart';
import '../../../../core/widgets/feedback/clinicq_loader.dart';
import '../../../../core/widgets/feedback/clinicq_error_widget.dart';
import '../../../../core/widgets/buttons/clinicq_button.dart';
import '../../../../core/widgets/buttons/clinicq_outlined_button.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../home/presentation/widgets/home_bottom_nav_bar.dart';
import '../../../doctor/presentation/doctor_providers.dart';
import '../../../doctor/domain/entities/doctor_entity.dart';
import '../../domain/entities/token.dart';
import '../providers.dart';
import '../utils/booking_date_utils.dart';
import '../widgets/booking_app_bar.dart';
import '../widgets/today_queue_card.dart';
import '../widgets/tracking_alert_card.dart';
import '../widgets/tracking_queue_lineup.dart';
import '../widgets/tracking_queue_timeline.dart';
import '../../../../core/utils/time_utils.dart';
import '../widgets/metric_stat_box.dart';
import '../widgets/queue_status_badge.dart';
import '../widgets/upcoming_token_card.dart';

/// Resolves the Doctor associated with a given Token ID
final trackingDoctorProvider = FutureProvider.autoDispose
    .family<DoctorEntity?, String>((ref, tokenId) async {
      try {
        // 1. Check in-memory tokens
        final inMemTokens = ref.read(appointmentViewModelProvider).tokens;
        final inMemToken = inMemTokens
            .where((t) => t.id == tokenId)
            .firstOrNull;
        if (inMemToken != null && inMemToken.doctorId.isNotEmpty) {
          return ref
              .read(doctorRepositoryProvider)
              .getDoctorById(inMemToken.doctorId);
        }

        // 2. Check repository tokens
        final tokens = await ref
            .read(appointmentRepositoryProvider)
            .getTokens();
        final token = tokens.where((t) => t.id == tokenId).firstOrNull;
        if (token != null && token.doctorId.isNotEmpty) {
          return ref
              .read(doctorRepositoryProvider)
              .getDoctorById(token.doctorId);
        }

        // 3. Fallback to cached tokens in SQLite
        final cached = await ref
            .read(tokensLocalDataSourceProvider)
            .getCachedTokens();
        final cachedToken = cached.where((t) => t.id == tokenId).firstOrNull;
        if (cachedToken != null && cachedToken.doctorId.isNotEmpty) {
          return ref
              .read(doctorRepositoryProvider)
              .getDoctorById(cachedToken.doctorId);
        }
      } catch (e) {
        debugPrint(
          '[Tracking] Failed to resolve doctor for tokenId=$tokenId: $e',
        );
      }
      return null;
    });

/// Checks if there is an active token for the current user (strictly latest active appointment)
final activeTokenLookupProvider = FutureProvider.autoDispose<Token?>((
  ref,
) async {
  final appState = ref.watch(appointmentViewModelProvider);
  final currentUser = ref.watch(authRepositoryProvider).getCurrentUser();

  bool isTokenActive(Token t) => t.isActiveStatus;

  // 1. Check in-memory state first
  if (appState.tokens.isNotEmpty) {
    final activeList = appState.tokens.where((t) {
      if (!isTokenActive(t)) return false;
      if (currentUser != null && t.userId != currentUser.id) {
        return false;
      }
      return true;
    }).toList();

    if (activeList.isNotEmpty) {
      activeList.sort(
        (a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''),
      );
      return activeList.first;
    }
  }

  // 2. Fetch from repository (network + cache)
  try {
    final tokens = await ref
        .read(appointmentRepositoryProvider)
        .getTokens(userId: currentUser?.id);

    final userActiveTokens = tokens.where((t) {
      if (!isTokenActive(t)) return false;
      if (currentUser != null && t.userId != currentUser.id) {
        return false;
      }
      return true;
    }).toList();

    if (userActiveTokens.isNotEmpty) {
      userActiveTokens.sort(
        (a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''),
      );
      return userActiveTokens.first;
    }
  } catch (e) {
    debugPrint('[Tracking] Error looking up active token from network: $e');
  }

  // 3. Fallback to local DB cache directly
  try {
    final cached = await ref
        .read(tokensLocalDataSourceProvider)
        .getCachedTokens();
    if (cached.isNotEmpty) {
      final activeCached = cached
          .map(
            (r) => Token(
              id: r.id,
              doctorId: r.doctorId,
              clinicId: r.clinicId,
              userId: r.userId,
              notes: r.notes,
              status: r.status,
              tokenNumber: r.tokenNumber,
              createdAt: r.createdAt,
              isFromCache: true,
            ),
          )
          .where((t) {
            if (!t.isActiveStatus) return false;
            if (currentUser != null && t.userId != currentUser.id) {
              return false;
            }
            return true;
          })
          .toList();

      if (activeCached.isNotEmpty) {
        activeCached.sort(
          (a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''),
        );
        return activeCached.first;
      }
    }
  } catch (e) {
    debugPrint('[Tracking] Local cache token lookup error: $e');
  }

  return null;
});

/// Empty state shown when the user has no active appointment to track
/// (none booked, or the latest token was cancelled / completed / skipped).
Widget _buildNoActiveTokenBody(BuildContext context) {
  return Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: ClinicQColors.primaryTeal.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.track_changes_rounded,
              color: ClinicQColors.primaryTeal,
              size: 48,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Active Token',
            style: TextStyle(
              color: ClinicQColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'You do not have any active appointments at the moment.',
            style: TextStyle(color: ClinicQColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ClinicQButton(
            label: 'Book an Appointment',
            gradient: ClinicQColors.gradientPrimary,
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
    ),
  );
}

class TrackingScreen extends ConsumerStatefulWidget {
  final String? tokenId;

  const TrackingScreen({super.key, this.tokenId});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  @override
  void initState() {
    super.initState();
    PushService.onQueueScreen = true;
  }

  @override
  void dispose() {
    PushService.onQueueScreen = false;
    super.dispose();
  }

  void _handleNavigation(BuildContext context, int index) {
    if (index == 0) {
      context.go(AppRoutes.clinics);
    } else if (index == 1) {
      context.go(AppRoutes.doctors);
    } else if (index == 2) {
      context.go(AppRoutes.home);
    } else if (index == 3) {
      // Already on Queue/Tracking tab
    } else if (index == 4) {
      context.go(AppRoutes.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSpecificToken =
        widget.tokenId != null &&
        widget.tokenId != 'none' &&
        widget.tokenId != 'active';

    return Scaffold(
      backgroundColor: ClinicQColors.appBackground,
      appBar: BookingAppBar(
        title: 'Live Tracking',
        onBack: () => context.go(AppRoutes.home),
        trailing: IconButton(
          icon: const Icon(
            Icons.history_rounded,
            color: ClinicQColors.textPrimary,
          ),
          onPressed: () => context.push(AppRoutes.appointmentHistory),
          tooltip: 'Appointment History',
        ),
      ),
      body: hasSpecificToken
          ? _TrackingBody(tokenId: widget.tokenId!)
          : _buildActiveLookupBody(context),
      bottomNavigationBar: HomeBottomNavBar(
        currentIndex: 3,
        onTap: (index) => _handleNavigation(context, index),
      ),
    );
  }

  Widget _buildActiveLookupBody(BuildContext context) {
    final activeTokenAsync = ref.watch(activeTokenLookupProvider);

    return activeTokenAsync.when(
      loading: () => const Center(child: ClinicQLoader()),
      error: (err, stack) => Center(
        child: ClinicQErrorWidget(
          message: 'Failed to look up active appointments.',
          onRetry: () => ref.refresh(activeTokenLookupProvider),
        ),
      ),
      data: (activeToken) {
        if (activeToken == null) {
          return _buildNoActiveTokenBody(context);
        }
        return _TrackingBody(tokenId: activeToken.id);
      },
    );
  }
}

class _TrackingBody extends ConsumerWidget {
  final String tokenId;

  const _TrackingBody({required this.tokenId});

  String _formatLastSynced(DateTime dateTime) {
    return TimeUtils.formatDateTimeTo12Hour(dateTime, includeSeconds: true);
  }

  void _showCancelDialog(
    BuildContext context,
    WidgetRef ref, {
    int? paidAmount,
  }) {
    final formattedFee = (paidAmount != null && paidAmount > 0)
        ? 'PKR ${paidAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}'
        : 'PKR 1,500';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 22),
        actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFDC2626),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Cancel Appointment?',
                style: TextStyle(
                  fontSize: 18,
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
            // Prominent Non-Refundable Warning Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFECACA), width: 1.2),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFB91C1C),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You paid $formattedFee online. This fee is non-refundable and will not be returned.',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF991B1B),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Are you sure you want to cancel this appointment token? Your spot in the queue will be lost and this action cannot be undone.',
              style: TextStyle(
                fontSize: 13,
                color: ClinicQColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClinicQButton(
                label: 'No, Keep It',
                gradient: ClinicQColors.gradientPrimary,
                height: 44,
                onPressed: () => Navigator.pop(ctx),
              ),
              const SizedBox(height: 8),
              ClinicQOutlinedButton(
                label: 'Yes, Cancel Appointment',
                borderColor: const Color(0xFFFECACA),
                textColor: const Color(0xFFDC2626),
                height: 40,
                onPressed: () async {
                  final container = ProviderScope.containerOf(context);
                  final scaffoldMessenger = ScaffoldMessenger.of(context);
                  final router = GoRouter.of(context);

                  // Dismiss confirmation dialog first
                  Navigator.pop(ctx);

                  // Show loading overlay
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (BuildContext loadingContext) {
                      return const Center(child: ClinicQLoader());
                    },
                  );

                  final trackingNotifier = container.read(
                    trackingViewModelProvider(tokenId).notifier,
                  );
                  final success = await trackingNotifier.cancelTrackingToken();

                  // Dismiss loading dialog
                  if (context.mounted) {
                    Navigator.of(context, rootNavigator: true).pop();
                  }

                  if (success) {
                    container.invalidate(activeTokenLookupProvider);
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('Appointment cancelled successfully.'),
                      ),
                    );
                    router.go(AppRoutes.home);
                  } else {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          container
                                  .read(trackingViewModelProvider(tokenId))
                                  .errorMessage ??
                              'Failed to cancel appointment.',
                        ),
                        backgroundColor: ClinicQColors.errorIcon,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<TrackingState>(trackingViewModelProvider(tokenId), (
      previous,
      next,
    ) {
      final snapshot = next.snapshot;
      if (snapshot == null) return;

      if (snapshot.isCompleted) {
        context.go('/tracking/$tokenId/completed');
        return;
      }

      // Cancelled / skipped / missed / etc. — leave tracking for home.
      // User-initiated cancels are handled by the cancel flow itself.
      if (snapshot.isClosed) {
        if (next.wasUserCancelled) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              snapshot.isCancelled
                  ? 'Your appointment token has been cancelled.'
                  : 'Your appointment token is no longer active.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
        context.go(AppRoutes.home);
      }
    });

    final trackingState = ref.watch(trackingViewModelProvider(tokenId));
    final doctorAsync = ref.watch(trackingDoctorProvider(tokenId));

    // Live data only: when the token reaches a terminal status (cancelled,
    // completed, skipped...), reset to the "No Active Token" screen instead
    // of rendering any queue UI. Covers reopening the screen after the
    // provider was recreated (ref.listen only fires on changes).
    final snapshot = trackingState.snapshot;
    final knownToken = ref
        .watch(appointmentViewModelProvider)
        .tokens
        .where((t) => t.id == tokenId)
        .firstOrNull;
    final int? paidFee =
        knownToken?.payment?.amountPkr ??
        (doctorAsync.value != null && doctorAsync.value!.price > 0
            ? doctorAsync.value!.price.toInt()
            : null);
    final isTokenDead =
        (snapshot?.isClosed ?? false) ||
        (knownToken != null && knownToken.isClosedStatus);

    if (isTokenDead) {
      return SafeArea(child: _buildNoActiveTokenBody(context));
    }

    return SafeArea(
      child: Column(
        children: [
          if (trackingState.snapshot?.status == 'paused')
            Container(
              width: double.infinity,
              color: Colors.amber.shade800,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: const Row(
                children: [
                  Icon(
                    Icons.pause_circle_filled,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'The doctor is currently on break. The queue is temporarily paused.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: trackingState.isLoading
                ? const Center(child: ClinicQLoader())
                : trackingState.errorMessage != null
                ? Center(
                    child: ClinicQErrorWidget(
                      message: trackingState.errorMessage!,
                      onRetry: () =>
                          ref.refresh(trackingViewModelProvider(tokenId)),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 10.0,
                    ),
                    child: Builder(
                      builder: (context) {
                        final snapshot = trackingState.snapshot;
                        final doctor = doctorAsync.value;
                        // Use the API's authoritative boolean flags directly.
                        // isQueueActive is set by the /queue/live endpoint.
                        // Fall back to currentTokenNumber > 0 for the token
                        // fallback path which does not return this boolean.
                        final isQueueRunning =
                            snapshot != null &&
                            (snapshot.isQueueActive ||
                                snapshot.currentTokenNumber > 0 ||
                                snapshot.status.toLowerCase() == 'serving' ||
                                snapshot.status.toLowerCase() ==
                                    'in_progress' ||
                                snapshot.status.toLowerCase() == 'called' ||
                                snapshot.queueStatus?.toUpperCase() ==
                                    'ACTIVE' ||
                                snapshot.queueStatus?.toUpperCase() ==
                                    'RUNNING' ||
                                snapshot.queueStatus?.toUpperCase() ==
                                    'OPEN') &&
                            !snapshot.isQueuePaused;

                        if (!isQueueRunning && snapshot != null) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Date & Status Row
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    BookingDateUtils.formatTodayHeader(
                                      DateTime.now(),
                                    ),
                                    style: const TextStyle(
                                      color: ClinicQColors.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const QueueStatusBadge(
                                    text: 'Queue not started',
                                    backgroundColor: Color(0xFFFFFBEB),
                                    borderColor: Color(0xFFFDE68A),
                                    textColor: Color(0xFFD97706),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              // Upcoming Appointment Token Card (Using running queue gradient theme)
                              UpcomingTokenCard(
                                tokenNumber: snapshot.yourTokenNumber,
                                doctor: doctor,
                                customStartTime: doctor?.startTime,
                              ),
                              const SizedBox(height: 16),

                              // Informational Notice on Queue Not Started
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFBFDBFE),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFDBEAFE),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.notifications_active_outlined,
                                            color: Color(0xFF1D4ED8),
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Expanded(
                                          child: Text(
                                            'Queue has not started yet',
                                            style: TextStyle(
                                              color: Color(0xFF1E3A8A),
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'The doctor is scheduled to start seeing patients at ${TimeUtils.formatTo12Hour(doctor?.startTime ?? "09:00")}. Live queue tracking and wait time metrics will automatically activate as soon as consultations begin.\n\nYou will receive a notification when the queue starts and when your turn is close, so you don\'t have to wait in line.',
                                      style: const TextStyle(
                                        color: Color(0xFF1E40AF),
                                        fontSize: 13,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Read-only Alert card
                              const TrackingAlertCard(),
                              const SizedBox(height: 20),

                              // Restyled Cancel Button
                              if (snapshot.isCancellable)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 24.0,
                                    top: 4.0,
                                  ),
                                  child: ClinicQOutlinedButton(
                                    label: 'Cancel my token',
                                    borderColor: const Color(0xFFFECACA),
                                    textColor: const Color(0xFFDC2626),
                                    onPressed: () => _showCancelDialog(
                                      context,
                                      ref,
                                      paidAmount: paidFee,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Date & Queue Status Row in Content
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  BookingDateUtils.formatTodayHeader(
                                    DateTime.now(),
                                  ),
                                  style: const TextStyle(
                                    color: ClinicQColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const QueueStatusBadge(text: 'Queue running'),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Tracking Card from Reference Design
                            if (snapshot != null) ...[
                              TodayQueueCard(
                                nowServingNumber: snapshot.currentTokenNumber,
                                yourTokenNumber: snapshot.yourTokenNumber,
                                label: 'Your token',
                              ),
                              const SizedBox(height: 14),

                              // Two Stat Boxes: Ahead of you & About (wait time)
                              Row(
                                children: [
                                  Expanded(
                                    child: MetricStatBox(
                                      label: 'Ahead of you',
                                      value: '${snapshot.patientsAheadCount}',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: MetricStatBox(
                                      label: 'About',
                                      value:
                                          snapshot.estimatedWaitMinutes != null
                                          ? '${snapshot.estimatedWaitMinutes} min'
                                          : (snapshot.status == 'paused' ||
                                                    snapshot.queueStatus ==
                                                        'PAUSED'
                                                ? 'Paused'
                                                : '--'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Horizontal Visual Lineup of Queue (Tokens without '#')
                              TrackingQueueLineup(
                                snapshot: snapshot,
                                doctor: doctorAsync.value,
                              ),
                              const SizedBox(height: 20),

                              // Queue Status Timeline
                              TrackingQueueTimeline(snapshot: snapshot),
                              const SizedBox(height: 16),

                              // Last synced timestamp
                              Center(
                                child: Text(
                                  'Last synced at: ${_formatLastSynced(snapshot.lastSyncedAt)}',
                                  style: const TextStyle(
                                    color: ClinicQColors.textTertiary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Alert Me Widget placed below Last synced and above Cancel button
                              const TrackingAlertCard(),
                              const SizedBox(height: 20),
                            ],

                            // Restyled Cancel Button (Secondary & Destructive in tone, sits safely above bottom bar)
                            if (snapshot != null && snapshot.isCancellable)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 24.0,
                                  top: 4.0,
                                ),
                                child: ClinicQOutlinedButton(
                                  label: 'Cancel my token',
                                  borderColor: const Color(0xFFFECACA),
                                  textColor: const Color(0xFFDC2626),
                                  onPressed: () => _showCancelDialog(
                                    context,
                                    ref,
                                    paidAmount: paidFee,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
