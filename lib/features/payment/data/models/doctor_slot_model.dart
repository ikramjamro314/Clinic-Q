import '../../domain/entities/doctor_slot.dart';

class DoctorSlotModel extends DoctorSlot {
  const DoctorSlotModel({
    required super.slotTime,
    required super.startsAt,
    required super.status,
  });

  factory DoctorSlotModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedStartsAt;
    try {
      parsedStartsAt = DateTime.parse(json['startsAt'] as String);
    } catch (_) {
      parsedStartsAt = DateTime.now();
    }

    return DoctorSlotModel(
      slotTime: json['slotTime'] as String? ?? '00:00:00',
      startsAt: parsedStartsAt,
      status: json['status'] as String? ?? 'booked',
    );
  }

  Map<String, dynamic> toJson() => {
    'slotTime': slotTime,
    'startsAt': startsAt.toIso8601String(),
    'status': status,
  };
}
