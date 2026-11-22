import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../models/user.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? user;
  bool memeriksa = true; // true selama cek sesi awal (splash)

  AuthProvider() {
    ApiClient.onUnauthorized = () {
      user = null;
      notifyListeners();
    };
  }

  /// Dipanggil sekali pas app dibuka: kalau token masih valid, langsung masuk.
  Future<void> cekSesi() async {
    final token = await ApiClient.storage.read(key: 'token');
    if (token != null) {
      try {
        final res = await ApiClient.dio.get('/auth/me');
        user = AppUser.fromJson(res.data['data']);
      } catch (_) {
        // token invalid dibersihin interceptor (401). Error jaringan: user login ulang.
      }
    }
    memeriksa = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final res = await ApiClient.dio
        .post('/auth/login', data: {'email': email, 'password': password});
    await ApiClient.storage.write(key: 'token', value: res.data['data']['token']);
    user = AppUser.fromJson(res.data['data']['user']);
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> data) async {
    await ApiClient.dio.post('/auth/register', data: data);
  }

  Future<void> logout() async {
    await ApiClient.storage.delete(key: 'token');
    user = null;
    notifyListeners();
  }
}
