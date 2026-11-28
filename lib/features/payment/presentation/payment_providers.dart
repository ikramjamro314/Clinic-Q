import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../data/local/payment_local_data_source.dart';
import '../data/repositories/payment_repository_impl.dart';
import '../data/services/payment_api_service.dart';
import '../data/services/payment_socket_service.dart';
import '../domain/entities/doctor_slots_data.dart';
import '../domain/repositories/payment_repository.dart';
import 'viewmodels/payment_state.dart';
import 'viewmodels/payment_view_model.dart';

final paymentLocalDataSourceProvider = Provider<PaymentLocalDataSource>((ref) {
  return PaymentLocalDataSource();
});

final paymentApiServiceProvider = Provider<PaymentApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return PaymentApiService(dio);
});

final paymentSocketServiceProvider = Provider<PaymentSocketService>((ref) {
  final service = PaymentSocketService();
  ref.onDispose(() => service.dispose());
  return service;
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final apiService = ref.watch(paymentApiServiceProvider);
  final localDataSource = ref.watch(paymentLocalDataSourceProvider);
  return PaymentRepositoryImpl(apiService, localDataSource);
});

final paymentViewModelProvider =
    NotifierProvider<PaymentViewModel, PaymentState>(PaymentViewModel.new);

class DoctorSlotsParams {
  final String doctorId;
  final String date;

  const DoctorSlotsParams({required this.doctorId, required this.date});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoctorSlotsParams &&
          runtimeType == other.runtimeType &&
          doctorId == other.doctorId &&
          date == other.date;

  @override
  int get hashCode => doctorId.hashCode ^ date.hashCode;
}

final doctorSlotsProvider = FutureProvider.autoDispose
    .family<DoctorSlotsData, DoctorSlotsParams>((ref, params) async {
  return ref
      .watch(paymentRepositoryProvider)
      .getDoctorSlots(doctorId: params.doctorId, date: params.date);
});
