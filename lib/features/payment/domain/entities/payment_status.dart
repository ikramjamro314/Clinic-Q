import 'package:flutter/foundation.dart';

@immutable
class PaymentStatus {
  final String status;
  final int? tokenNumber;
  final String? tokenId;
  final String? appointmentId;
  final String? date;
  final String? slotTime;
  final int? amountPkr;
  final String? resolution;
  final String? resolvedAt;
  final DateTime? estimatedAt;
  final int? reservedMinutes;

  const PaymentStatus({
    required this.status,
    this.tokenNumber,
    this.tokenId,
    this.appointmentId,
    this.date,
    this.slotTime,
    this.amountPkr,
    this.resolution,
    this.resolvedAt,
    this.estimatedAt,
    this.reservedMinutes,
  });

  bool get isCreated => status.toLowerCase().trim() == 'created';

  bool get isPaid =>
      status.toLowerCase().trim() == 'paid' ||
      status.toLowerCase().trim() == 'completed' ||
      status.toLowerCase().trim() == 'succeeded' ||
      status.toLowerCase().trim() == 'success' ||
      status.toLowerCase().trim() == 'captured' ||
      status.toLowerCase().trim() == 'booked' ||
      status.toLowerCase().trim() == 'confirmed' ||
      (tokenNumber != null && tokenNumber! > 0) ||
      (tokenId != null && tokenId!.isNotEmpty);

  bool get isFailed =>
      status.toLowerCase().trim() == 'failed' ||
      status.toLowerCase().trim() == 'declined' ||
      status.toLowerCase().trim() == 'cancelled' ||
      status.toLowerCase().trim() == 'canceled';

  bool get isExpired => status.toLowerCase().trim() == 'expired';

  bool get needsAttention => status.toLowerCase().trim() == 'needs_attention';

  bool get isPending => !isPaid && !isFailed && !isExpired && !needsAttention;

  bool get isRebooked => resolution?.toLowerCase().trim() == 'rebooked';
  bool get isManualRefundNotified =>
      resolution?.toLowerCase().trim() == 'manual_refund_notified';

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
