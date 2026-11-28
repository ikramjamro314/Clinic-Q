import 'package:flutter/foundation.dart';

@immutable
class TokenPaymentInfo {
  final String? status;
  final String? provider;
  final int? amountPkr;

  const TokenPaymentInfo({this.status, this.provider, this.amountPkr});

  bool get isPaid => status?.toLowerCase().trim() == 'paid';

  factory TokenPaymentInfo.fromJson(Map<String, dynamic> json) {
    return TokenPaymentInfo(
      status: json['status'] as String?,
      provider: json['provider'] as String?,
      amountPkr:
          json['amountPkr'] as int? ??
          json['amount_pkr'] as int? ??
          json['amount'] as int? ??
          (json['amount'] != null
              ? int.tryParse(json['amount'].toString())
              : null),
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status,
    'provider': provider,
    'amountPkr': amountPkr,
  };
}

@immutable
class Token {
  final String id;
  final String doctorId;
  final String clinicId;
  final String userId;
  final String? notes;
  final String status;
  final int? tokenNumber;
  final String? createdAt;
  final String? patientName;

  // New Booking & Live Queue response fields
  final String? doctorName;
  final String? clinicName;
  final String? specialization;
  final String? queueStatus;
  final int? tokensAhead;
  final String? estimatedTime;
  final int? estimatedWaitMinutes;
  final String? appointmentDate;
  final TokenPaymentInfo? payment;

  // Cache-aside status fields
  final bool isFromCache;
  final String? cacheError;

  const Token({
    required this.id,
    required this.doctorId,
    required this.clinicId,
    required this.userId,
    this.notes,
    required this.status,
    this.tokenNumber,
    this.createdAt,
    this.patientName,
    this.doctorName,
    this.clinicName,
    this.specialization,
    this.queueStatus,
    this.tokensAhead,
    this.estimatedTime,
    this.estimatedWaitMinutes,
    this.appointmentDate,
    this.payment,
    this.isFromCache = false,
    this.cacheError,
  });

  static const Set<String> _cancelledStatuses = {'cancelled', 'canceled'};
  static const Set<String> _closedStatuses = {
    'completed',
    'done',
    'rejected',
    'missed',
    'expired',
    'skipped',
    'no_show',
  };

  String get normalizedStatus => status.toLowerCase().trim();

  bool get isCancelledStatus => _cancelledStatuses.contains(normalizedStatus);

  bool get isCompletedStatus =>
      normalizedStatus == 'completed' || normalizedStatus == 'done';

  bool get isClosedStatus =>
      isCancelledStatus ||
      isCompletedStatus ||
      _closedStatuses.contains(normalizedStatus);

  bool get isActiveStatus => !isClosedStatus;

  /// Patients can only cancel tokens in 'waiting' or 'pending'/'booked' status.
  /// Cannot cancel once in progress or serving.
  bool get isCancellable {
    if (isClosedStatus) return false;
    final s = normalizedStatus;
    if (s == 'in_progress' ||
        s == 'in-progress' ||
        s == 'serving' ||
        s == 'active') {
      return false;
    }
    return s == 'waiting' || s == 'pending' || s == 'booked' || s.isEmpty;
  }

  Token copyWith({
    String? id,
    String? doctorId,
    String? clinicId,
    String? userId,
    String? notes,
    String? status,
    int? tokenNumber,
    String? createdAt,
    String? patientName,
    String? doctorName,
    String? clinicName,
    String? specialization,
    String? queueStatus,
    int? tokensAhead,
    String? estimatedTime,
    int? estimatedWaitMinutes,
    String? appointmentDate,
    TokenPaymentInfo? payment,
    bool? isFromCache,
    String? cacheError,
  }) {
    return Token(
      id: id ?? this.id,
      doctorId: doctorId ?? this.doctorId,
      clinicId: clinicId ?? this.clinicId,
      userId: userId ?? this.userId,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      tokenNumber: tokenNumber ?? this.tokenNumber,
      createdAt: createdAt ?? this.createdAt,
      patientName: patientName ?? this.patientName,
      doctorName: doctorName ?? this.doctorName,
      clinicName: clinicName ?? this.clinicName,
      specialization: specialization ?? this.specialization,
      queueStatus: queueStatus ?? this.queueStatus,
      tokensAhead: tokensAhead ?? this.tokensAhead,
      estimatedTime: estimatedTime ?? this.estimatedTime,
      estimatedWaitMinutes: estimatedWaitMinutes ?? this.estimatedWaitMinutes,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      payment: payment ?? this.payment,
      isFromCache: isFromCache ?? this.isFromCache,
      cacheError: cacheError ?? this.cacheError,
    );
  }
}
