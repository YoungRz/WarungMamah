import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api_client.dart';
import '../core/profile_photo_storage.dart';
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

  Map<String, dynamic>? _extractUserMap(dynamic payload) {
    if (payload is! Map) return null;
    final data = payload['data'];
    if (data is Map<String, dynamic>) {
      if (data['user'] is Map<String, dynamic>) {
        return data['user'] as Map<String, dynamic>;
      }
      return data;
    }
    return null;
  }

  Future<AppUser> _hydratePhoto(
    AppUser parsedUser, {
    String? fallbackFoto,
  }) async {
    final savedPhoto = await ProfilePhotoStorage.load(parsedUser.email);
    final resolved = parsedUser.fotoUrl ?? fallbackFoto ?? savedPhoto;

    if (resolved != null && resolved.trim().isNotEmpty) {
      final clean = resolved.trim();
      await ProfilePhotoStorage.save(parsedUser.email, clean);
      return parsedUser.copyWith(fotoUrl: clean);
    }
    return parsedUser;
  }

  /// Dipanggil sekali pas app dibuka: kalau token masih valid, langsung masuk.
  Future<void> cekSesi() async {
    final token = await ApiClient.storage.read(key: 'token');
    if (token != null) {
      try {
        final res = await ApiClient.dio.get('/auth/me');
        final map = _extractUserMap(res.data);
        if (map != null) {
          user = await _hydratePhoto(AppUser.fromJson(map));
        }
      } catch (_) {
        // token invalid dibersihin interceptor (401). Error jaringan: user login ulang.
      }
    }
    memeriksa = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final res = await ApiClient.dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    await ApiClient.storage.write(
      key: 'token',
      value: res.data['data']['token'],
    );
    final map = _extractUserMap(res.data) ?? <String, dynamic>{'email': email};
    user = await _hydratePhoto(AppUser.fromJson(map));
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> data) async {
    await ApiClient.dio.post('/auth/register', data: data);
  }

  Future<void> gantiNama(String namaBaru) async {
    final res = await ApiClient.dio.put(
      '/auth/profile',
      data: {'nama': namaBaru.trim()},
    );
    final map = _extractUserMap(res.data);
    if (map != null) {
      user = await _hydratePhoto(
        AppUser.fromJson(map),
        fallbackFoto: user?.fotoUrl,
      );
    } else if (user != null) {
      user = user!.copyWith(nama: namaBaru.trim());
    }
    notifyListeners();
  }

  /// Bisa dipakai semua role: pemilik, karyawan, maupun pembeli.
  Future<void> gantiFotoProfil(XFile file) async {
    final bytes = await file.readAsBytes();

    FormData buatForm() => FormData.fromMap({
          'foto': MultipartFile.fromBytes(bytes, filename: file.name),
        });

    const endpoints = <String>[
      '/auth/profile',
      '/users/profile',
      '/auth/avatar',
      '/profile',
    ];

    DioException? last404;

    for (final path in endpoints) {
      try {
        final res = await ApiClient.dio.put(path, data: buatForm());
        debugPrint('DEBUG RES [$path]: ${res.data}');
        final map = _extractUserMap(res.data);
        debugPrint('DEBUG USER MAP: $map');
        if (map != null) {
          user = await _hydratePhoto(
            AppUser.fromJson(map),
            fallbackFoto: user?.fotoUrl,
          );
          debugPrint('DEBUG fotoUrl sekarang: ${user?.fotoUrl}');
          notifyListeners();
        } else {
          await cekSesi();
        }
        return;
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          last404 = e;
          continue;
        }
        rethrow;
      }
    }

    if (last404 != null) {
      throw last404;
    }
  }

  Future<void> gantiPassword({
    required String passwordLama,
    required String passwordBaru,
  }) async {
    await ApiClient.dio.put(
      '/auth/password',
      data: {
        'password_lama': passwordLama,
        'password_baru': passwordBaru,
      },
    );
  }

  Future<void> logout() async {
    await ApiClient.storage.delete(key: 'token');
    user = null;
    notifyListeners();
  }
}