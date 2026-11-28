import '../error/app_exception.dart';

class ApiResponse {
  /// Validates the API response structure and extracts the `data` portion.
  /// If the API response contains `success: false` or is malformed, it throws a [AppException].
  static dynamic process(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      final success = responseData['success'] as bool? ?? false;
      if (success) {
        return responseData['data'];
      } else {
        final errorCode = responseData['errorCode'] as String? ??
            responseData['code'] as String?;
        final errorMessage =
            responseData['error'] as String? ??
            responseData['message'] as String? ??
            'API operation failed.';

        if (errorCode == 'QUEUE_CLOSED' ||
            errorMessage == 'QUEUE_CLOSED' ||
            errorMessage.contains('QUEUE_CLOSED')) {
          throw const QueueClosedException();
        }

        if (errorCode == 'PATIENT_DOCTOR_LIMIT_REACHED') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : 'You already have an active or upcoming appointment with this doctor.',
          );
        }

        if (errorCode == 'PATIENT_TOTAL_LIMIT_REACHED') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : 'You have reached the maximum allowed upcoming appointments (3). Please complete or cancel an existing appointment first.',
          );
        }

        if (errorCode == 'RATE_LIMIT_EXCEEDED') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : 'Too many booking attempts. Please slow down and try again in a minute.',
          );
        }

        if (errorCode == 'DATE_OUT_OF_RANGE') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : "Cannot book appointments in the past or beyond the clinic's allowed window.",
          );
        }

        if (errorCode == 'SHIFT_LIMIT_REACHED' || errorCode == 'SHIFT_ENDED') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : "The doctor's shift for this date has ended or reached capacity.",
          );
        }

        if (errorCode == 'PAYMENT_REQUIRED') {
          throw ServerException(
            errorMessage.isNotEmpty && errorMessage != 'API operation failed.'
                ? errorMessage
                : 'PAYMENT_REQUIRED',
          );
        }

        throw NetworkException(errorMessage);
      }
    }
    throw const NetworkException('Invalid response format received from server.');
  }

  /// Processes the response and extracts the top-level count if present (used in paginated/listed endpoints).
  static int? extractCount(dynamic responseData) {
    if (responseData is Map<String, dynamic>) {
      return responseData['count'] as int?;
    }
    return null;
  }
}
