import '../../domain/entities/payment_status.dart';

class PaymentStatusModel extends PaymentStatus {
  const PaymentStatusModel({
    required super.status,
    super.tokenNumber,
    super.tokenId,
    super.appointmentId,
    super.date,
    super.slotTime,
    super.amountPkr,
    super.resolution,
    super.resolvedAt,
    super.estimatedAt,
    super.reservedMinutes,
  });

  factory PaymentStatusModel.fromJson(Map<String, dynamic> rawJson) {
    final json = (rawJson['data'] is Map<String, dynamic>)
        ? rawJson['data'] as Map<String, dynamic>
        : rawJson;

    DateTime? parsedEstimatedAt;
    if (json['estimatedAt'] != null || json['estimated_at'] != null) {
      try {
        final val = (json['estimatedAt'] ?? json['estimated_at']) as String;
        parsedEstimatedAt = DateTime.parse(val);
      } catch (_) {}
    }

    return PaymentStatusModel(
      status: json['status'] as String? ??
          json['paymentStatus'] as String? ??
          json['payment_status'] as String? ??
          'created',
      tokenNumber: (json['tokenNumber'] as num?)?.toInt() ??
          (json['token_number'] as num?)?.toInt() ??
          (json['token'] is Map
              ? ((json['token'] as Map)['token_number'] ??
                      (json['token'] as Map)['tokenNumber'])
                  as num?
              : null)
              ?.toInt(),
      tokenId: json['tokenId'] as String? ??
          json['token_id'] as String? ??
          (json['token'] is Map
              ? (json['token'] as Map)['id'] as String?
              : null),
      appointmentId: json['appointmentId'] as String? ??
          json['appointment_id'] as String?,
      date: json['date'] as String?,
      slotTime: json['slotTime'] as String? ?? json['slot_time'] as String?,
      amountPkr: (json['amountPkr'] as num?)?.toInt() ??
          (json['amount_pkr'] as num?)?.toInt() ??
          (json['amount'] as num?)?.toInt(),
      resolution: json['resolution'] as String?,
      resolvedAt: json['resolvedAt'] as String? ?? json['resolved_at'] as String?,
      estimatedAt: parsedEstimatedAt,
      reservedMinutes: (json['reservedMinutes'] as num?)?.toInt() ??
          (json['reserved_minutes'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'tokenNumber': tokenNumber,
    'tokenId': tokenId,
    'appointmentId': appointmentId,
    'date': date,
    'slotTime': slotTime,
    'amountPkr': amountPkr,
    'resolution': resolution,
    'resolvedAt': resolvedAt,
    'estimatedAt': estimatedAt?.toIso8601String(),
    'reservedMinutes': reservedMinutes,
  };
}
