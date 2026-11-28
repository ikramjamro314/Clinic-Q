import '../../domain/entities/payment_hold.dart';

class PaymentHoldModel extends PaymentHold {
  const PaymentHoldModel({
    required super.holdId,
    super.tracker,
    super.checkoutUrl,
    required super.expiresAt,
    required super.amountPkr,
    required super.date,
    super.slotTime,
    super.reservedMinutes,
    super.estimatedAt,
    super.checkoutStatus,
    super.retryAfterSeconds,
    super.canResume,
  });

  factory PaymentHoldModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedExpiresAt;
    try {
      parsedExpiresAt = DateTime.parse(json['expiresAt'] as String);
    } catch (_) {
      parsedExpiresAt = DateTime.now().add(const Duration(minutes: 5));
    }

    DateTime? parsedEstimatedAt;
    if (json['estimatedAt'] != null) {
      try {
        parsedEstimatedAt = DateTime.parse(json['estimatedAt'] as String);
      } catch (_) {}
    }

    return PaymentHoldModel(
      holdId: json['holdId'] as String? ?? json['id'] as String? ?? '',
      tracker: json['tracker'] as String?,
      checkoutUrl: json['checkoutUrl'] as String?,
      expiresAt: parsedExpiresAt,
      amountPkr: (json['amountPkr'] as num?)?.toInt() ?? 0,
      date: json['date'] as String? ?? '',
      slotTime: json['slotTime'] as String?,
      reservedMinutes: (json['reservedMinutes'] as num?)?.toInt() ?? 5,
      estimatedAt: parsedEstimatedAt,
      checkoutStatus: json['checkoutStatus'] as String?,
      retryAfterSeconds: (json['retryAfterSeconds'] as num?)?.toInt(),
      canResume: json['canResume'] as bool?,
    );
  }

  Map<String, dynamic> toJson() => {
    'holdId': holdId,
    'tracker': tracker,
    'checkoutUrl': checkoutUrl,
    'expiresAt': expiresAt.toIso8601String(),
    'amountPkr': amountPkr,
    'date': date,
    'slotTime': slotTime,
    'reservedMinutes': reservedMinutes,
    'estimatedAt': estimatedAt?.toIso8601String(),
    'checkoutStatus': checkoutStatus,
    'retryAfterSeconds': retryAfterSeconds,
    'canResume': canResume,
  };
}
