import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/exceptions/payment_exceptions.dart';
import '../../domain/utils/payment_security_utils.dart';
import '../models/doctor_slots_data_model.dart';
import '../models/payment_hold_model.dart';
import '../models/payment_status_model.dart';

class PaymentApiService {
  final Dio _dio;

  PaymentApiService(this._dio);

  /// Calls `GET /api/doctors/:doctorId/slots?date=YYYY-MM-DD`
  /// Reads capacity response: canBook, availableTokens, consultationMinutes, estimatedWaitMinutes, estimatedAt.
  Future<DoctorSlotsDataModel> getDoctorSlots({
    required String doctorId,
    required String date,
  }) async {
    debugPrint('[PaymentApi] GET /api/doctors/$doctorId/slots?date=$date');
    try {
      final response = await _dio.get(
        '/api/doctors/$doctorId/slots',
        queryParameters: {'date': date},
      );
      debugPrint('[PaymentApi] Slots response (${response.statusCode}): ${response.data}');
      final rawData = ApiResponse.process(response.data);
      return DoctorSlotsDataModel.fromJson(rawData as Map<String, dynamic>);
    } on DioException catch (e) {
      debugPrint('[PaymentApi] Slots DioException: status=${e.response?.statusCode}, body=${e.response?.data}, error=${e.message}');
      _handleDioError(e);
      rethrow;
    }
  }

  /// Calls `POST /api/payments/hold`
  /// Sends ONLY doctor and date: `{ "doctorId": doctorId, "date": date }`
  Future<PaymentHoldModel> createHold({
    required String doctorId,
    required String date,
  }) async {
    final payload = {
      'doctorId': doctorId.trim(),
      'date': date.trim(),
    };
    debugPrint('[PaymentApi] POST /api/payments/hold with payload: $payload');
    try {
      final response = await _dio.post(
        '/api/payments/hold',
        data: payload,
      );
      final sanitizedLog = PaymentSecurityUtils.redactPayload(response.data);
      debugPrint('[PaymentApi] Hold response (${response.statusCode}): $sanitizedLog');
      
      final rawData = ApiResponse.process(response.data);
      final json = (rawData is Map<String, dynamic>) ? rawData : <String, dynamic>{};

      // Read retry-after header if present in HTTP 202
      int? retryAfter;
      if (json['retryAfterSeconds'] != null) {
        retryAfter = (json['retryAfterSeconds'] as num?)?.toInt();
      } else {
        final retryHeader = response.headers.value('retry-after');
        if (retryHeader != null) {
          retryAfter = int.tryParse(retryHeader);
        }
      }

      return PaymentHoldModel.fromJson({
        ...json,
        if (retryAfter != null && json['retryAfterSeconds'] == null)
          'retryAfterSeconds': retryAfter,
      });
    } on DioException catch (e) {
      debugPrint('[PaymentApi] Hold DioException: status=${e.response?.statusCode}, body=${PaymentSecurityUtils.redactPayload(e.response?.data)}, error=${e.message}');
      _handleDioError(e, date: date);
      rethrow;
    }
  }

  /// Calls `POST /api/payments/holds/:holdId/checkout`
  ///
  /// Backend response contract:
  /// - HTTP 201 (checkoutStatus == "ready"): data.checkoutUrl is a non-null URL string.
  /// - HTTP 202 (checkoutStatus == "preparing"): Hold created and reserved, checkoutUrl == null,
  ///   response includes retryAfterSeconds / Retry-After header.
  /// - Error (PAYMENT_NOT_ACTIONABLE / canResume == false): Hold expired or not payable.
  Future<PaymentHoldModel> resumeCheckout(String holdId) async {
    debugPrint('[PaymentApi] POST /api/payments/holds/$holdId/checkout');
    try {
      final response = await _dio.post('/api/payments/holds/$holdId/checkout');
      final sanitizedLog = PaymentSecurityUtils.redactPayload(response.data);
      debugPrint('[PaymentApi] Resume checkout response (${response.statusCode}): $sanitizedLog');

      final rawData = ApiResponse.process(response.data);
      final json = (rawData is Map<String, dynamic>) ? rawData : <String, dynamic>{};

      int? retryAfter;
      if (json['retryAfterSeconds'] != null) {
        retryAfter = (json['retryAfterSeconds'] as num?)?.toInt();
      } else {
        final retryHeader = response.headers.value('retry-after');
        if (retryHeader != null) {
          retryAfter = int.tryParse(retryHeader);
        }
      }

      return PaymentHoldModel.fromJson({
        ...json,
        if (retryAfter != null && json['retryAfterSeconds'] == null)
          'retryAfterSeconds': retryAfter,
      });
    } on DioException catch (e) {
      debugPrint('[PaymentApi] Resume DioException: status=${e.response?.statusCode}, body=${PaymentSecurityUtils.redactPayload(e.response?.data)}, error=${e.message}');
      _handleDioError(e);
      rethrow;
    }
  }

