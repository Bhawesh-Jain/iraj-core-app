import 'package:dio/dio.dart';

/// An answer from the API that isn't a success, in the API's own shape:
/// { error: { code, message } }. The message is shown as it comes.
class ApiError implements Exception {
  ApiError(this.code, this.message, this.status);

  final String code;
  final String message;
  final int? status;

  bool get signedOut => status == 401;
  bool get needsUpdate => status == 426;
  bool get noSignal => code == 'offline';

  factory ApiError.from(Object error) {
    if (error is ApiError) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final e = data['error'] as Map;
        return ApiError(
          '${e['code'] ?? 'error'}',
          '${e['message'] ?? 'Something went wrong.'}',
          error.response?.statusCode,
        );
      }
      if (error.response == null) {
        return ApiError(
          'offline',
          "Can't reach Iraj Core. Check your signal and try again.",
          null,
        );
      }
      return ApiError(
        'error',
        'Something went wrong (${error.response?.statusCode}). Try again.',
        error.response?.statusCode,
      );
    }
    return ApiError('error', 'Something went wrong. Try again.', null);
  }

  @override
  String toString() => message;
}
