import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DioUtil {
  static Dio? _dio;
  static String _baseUrl = '';

  static String get baseUrl => _baseUrl;

  static Future<String> detectBaseUrl() async {
    if (_baseUrl.isNotEmpty) return _baseUrl;

    final urls = [
      'http://10.0.2.2:8081',       // Android Studio AVD 模拟器
      'http://192.168.137.1:8081',   // 真机USB / 第三方模拟器
      'http://10.18.45.30:8081',     // 真机WiFi同网段
    ];

    for (final url in urls) {
      try {
        final result = await InternetAddress.lookup(
          url.replaceAll('http://', '').replaceAll(':8081', ''),
          type: InternetAddressType.IPv4,
        ).timeout(const Duration(seconds: 2));
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          _baseUrl = url;
          print('[DioUtil] ✅ 检测到后端地址: $url');
          return url;
        }
      } catch (_) {}
    }

    _baseUrl = urls[1];
    print('[DioUtil] ⚠️ 使用默认地址: $_baseUrl');
    return _baseUrl;
  }

  static Dio get dio {
    if (_dio == null) {
      _dio = Dio(BaseOptions(
        baseUrl: _baseUrl.isEmpty ? 'http://192.168.137.1:8081' : _baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ));

      _dio!.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');
          final publicPaths = ['/user/login', '/user/register', '/user/send-code', '/user/reset-by-code', '/sms/send'];
          final isPublic = publicPaths.any((p) => options.path.contains(p));
          if (isPublic) {
            options.headers.remove('Authorization');
          } else if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            _handle401();
          }
          return handler.next(error);
        },
      ));
    }
    return _dio!;
  }

  static void updateBaseUrl(String newUrl) {
    _baseUrl = newUrl;
    _dio = null;
    print('[DioUtil] 🔄 已更新后端地址: $newUrl');
  }

  static void reset() {
    _dio = null;
    _baseUrl = '';
  }

  static void _handle401() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('username');
  }

  static Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) {
    return dio.get(path, queryParameters: queryParameters);
  }

  static Future<Response> post(String path, {dynamic data, Map<String, dynamic>? queryParameters}) {
    return dio.post(path, data: data, queryParameters: queryParameters);
  }

  static Future<Response> put(String path, {dynamic data, Map<String, dynamic>? queryParameters}) {
    return dio.put(path, data: data, queryParameters: queryParameters);
  }

  static Future<Response> delete(String path) {
    return dio.delete(path);
  }
}
