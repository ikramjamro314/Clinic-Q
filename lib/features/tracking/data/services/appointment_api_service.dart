import 'package:dio/dio.dart';
import '../../../../core/network/api_response.dart';
import '../models/token_model.dart';

class AppointmentApiService {
  final Dio _dio;

  AppointmentApiService(this._dio);

  Future<TokenModel> createToken({
    required String doctorId,
    required String clinicId,
    required String userId,
    String? appointmentDate,
    bool? isFuture,
    String? notes,
  }) async {
    final now = DateTime.now();
    final todayStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    String formattedDate = todayStr;
    if (appointmentDate != null && appointmentDate.trim().isNotEmpty) {
      try {
        final parsed = DateTime.parse(appointmentDate.trim());
        formattedDate =
            '${parsed.year.toString().padLeft(4, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
      } catch (_) {
        formattedDate = appointmentDate.trim();
      }
    }

    final body = <String, dynamic>{
      'doctorId': doctorId.trim(),
      'clinicId': clinicId.trim(),
      'userId': userId.trim(),
      'patientId': userId.trim(),
      'appointmentDate': formattedDate,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    };

    final response = await _dio.post('/api/patient/tokens', data: body);

    final rawData = ApiResponse.process(response.data);
    return TokenModel.fromJson(rawData as Map<String, dynamic>);
  }

  Future<List<TokenModel>> getTokens({
    String? doctorId,
    String? clinicId,
    String? userId,
  }) async {
    final queryParameters = <String, dynamic>{};
    if (doctorId != null) queryParameters['doctorId'] = doctorId;
    if (clinicId != null) queryParameters['clinicId'] = clinicId;
    if (userId != null) queryParameters['userId'] = userId;

    final response = await _dio.get(
      '/api/patient/tokens',
      queryParameters: queryParameters,
    );

    // Print the raw response body as requested
    print('[Appointment] RAW getTokens response: ${response.data}');

    final rawData = ApiResponse.process(response.data);
    if (rawData is List) {
      return rawData
          .map((json) => TokenModel.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>?> getLiveQueue(String doctorId) async {
    try {
      final response = await _dio.get('/api/patient/queue/live/$doctorId');
      print('[Appointment] RAW getLiveQueue response: ${response.data}');
      final rawData = ApiResponse.process(response.data);
      if (rawData is Map<String, dynamic>) {
        return rawData;
      }
    } catch (e) {
      print(
        '[Appointment] Error fetching live queue for doctorId=$doctorId: $e',
      );
      rethrow;
    }
    return null;
  }

  Future<void> cancelToken(String id) async {
    try {
      final response = await _dio.patch('/api/patient/tokens/$id/cancel');
      ApiResponse.process(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 405) {
        try {
          final response = await _dio.post('/api/patient/tokens/$id/cancel');
          ApiResponse.process(response.data);
          return;
        } catch (_) {}
      }
      rethrow;
    }
  }
}
