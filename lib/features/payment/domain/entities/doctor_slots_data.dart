import 'package:flutter/foundation.dart';
import 'doctor_slot.dart';

@immutable
class DoctorSlotsData {
  final String doctorId;
  final String date;
  final int amountPkr;
  final bool onlinePaymentRequired;
  final bool canBook;
  final int availableTokens;
  final int consultationMinutes;
  final int estimatedWaitMinutes;
  final DateTime? estimatedAt;
  final List<DoctorSlot> slots;

  const DoctorSlotsData({
    required this.doctorId,
    required this.date,
    required this.amountPkr,
    required this.onlinePaymentRequired,
    this.canBook = true,
    this.availableTokens = 0,
    this.consultationMinutes = 15,
    this.estimatedWaitMinutes = 0,
    this.estimatedAt,
    this.slots = const [],
  });

  bool get hasCapacity => canBook && availableTokens > 0;
  bool get hasAvailableSlots => slots.any((s) => s.isAvailable) || hasCapacity;

  String? get formattedEstimatedTime {
    if (estimatedAt == null) return null;
    final local = estimatedAt!.toLocal();
    final hour = local.hour;
    final minute = local.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${h12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }
}
