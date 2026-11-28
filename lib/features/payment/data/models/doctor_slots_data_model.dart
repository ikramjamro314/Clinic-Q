import '../../domain/entities/doctor_slots_data.dart';
import 'doctor_slot_model.dart';

class DoctorSlotsDataModel extends DoctorSlotsData {
  const DoctorSlotsDataModel({
    required super.doctorId,
    required super.date,
    required super.amountPkr,
    required super.onlinePaymentRequired,
    super.canBook = true,
    super.availableTokens = 0,
    super.consultationMinutes = 15,
    super.estimatedWaitMinutes = 0,
    super.estimatedAt,
    super.slots = const [],
  });

  factory DoctorSlotsDataModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'] as List<dynamic>? ?? [];
    final parsedSlots = rawSlots
        .whereType<Map<String, dynamic>>()
        .map((s) => DoctorSlotModel.fromJson(s))
        .toList();

    DateTime? parsedEstimatedAt;
    if (json['estimatedAt'] != null) {
      try {
        parsedEstimatedAt = DateTime.parse(json['estimatedAt'] as String);
      } catch (_) {}
    }

    return DoctorSlotsDataModel(
      doctorId: json['doctorId'] as String? ?? '',
      date: json['date'] as String? ?? '',
      amountPkr: (json['amountPkr'] as num?)?.toInt() ?? 0,
      onlinePaymentRequired: json['onlinePaymentRequired'] as bool? ?? false,
      canBook: json['canBook'] as bool? ?? true,
      availableTokens: (json['availableTokens'] as num?)?.toInt() ??
          (json['tokensLeft'] as num?)?.toInt() ??
          0,
      consultationMinutes: (json['consultationMinutes'] as num?)?.toInt() ??
          (json['avgServiceDuration'] as num?)?.toInt() ??
          15,
      estimatedWaitMinutes: (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
      estimatedAt: parsedEstimatedAt,
      slots: parsedSlots,
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'date': date,
    'amountPkr': amountPkr,
    'onlinePaymentRequired': onlinePaymentRequired,
    'canBook': canBook,
    'availableTokens': availableTokens,
    'consultationMinutes': consultationMinutes,
    'estimatedWaitMinutes': estimatedWaitMinutes,
    'estimatedAt': estimatedAt?.toIso8601String(),
    'slots': slots.map((s) => (s as DoctorSlotModel).toJson()).toList(),
  };
}
