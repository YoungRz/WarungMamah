import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'constants.dart';

class ApiClient {
  static const storage = FlutterSecureStorage();

  // dipanggil kalau token ditolak server (401), supaya app balik ke login
  static void Function()? onUnauthorized;

  static final Dio dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ))
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await storage.read(key: 'token');
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (e, handler) async {
        final salahLogin = e.requestOptions.path == '/auth/login';
        if (e.response?.statusCode == 401 && !salahLogin) {
          await storage.delete(key: 'token');
          onUnauthorized?.call();
        }
        handler.next(e);
      },
    ));
}

/// Ambil pesan error yang enak dibaca dari response backend.
String pesanError(Object e) {
  if (e is DioException) {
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
  }
  return 'Terjadi kesalahan, coba lagi.';
}
