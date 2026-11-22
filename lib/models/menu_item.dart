class MenuItem {
  final int id;
  final String nama, namaKategori;
  final String? deskripsi, gambarUrl;
  final double harga;
  final bool tersedia;

  MenuItem({
    required this.id,
    required this.nama,
    required this.namaKategori,
    required this.harga,
    required this.tersedia,
    this.deskripsi,
    this.gambarUrl,
  });

  factory MenuItem.fromJson(Map<String, dynamic> j) => MenuItem(
        id: j['id_menu'],
        nama: j['nama_menu'],
        namaKategori: j['nama_kategori'] ?? '',
        deskripsi: j['deskripsi'],
        gambarUrl: j['gambar_url'],
        // harga bisa datang sebagai angka atau string, dua-duanya aman
        harga: double.tryParse(j['harga'].toString()) ?? 0,
        tersedia: j['is_tersedia'] == true || j['is_tersedia'] == 1,
      );
}
