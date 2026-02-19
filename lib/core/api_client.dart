import 'package:dio/dio.dart';
import 'dart:io' show Platform;
import 'auth_token_storage.dart';

class ApiClient {
  ApiClient._internal() {
    // Production-ready: Use environment variable or build config
    // For development: use localhost or local IP
    // For production: set API_BASE_URL via --dart-define
    String baseUrl;
    
    // Check for build-time environment variable first (production)
    const String? envBaseUrl = const String.fromEnvironment('API_BASE_URL');
    if (envBaseUrl.isNotEmpty) {
      baseUrl = envBaseUrl;
    } else {
      // Fallback to development defaults
      try {
        if (Platform.isAndroid || Platform.isIOS) {
          // For mobile development: use local network IP
          // Change this to your computer's IP or use --dart-define for production
          baseUrl = 'http://172.20.10.2:4000';
        } else {
          baseUrl = 'http://localhost:4000';
        }
      } catch (e) {
        // Web/Desktop fallback
        baseUrl = 'http://localhost:4000';
      }
    }

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await AuthTokenStorage.instance.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          // 4xx xatolar endi to'liq frontendga uzatiladi (masalan login noto'g'ri parol)
          // Faqat GET + 404 holatida silent fallback qilamiz (optional data uchun)
          final status = error.response?.statusCode;
          if (status == 404 && error.requestOptions.method.toUpperCase() == 'GET') {
            handler.resolve(
              Response(
                requestOptions: error.requestOptions,
                statusCode: status,
                data: null,
              ),
            );
            return;
          }

          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._internal();

  late final Dio _dio;

  Dio get dio => _dio;
}


