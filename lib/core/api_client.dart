import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'constants.dart';

class ApiClient {
  static const storage = FlutterSecureStorage();

  static void Function()? onUnauthorized;

  static final Dio dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
  ))
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.read(key: 'token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';

        if (kDebugMode) {
          debugPrint(' [API REQ] ${options.method} ${options.uri}');
          debugPrint('   BaseUrl: ${options.baseUrl}');
          if (options.data != null) {
            debugPrint('   Body: ${options.data}');
          }
        }

        handler.next(options);
      },
      onError: (e, handler) async {
        if (kDebugMode) {
          debugPrint(
              ' [API ERR] ${e.requestOptions.method} ${e.requestOptions.uri}');
          debugPrint('   Type: ${e.type}');
          debugPrint('   Status Code: ${e.response?.statusCode}');
          debugPrint('   Message: ${e.message}');
          debugPrint('   Underlying Error: ${e.error}');
          debugPrint('   Response Data: ${e.response?.data}');
        }

        final salahLogin = e.requestOptions.path == '/auth/login';
        if (e.response?.statusCode == 401 && !salahLogin) {
          await storage.delete(key: 'token');
          onUnauthorized?.call();
        }
        handler.next(e);
      },
    ));
}

String pesanError(Object e) {
  if (e is DioException) {
    if (kDebugMode) {
      debugPrint(
          ' [PESAN ERROR] type=${e.type} status=${e.response?.statusCode} uri=${e.requestOptions.uri} err=${e.error}');
    }

    final d = e.response?.data;
    if (d is Map) {
      final errs = d['errors'];
      if (errs is List && errs.isNotEmpty) return errs.join('\n');
      if (d['message'] != null) return d['message'].toString();
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Tidak bisa terhubung ke server. Cek koneksi dan alamat API.';
    }
  } else if (kDebugMode) {
    debugPrint(' [NON-DIO ERROR] $e');
  }
  return 'Terjadi kesalahan, coba lagi.';
}