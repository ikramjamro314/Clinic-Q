import '../../domain/entities/doctor_slots_data.dart';
import '../../domain/entities/payment_hold.dart';
import '../../domain/entities/payment_status.dart';
import '../../domain/repositories/payment_repository.dart';
import '../local/payment_local_data_source.dart';
import '../services/payment_api_service.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final PaymentApiService _apiService;
  final PaymentLocalDataSource _localDataSource;

  PaymentRepositoryImpl(this._apiService, this._localDataSource);

  @override
  Future<DoctorSlotsData> getDoctorSlots({
    required String doctorId,
    required String date,
  }) async {
    return await _apiService.getDoctorSlots(doctorId: doctorId, date: date);
  }

  @override
  Future<PaymentHold> createHold({
    required String doctorId,
    required String date,
  }) async {
    return await _apiService.createHold(
      doctorId: doctorId,
      date: date,
    );
  }

  @override
  Future<PaymentHold> resumeCheckout(String holdId) async {
    return await _apiService.resumeCheckout(holdId);
  }

  @override
  Future<PaymentStatus> getPaymentStatus(String tracker) async {
    return await _apiService.getPaymentStatus(tracker);
  }

  @override
  Future<PaymentHold?> getActiveHold(String userId) async {
    return await _localDataSource.getActiveHold(userId);
  }

  @override
  Future<void> saveActiveHold(String userId, PaymentHold hold) async {
    await _localDataSource.saveActiveHold(userId, hold);
  }

  @override
  Future<void> clearActiveHold(String userId) async {
    await _localDataSource.clearActiveHold(userId);
  }
}
