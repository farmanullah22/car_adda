import 'package:dio/dio.dart';
import 'demo_preview_data.dart';
import 'storage_service.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  final int? statusCode;

  ApiException(this.message, {this.code = 'API_ERROR', this.statusCode});

  @override
  String toString() => message;
}

class DioClient {
  final StorageService storage;
  final DemoPreviewService demoPreview = DemoPreviewService();
  late final Dio dio;
  bool isDemoOfflineMode = false;

  DioClient(this.storage) {
    dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 12),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (isDemoOfflineMode && options.path != '/auth/login' && options.path != '/auth/register') {
            handler.resolve(demoPreview.handle(options));
            return;
          }
          options.baseUrl = await storage.getApiBaseUrl();
          final token = await storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );
  }

  ApiException parseError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final err = data['error'] as Map;
        return ApiException(
          err['message']?.toString() ?? 'Request failed',
          code: err['code']?.toString() ?? 'API_ERROR',
          statusCode: error.response?.statusCode,
        );
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.receiveTimeout) {
        return ApiException(
          'Unable to reach Car Adda server. Use Demo Account (demo@caradda.pk / Demo@12345) for offline design preview or check Settings > API Server URL.',
          code: 'NETWORK_UNREACHABLE',
        );
      }
      return ApiException(
        error.message ?? 'Unexpected network error',
        statusCode: error.response?.statusCode,
      );
    }
    return ApiException(error.toString());
  }
}
