class AppUser {
  final int id;
  final String nama, email, role, gender, lokasiSekitar;
  final String? fotoUrl;

  AppUser({
    required this.id,
    required this.nama,
    required this.email,
    required this.role,
    required this.gender,
    required this.lokasiSekitar,
    this.fotoUrl,
  });

  AppUser copyWith({
    int? id,
    String? nama,
    String? email,
    String? role,
    String? gender,
    String? lokasiSekitar,
    String? fotoUrl,
    bool clearFotoUrl = false,
  }) {
    return AppUser(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      role: role ?? this.role,
      gender: gender ?? this.gender,
      lokasiSekitar: lokasiSekitar ?? this.lokasiSekitar,
      fotoUrl: clearFotoUrl ? null : (fotoUrl ?? this.fotoUrl),
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> j) {
    final rawFoto = j['foto_url'] ?? j['fotoUrl'] ?? j['foto_profil'] ?? j['avatar'];
    final cleanFoto = rawFoto is String && rawFoto.trim().isNotEmpty ? rawFoto.trim() : null;

    return AppUser(
      id: j['id'],
      nama: j['nama'],
      email: j['email'],
      role: j['role'],
      gender: j['gender'] ?? '',
      lokasiSekitar: j['lokasi_sekitar'] ?? '',
      fotoUrl: cleanFoto,
    );
  }
}