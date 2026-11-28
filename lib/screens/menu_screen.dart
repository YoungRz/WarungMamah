import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/format.dart';
import '../core/language_provider.dart';
import '../core/menu_translator.dart';
import '../models/menu_item.dart';
import '../providers/auth_provider.dart';
import 'form_menu_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _cari = TextEditingController();
  late Future<List<MenuItem>> _future;
  final Map<int, int> _keranjang = {}; // id_menu -> jumlah (khusus pembeli)
  String? _kategoriDipilih; // null = semua kategori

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

  Future<void> _bukaFormMenu({MenuItem? editItem}) async {
    final lang = context.read<LanguageProvider>();
    final tersimpan = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormMenuScreen(editItem: editItem),
      ),
    );

    if (tersimpan == true) {
      _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editItem == null
                  ? lang.t('Menu berhasil ditambahkan', 'Menu added')
                  : lang.t('Menu berhasil diperbarui', 'Menu updated'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _kirimPesananPembeli(List<MenuItem> semuaMenu) async {
    if (_keranjang.isEmpty) return;
    final lang = context.read<LanguageProvider>();
    final items = _keranjang.entries
        .where((e) => e.value > 0)
        .map((e) => {'id_menu': e.key, 'jumlah': e.value})
        .toList();
    if (items.isEmpty) return;

    try {
      await ApiClient.dio.post('/pesanan', data: {
        'tipe_pesanan': 'makan_di_tempat',
        'items': items,
      });
      setState(() => _keranjang.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang.t('Pesanan berhasil dibuat!', 'Order placed!')),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
    }
  }

  String? _resolveMenuImageUrl(String? raw) {
    final val = raw?.trim() ?? '';
    if (val.isEmpty) return null;
    if (val.startsWith('http://') || val.startsWith('https://')) return val;
    final base = AppConfig.baseUrl.trim().endsWith('/')
        ? AppConfig.baseUrl
            .trim()
            .substring(0, AppConfig.baseUrl.trim().length - 1)
        : AppConfig.baseUrl.trim();
    final path = val.startsWith('/') ? val : '/$val';
    return '$base$path';
  }

  Widget _gambar(MenuItem m) {
    const ukuran = 72.0;
    final kosong = Container(
      width: ukuran,
      height: ukuran,
      color: Colors.grey.shade200,
      child: const Icon(Icons.fastfood, color: Colors.grey),
    );
    final raw = m.gambarUrl?.trim();
    if (raw == null || raw.isEmpty) return kosong;

    if (raw.startsWith('data:image')) {
      try {
        final commaIdx = raw.indexOf(',');
        if (commaIdx != -1) {
          return Image.memory(
            base64Decode(raw.substring(commaIdx + 1)),
            width: ukuran,
            height: ukuran,
            fit: BoxFit.cover,
          );
        }
      } catch (_) {
        return kosong;
      }
    }

    final url = _resolveMenuImageUrl(raw);
    if (url == null) return kosong;

    return Image.network(
      url,
      width: ukuran,
      height: ukuran,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          width: ukuran,
          height: ukuran,
          color: Colors.grey.shade200,
          child: const Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (_, _, _) => kosong,
    );
  }

  Widget _kartu(MenuItem m, String role, LanguageProvider lang) {
    final isPemilik = role == 'pemilik';
    final isPembeli = role == 'pembeli';
    final qty = _keranjang[m.id] ?? 0;

    final namaTampil = MenuTranslator.translateName(m.nama, lang);
    final kategoriTampil = MenuTranslator.translateCategory(m.namaKategori, lang);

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
                    Text(
                      namaTampil,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      kategoriTampil,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rupiah.format(m.harga),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (!m.tersedia) Chip(label: Text(lang.t('Habis', 'Sold Out'))),
              if (isPemilik)
                IconButton(
                  tooltip: lang.t('Edit menu', 'Edit menu'),
                  icon: const Icon(Icons.edit),
                  onPressed: () => _bukaFormMenu(editItem: m),
                ),
              if (isPembeli && m.tersedia)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (qty > 0)
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() {
                          if (qty <= 1) {
                            _keranjang.remove(m.id);
                          } else {
                            _keranjang[m.id] = qty - 1;
                          }
                        }),
                      ),
                    if (qty > 0) Text('$qty'),
                    IconButton(
                      tooltip: lang.t('Pesan menu', 'Order item'),
                      icon: const Icon(Icons.add_shopping_cart),
                      onPressed: () =>
                          setState(() => _keranjang[m.id] = qty + 1),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pesan(String teks, {bool coba = false}) {
    final lang = context.watch<LanguageProvider>();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 120),
        Center(child: Text(teks, textAlign: TextAlign.center)),
        if (coba)
          Center(
            child: TextButton(
              onPressed: _muat,
              child: Text(lang.t('Coba lagi', 'Try again')),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final role = context.watch<AuthProvider>().user?.role ?? 'pembeli';
    final isPemilik = role == 'pemilik';
    final isPembeli = role == 'pembeli';
    final totalItem = _keranjang.values.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      floatingActionButton: isPemilik
          ? FloatingActionButton.extended(
              onPressed: () => _bukaFormMenu(),
              icon: const Icon(Icons.add),
              label: Text(lang.t('Tambah Menu', 'Add Menu')),
            )
          : (isPembeli && totalItem > 0
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    final list = await _future.catchError((_) => <MenuItem>[]);
                    await _kirimPesananPembeli(list);
                  },
                  icon: const Icon(Icons.receipt_long),
                  label: Text('${lang.t('Pesan', 'Order')} ($totalItem)'),
                )
              : null),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _cari,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _muat(),
              decoration: InputDecoration(
                hintText: lang.t('Cari menu...', 'Search menu...'),
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lang.t('Semua', 'All')),
                    selected: _kategoriDipilih == null,
                    onSelected: (_) => setState(() => _kategoriDipilih = null),
                  ),
                ),
                ...MenuTranslator.orderedCategories.map((cat) {
                  final isSelected = _kategoriDipilih == cat.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.label(lang)),
                      selected: isSelected,
                      onSelected: (_) => setState(() {
                        _kategoriDipilih = isSelected ? null : cat.id;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 4),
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
                  final query = _cari.text.trim().toLowerCase();
                  final filtered = snap.data!.where((item) {
                    final catId =
                        MenuTranslator.normalizeCategoryId(item.namaKategori);
                    if (_kategoriDipilih != null && catId != _kategoriDipilih) {
                      return false;
                    }
                    if (query.isEmpty) return true;
                    final namaEn =
                        MenuTranslator.translateName(item.nama, lang)
                            .toLowerCase();
                    final katEn =
                        MenuTranslator.translateCategory(item.namaKategori, lang)
                            .toLowerCase();
                    return item.nama.toLowerCase().contains(query) ||
                        item.namaKategori.toLowerCase().contains(query) ||
                        namaEn.contains(query) ||
                        katEn.contains(query);
                  }).toList();

                  filtered.sort((a, b) {
                    if (a.tersedia == b.tersedia) return 0;
                    return a.tersedia ? -1 : 1;
                  });

                  if (filtered.isEmpty) {
                    return _pesan(
                      lang.t('Menu tidak ditemukan', 'No menu found'),
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _kartu(filtered[i], role, lang),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}