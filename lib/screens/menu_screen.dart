import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../models/menu_item.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _cari = TextEditingController();
  late Future<List<MenuItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = _ambil();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<List<MenuItem>> _ambil() async {
    final q = _cari.text.trim();
    final res = await ApiClient.dio
        .get('/menu', queryParameters: {if (q.isNotEmpty) 'q': q});
    return (res.data['data'] as List)
        .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _muat() => setState(() => _future = _ambil());

  Widget _gambar(MenuItem m) {
    const ukuran = 72.0;
    final kosong = Container(
      width: ukuran,
      height: ukuran,
      color: Colors.grey.shade200,
      child: const Icon(Icons.fastfood, color: Colors.grey),
    );
    if (m.gambarUrl == null) return kosong;
    return CachedNetworkImage(
      imageUrl: m.gambarUrl!,
      width: ukuran,
      height: ukuran,
      fit: BoxFit.cover,
      placeholder: (_, __) => kosong,
      errorWidget: (_, __, ___) => kosong,
    );
  }

  Widget _kartu(MenuItem m) {
    return Opacity(
      opacity: m.tersedia ? 1 : 0.5,
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(8), child: _gambar(m)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.nama,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    Text(m.namaKategori,
                        style: TextStyle(color: Colors.grey.shade600)),
                    const SizedBox(height: 4),
                    Text(rupiah.format(m.harga),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (!m.tersedia) const Chip(label: Text('Habis')),
            ],
          ),
        ),
      ),
    );
  }

  // loading, kosong, dan error: tiga state yang wajib ada di tiap layar
  Widget _pesan(String teks, {bool coba = false}) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Center(child: Text(teks, textAlign: TextAlign.center)),
        if (coba)
          Center(
            child: TextButton(onPressed: _muat, child: const Text('Coba lagi')),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _cari,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _muat(),
            decoration: InputDecoration(
              hintText: 'Cari menu...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              _muat();
              await _future.catchError((_) => <MenuItem>[]);
            },
            child: FutureBuilder<List<MenuItem>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _pesan(pesanError(snap.error!), coba: true);
                }
                final data = snap.data!;
                if (data.isEmpty) return _pesan('Menu tidak ditemukan');
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: data.length,
                  itemBuilder: (_, i) => _kartu(data[i]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
