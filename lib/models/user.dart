class AppUser {
  final int id;
  final String nama, email, role, gender, lokasiSekitar;

  AppUser({
    required this.id,
    required this.nama,
    required this.email,
    required this.role,
    required this.gender,
    required this.lokasiSekitar,
  });

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        nama: j['nama'],
        email: j['email'],
        role: j['role'],
        gender: j['gender'] ?? '',
        lokasiSekitar: j['lokasi_sekitar'] ?? '',
      );
}
