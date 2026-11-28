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

  factory MenuItem.fromJson(Map<String, dynamic> j) {
    final rawId = j['id_menu'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return MenuItem(
      id: parsedId,
      nama: j['nama_menu']?.toString() ?? '',
      namaKategori: j['nama_kategori']?.toString() ?? '',
      deskripsi: j['deskripsi']?.toString(),
      gambarUrl: j['gambar_url']?.toString(),
      harga: double.tryParse(j['harga']?.toString() ?? '') ?? 0,
      tersedia: j['is_tersedia'] == true ||
          j['is_tersedia'] == 1 ||
          j['is_tersedia']?.toString() == '1',
    );
  }
}