  /// Calls `GET /api/payments/:tracker/status`
  Future<PaymentStatusModel> getPaymentStatus(String tracker) async {
    debugPrint('[PaymentApi] GET /api/payments/$tracker/status');
    try {
      final response = await _dio.get('/api/payments/$tracker/status');
      debugPrint('[PaymentApi] Status response (${response.statusCode}): ${PaymentSecurityUtils.redactPayload(response.data)}');
      final rawData = ApiResponse.process(response.data);
      return PaymentStatusModel.fromJson(rawData as Map<String, dynamic>);
    } on DioException catch (e) {
      debugPrint('[PaymentApi] Status DioException: status=${e.response?.statusCode}, body=${PaymentSecurityUtils.redactPayload(e.response?.data)}, error=${e.message}');
      _handleDioError(e);
      rethrow;
    }
  }

  void _handleDioError(DioException e, {String? date}) {
    final responseData = e.response?.data;
    if (responseData is Map<String, dynamic>) {
      final errorCode = responseData['errorCode'] as String? ??
          responseData['code'] as String?;
      final errorMessage = responseData['error'] as String? ??
          responseData['message'] as String? ??
          'Payment request failed.';
      final data = (responseData['data'] is Map<String, dynamic>)
          ? responseData['data'] as Map<String, dynamic>
          : responseData;

      debugPrint('[PaymentApi] _handleDioError: errorCode=$errorCode, message=$errorMessage, data=${PaymentSecurityUtils.redactPayload(data)}');

      // Check if hold is not actionable or canResume is false
      if (errorCode == 'PAYMENT_NOT_ACTIONABLE' ||
          responseData['canResume'] == false ||
          data['canResume'] == false) {
        throw PaymentNotActionableException(errorMessage);
      }

      final hasHoldInfo = data['tracker'] != null ||
          data['holdId'] != null ||
          data['id'] != null ||
          data['checkoutUrl'] != null;

      if (errorCode == 'HOLD_EXISTS' ||
          (hasHoldInfo &&
              (errorMessage.toLowerCase().contains('prepared') ||
                  errorMessage.toLowerCase().contains('resume') ||
                  errorCode == 'CHECKOUT_FAILED'))) {
        final existingHold = PaymentHoldModel.fromJson({
          ...data,
          if (data['date'] == null && date != null) 'date': date,
        });
        debugPrint('[PaymentApi] Parsed existing hold for resumption: tracker=${existingHold.tracker}, checkoutUrl=${PaymentSecurityUtils.sanitizeUrl(existingHold.checkoutUrl)}');
        throw HoldExistsException(
          existingHold: existingHold,
          message: errorMessage,
        );
      }

      switch (errorCode) {
        case 'SHIFT_LIMIT_REACHED':
          throw ShiftLimitReachedException(errorMessage);
        case 'SHIFT_ENDED':
          throw ShiftEndedException(errorMessage);
        case 'QUEUE_FULL':
          throw QueueFullException(errorMessage);
        case 'SLOT_TAKEN':
          throw SlotTakenException(errorMessage);
        case 'SLOT_UNAVAILABLE':
          throw SlotUnavailableException(errorMessage);
        case 'PAYMENT_NOT_REQUIRED':
          throw PaymentNotRequiredException(errorMessage);
        case 'RATE_LIMIT_EXCEEDED':
          throw RateLimitExceededException(errorMessage);
        case 'CHECKOUT_FAILED':
          throw CheckoutFailedException(errorMessage);
        default:
          throw PaymentGenericException(errorMessage, code: errorCode);
      }
    }
  }
}
