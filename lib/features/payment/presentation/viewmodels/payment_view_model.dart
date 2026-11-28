import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/payment_hold.dart';
import '../../domain/exceptions/payment_exceptions.dart';
import '../../domain/utils/payment_security_utils.dart';
import '../payment_providers.dart';
import 'payment_state.dart';

class PaymentViewModel extends Notifier<PaymentState> {
  @override
  PaymentState build() {
    return const PaymentState();
  }

  Future<void> loadDoctorSlots({
    required String doctorId,
    required String date,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final slotsData = await ref
          .read(paymentRepositoryProvider)
          .getDoctorSlots(doctorId: doctorId, date: date);

      state = state.copyWith(isLoading: false, slotsData: slotsData);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> checkActiveHold(String userId) async {
    try {
      final hold = await ref
          .read(paymentRepositoryProvider)
          .getActiveHold(userId);
      state = state.copyWith(activeHold: hold);
    } catch (_) {}
  }

  /// Initiates capacity hold before checkout.
  /// Sends ONLY doctorId and date as required by backend.
  ///
  /// Contract:
  /// - HTTP 201 (checkoutStatus == "ready"): checkoutUrl is non-null -> return immediately.
  /// - HTTP 202 (checkoutStatus == "preparing"): holdId created, checkoutUrl == null ->
  ///   Do NOT call createHold() again! Instead, polls resumeCheckout(holdId).
  Future<PaymentHold?> createHold({
    required String doctorId,
    required String date,
    required String userId,
  }) async {
    debugPrint(
      '[PaymentVM] createHold called: doctorId=$doctorId, date=$date, userId=$userId',
    );
    state = state.copyWith(isSubmittingHold: true, clearError: true);
    final repo = ref.read(paymentRepositoryProvider);

    try {
      final hold = await repo.createHold(doctorId: doctorId, date: date);

      debugPrint(
        '[PaymentVM] Hold response: holdId=${hold.holdId}, status=${hold.checkoutStatus}, canResume=${hold.canResume}, retryAfter=${hold.retryAfterSeconds}s, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(hold.checkoutUrl)}',
      );

      await repo.saveActiveHold(userId, hold);
      state = state.copyWith(activeHold: hold);

      // If checkout URL is already available (HTTP 201), return immediately
      if (hold.checkoutUrl != null && hold.checkoutUrl!.isNotEmpty) {
        state = state.copyWith(isSubmittingHold: false, clearError: true);
        return hold;
      }

      // If hold was created but checkout is preparing (HTTP 202), poll resumeCheckout
      // DO NOT call createHold again!
      return await _pollResumeCheckout(initialHold: hold, userId: userId);
    } on HoldExistsException catch (e) {
      final existing = e.existingHold;
      debugPrint(
        '[PaymentVM] HoldExistsException: holdId=${existing.holdId}, status=${existing.checkoutStatus}, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(existing.checkoutUrl)}',
      );

      await repo.saveActiveHold(userId, existing);
      state = state.copyWith(activeHold: existing);

      // If existing hold has checkoutUrl ready, return immediately
      if (existing.checkoutUrl != null && existing.checkoutUrl!.isNotEmpty) {
        state = state.copyWith(isSubmittingHold: false, clearError: true);
        return existing;
      }

      // If existing hold is preparing, poll resumeCheckout endpoint
      if (existing.holdId.isNotEmpty) {
        return await _pollResumeCheckout(initialHold: existing, userId: userId);
      }

      state = state.copyWith(isSubmittingHold: false, clearError: true);
      return existing;
    } on PaymentNotActionableException catch (e) {
      debugPrint('[PaymentVM] PaymentNotActionableException: ${e.message}');
      await repo.clearActiveHold(userId);
      state = state.copyWith(
        isSubmittingHold: false,
        clearActiveHold: true,
        errorMessage: e.message,
      );
      return null;
    } on RateLimitExceededException catch (e) {
      debugPrint('[PaymentVM] RateLimitExceededException: ${e.message}');
      state = state.copyWith(
        isSubmittingHold: false,
        errorMessage:
            'Too many checkout attempts. Please wait 30 seconds before tapping Pay again.',
      );
      return null;
    } on ShiftLimitReachedException catch (e) {
      debugPrint('[PaymentVM] ShiftLimitReachedException: ${e.message}');
      state = state.copyWith(isSubmittingHold: false, errorMessage: e.message);
      return null;
    } on ShiftEndedException catch (e) {
      debugPrint('[PaymentVM] ShiftEndedException: ${e.message}');
      state = state.copyWith(isSubmittingHold: false, errorMessage: e.message);
      return null;
    } on QueueFullException catch (e) {
      debugPrint('[PaymentVM] QueueFullException: ${e.message}');
      state = state.copyWith(isSubmittingHold: false, errorMessage: e.message);
      return null;
    } on SlotTakenException catch (e) {
      debugPrint('[PaymentVM] SlotTakenException: ${e.message}');
      state = state.copyWith(isSubmittingHold: false, errorMessage: e.message);
      return null;
    } on CheckoutFailedException catch (e) {
      debugPrint('[PaymentVM] CheckoutFailedException: ${e.message}');
      state = state.copyWith(isSubmittingHold: false, errorMessage: e.message);
      return null;
    } catch (e) {
      debugPrint('[PaymentVM] Unexpected error in createHold: $e');
      state = state.copyWith(
        isSubmittingHold: false,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Manually resumes checkout for an existing hold.
  Future<PaymentHold?> resumeCheckout({
    required String holdId,
    required String userId,
  }) async {
    debugPrint(
      '[PaymentVM] resumeCheckout called: holdId=$holdId, userId=$userId',
    );
    state = state.copyWith(isSubmittingHold: true, clearError: true);
    final repo = ref.read(paymentRepositoryProvider);

    try {
      final hold = await repo.resumeCheckout(holdId);
      debugPrint(
        '[PaymentVM] Direct resume response: status=${hold.checkoutStatus}, canResume=${hold.canResume}, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(hold.checkoutUrl)}',
      );

      await repo.saveActiveHold(userId, hold);
      state = state.copyWith(activeHold: hold);

      if (hold.checkoutUrl != null && hold.checkoutUrl!.isNotEmpty) {
        state = state.copyWith(isSubmittingHold: false, clearError: true);
        return hold;
      }

      if (hold.canResume == false) {
        await repo.clearActiveHold(userId);
        state = state.copyWith(
          isSubmittingHold: false,
          clearActiveHold: true,
          errorMessage:
              'This payment reservation has expired or is no longer payable.',
        );
        return null;
      }

      return await _pollResumeCheckout(initialHold: hold, userId: userId);
    } on PaymentNotActionableException catch (e) {
      debugPrint(
        '[PaymentVM] PaymentNotActionableException during resume: ${e.message}',
      );
      await repo.clearActiveHold(userId);
      state = state.copyWith(
        isSubmittingHold: false,
        clearActiveHold: true,
        errorMessage: e.message,
      );
      return null;
    } catch (e) {
      debugPrint('[PaymentVM] Error during resumeCheckout: $e');
      state = state.copyWith(
        isSubmittingHold: false,
        errorMessage: e.toString(),
      );
      return null;
    }
  }

  /// Polls the dedicated `POST /api/payments/holds/:holdId/checkout` endpoint.
  /// Does NOT call createHold() again, preventing rate limit issues.
  Future<PaymentHold?> _pollResumeCheckout({
    required PaymentHold initialHold,
    required String userId,
    int maxAttempts = 5,
  }) async {
    final repo = ref.read(paymentRepositoryProvider);
    PaymentHold currentHold = initialHold;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (currentHold.canResume == false) {
        debugPrint('[PaymentVM] canResume is false. Halting resume polling.');
        await repo.clearActiveHold(userId);
        state = state.copyWith(
          isSubmittingHold: false,
          clearActiveHold: true,
          errorMessage:
              'This payment reservation has expired or is no longer payable.',
        );
        return null;
      }

      // Respect retryAfterSeconds from server (clamped between 3 and 10s)
      final waitSeconds =
          (currentHold.retryAfterSeconds != null &&
              currentHold.retryAfterSeconds! > 0)
          ? currentHold.retryAfterSeconds!.clamp(3, 10)
          : 3;

      debugPrint(
        '[PaymentVM] Safepay checkout preparing (status=${currentHold.checkoutStatus}). Waiting ${waitSeconds}s before resume attempt $attempt of $maxAttempts (holdId=${currentHold.holdId})...',
      );

      await Future.delayed(Duration(seconds: waitSeconds));

      try {
        currentHold = await repo.resumeCheckout(currentHold.holdId);
        debugPrint(
          '[PaymentVM] Resume attempt $attempt response: status=${currentHold.checkoutStatus}, canResume=${currentHold.canResume}, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(currentHold.checkoutUrl)}',
        );

        await repo.saveActiveHold(userId, currentHold);
        state = state.copyWith(activeHold: currentHold);

        // Success: Checkout URL is now ready
        if (currentHold.checkoutUrl != null &&
            currentHold.checkoutUrl!.isNotEmpty) {
          debugPrint(
            '[PaymentVM] Safepay checkout URL acquired on attempt $attempt!',
          );
          state = state.copyWith(isSubmittingHold: false, clearError: true);
          return currentHold;
        }

        if (currentHold.canResume == false) {
          await repo.clearActiveHold(userId);
          state = state.copyWith(
            isSubmittingHold: false,
            clearActiveHold: true,
            errorMessage:
                'This payment reservation has expired or is no longer payable.',
          );
          return null;
        }
      } on PaymentNotActionableException catch (e) {
        await repo.clearActiveHold(userId);
        state = state.copyWith(
          isSubmittingHold: false,
          clearActiveHold: true,
          errorMessage: e.message,
        );
        return null;
      } catch (e) {
        debugPrint('[PaymentVM] Resume attempt $attempt error: $e');
        if (attempt == maxAttempts) {
          state = state.copyWith(
            isSubmittingHold: false,
            errorMessage:
                'Checkout connection taking longer than expected. Please tap Resume Checkout.',
          );
          return currentHold;
        }
      }
    }

    state = state.copyWith(isSubmittingHold: false);
    return currentHold;
  }

  Future<void> clearActiveHold(String userId) async {
    await ref.read(paymentRepositoryProvider).clearActiveHold(userId);
    state = state.copyWith(clearActiveHold: true);
  }
}
