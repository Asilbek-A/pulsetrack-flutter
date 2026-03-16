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
          // Production server URL (direct to backend port)
          baseUrl = 'http://155.212.219.232:4000/api';
        } else {
          // Web: use same server
          baseUrl = 'http://155.212.219.232:4000/api';
        }
      } catch (e) {
        // Web/Desktop fallback
        baseUrl = 'http://155.212.219.232:4000/api';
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
          // Only silently fallback for GET + 404 (optional data)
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


