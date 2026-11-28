import 'package:flutter/foundation.dart';

@immutable
class PaymentHold {
  final String holdId;
  final String? tracker;
  final String? checkoutUrl;
  final DateTime expiresAt;
  final int amountPkr;
  final String date;
  final String? slotTime;
  final int? reservedMinutes;
  final DateTime? estimatedAt;
  final String? checkoutStatus;
  final int? retryAfterSeconds;
  final bool? canResume;

  const PaymentHold({
    required this.holdId,
    this.tracker,
    this.checkoutUrl,
    required this.expiresAt,
    required this.amountPkr,
    required this.date,
    this.slotTime,
    this.reservedMinutes,
    this.estimatedAt,
    this.checkoutStatus,
    this.retryAfterSeconds,
    this.canResume,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  bool get isPreparingCheckout =>
      (checkoutUrl == null || checkoutUrl!.isEmpty) &&
      (checkoutStatus == 'preparing' || (retryAfterSeconds != null && retryAfterSeconds! > 0));

  String? get formattedEstimatedTime {
    if (estimatedAt == null) return null;
    final local = estimatedAt!.toLocal();
    final hour = local.hour;
    final minute = local.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${h12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }

  PaymentHold copyWith({
    String? holdId,
    String? tracker,
    String? checkoutUrl,
    DateTime? expiresAt,
    int? amountPkr,
    String? date,
    String? slotTime,
    int? reservedMinutes,
    DateTime? estimatedAt,
    String? checkoutStatus,
    int? retryAfterSeconds,
    bool? canResume,
  }) {
    return PaymentHold(
      holdId: holdId ?? this.holdId,
      tracker: tracker ?? this.tracker,
      checkoutUrl: checkoutUrl ?? this.checkoutUrl,
      expiresAt: expiresAt ?? this.expiresAt,
      amountPkr: amountPkr ?? this.amountPkr,
      date: date ?? this.date,
      slotTime: slotTime ?? this.slotTime,
      reservedMinutes: reservedMinutes ?? this.reservedMinutes,
      estimatedAt: estimatedAt ?? this.estimatedAt,
      checkoutStatus: checkoutStatus ?? this.checkoutStatus,
      retryAfterSeconds: retryAfterSeconds ?? this.retryAfterSeconds,
      canResume: canResume ?? this.canResume,
    );
  }
}
