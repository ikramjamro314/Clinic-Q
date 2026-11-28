import 'package:flutter/foundation.dart';

@immutable
class DoctorSlot {
  final String slotTime;
  final DateTime startsAt;
  final String status;

  const DoctorSlot({
    required this.slotTime,
    required this.startsAt,
    required this.status,
  });

  bool get isAvailable => status.toLowerCase().trim() == 'available';
  bool get isBooked => status.toLowerCase().trim() == 'booked';
  bool get isHeld => status.toLowerCase().trim() == 'held';
  bool get isPast => status.toLowerCase().trim() == 'past';

  /// Returns 12-hour formatted time (e.g. "09:00 AM")
  String get formattedTime {
    final parts = slotTime.split(':');
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]) ?? 0;
      final minute = int.tryParse(parts[1]) ?? 0;
      final period = hour >= 12 ? 'PM' : 'AM';
      final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
      return '${h12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
    }
    return slotTime;
  }
}
