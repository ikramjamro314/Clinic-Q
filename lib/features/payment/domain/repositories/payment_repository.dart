import '../entities/doctor_slots_data.dart';
import '../entities/payment_hold.dart';
import '../entities/payment_status.dart';

abstract class PaymentRepository {
  /// Fetches capacity, ETA, and consultation fee for a doctor on a specific date.
  Future<DoctorSlotsData> getDoctorSlots({
    required String doctorId,
    required String date,
  });

  /// Requests a hold on queue capacity before proceeding to checkout.
  /// Sends ONLY doctor and date.
  Future<PaymentHold> createHold({
    required String doctorId,
    required String date,
  });

  /// Resumes checkout preparation for an existing hold.
  /// Calls `POST /api/payments/holds/:holdId/checkout`.
  Future<PaymentHold> resumeCheckout(String holdId);

  /// Polls payment and token allocation status for a given Safepay tracker token.
  Future<PaymentStatus> getPaymentStatus(String tracker);

  /// Retrieves the active pending hold for the logged-in patient, if any.
  Future<PaymentHold?> getActiveHold(String userId);

  /// Stores the pending hold for the user to support resumption.
  Future<void> saveActiveHold(String userId, PaymentHold hold);

  /// Clears the pending hold once completed or expired.
  Future<void> clearActiveHold(String userId);
}
