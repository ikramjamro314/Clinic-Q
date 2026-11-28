import 'package:flutter/foundation.dart';
import '../../domain/entities/doctor_slots_data.dart';
import '../../domain/entities/payment_hold.dart';
import '../../domain/entities/payment_status.dart';

@immutable
class PaymentState {
  final bool isLoading;
  final bool isSubmittingHold;
  final String? errorMessage;
  final DoctorSlotsData? slotsData;
  final PaymentHold? activeHold;
  final PaymentStatus? paymentStatus;

  const PaymentState({
    this.isLoading = false,
    this.isSubmittingHold = false,
    this.errorMessage,
    this.slotsData,
    this.activeHold,
    this.paymentStatus,
  });

  PaymentState copyWith({
    bool? isLoading,
    bool? isSubmittingHold,
    String? errorMessage,
    DoctorSlotsData? slotsData,
    PaymentHold? activeHold,
    PaymentStatus? paymentStatus,
    bool clearError = false,
    bool clearActiveHold = false,
  }) {
    return PaymentState(
      isLoading: isLoading ?? this.isLoading,
      isSubmittingHold: isSubmittingHold ?? this.isSubmittingHold,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      slotsData: slotsData ?? this.slotsData,
      activeHold: clearActiveHold ? null : (activeHold ?? this.activeHold),
      paymentStatus: paymentStatus ?? this.paymentStatus,
    );
  }
}
