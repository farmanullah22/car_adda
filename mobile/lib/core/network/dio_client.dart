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
          final isAuthLoginOrReg = options.path == '/auth/login' ||
              options.path == '/auth/register' ||
              options.path == '/auth/register-staff' ||
              options.path.startsWith('/auth/addas/');
          if (isDemoOfflineMode && !isAuthLoginOrReg) {
            final res = demoPreview.handle(options);
            final m = options.method.toUpperCase();
            if (m == 'POST' || m == 'PUT' || m == 'PATCH' || m == 'DELETE') {
              await storage.saveDemoStateJson(demoPreview.exportStateJson());
            }
            handler.resolve(res);
            return;
          }
          options.baseUrl = await storage.getApiBaseUrl();
          if (options.extra['demoTimeout'] == true) {
            options.connectTimeout = const Duration(milliseconds: 900);
          }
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
          err['message']?.toString() ?? 'درخواست مکمل نہیں ہو سکی',
          code: err['code']?.toString() ?? 'API_ERROR',
          statusCode: error.response?.statusCode,
        );
      }
      if (error.response?.statusCode == 401) {
        return ApiException(
          'سیشن ختم ہو گیا ہے، براہِ کرم دوبارہ لاگ اِن کریں۔',
          code: 'UNAUTHORIZED',
          statusCode: 401,
        );
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.receiveTimeout) {
        return ApiException(
          'مردان اڈہ سرور سے رابطہ نہیں ہو سکا۔ سیٹنگز میں Backend API لنک چیک کریں۔',
          code: 'NETWORK_UNREACHABLE',
        );
      }
      return ApiException(
        error.message ?? 'نیٹ ورک خرابی پیش آگئی',
        statusCode: error.response?.statusCode,
      );
    }
    return ApiException(error.toString());
  }
}
