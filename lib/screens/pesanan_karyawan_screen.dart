import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../models/menu_item.dart';

class PesananKaryawanScreen extends StatefulWidget {
  const PesananKaryawanScreen({super.key});

  @override
  State<PesananKaryawanScreen> createState() => _PesananKaryawanScreenState();
}

class _PesananKaryawanScreenState extends State<PesananKaryawanScreen> {
  static const _statusList = [
    'pending',
    'dimasak',
    'siap',
    'diantar',
    'selesai',
    'dibatalkan',
  ];

  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _ambilPesanan();
  }

  Future<List<dynamic>> _ambilPesanan() async {
    final res = await ApiClient.dio.get('/pesanan');
    final data = res.data['data'];
    return data is List ? data : <dynamic>[];
  }

  void _muat() => setState(() => _future = _ambilPesanan());

  Future<void> _gantiStatus(int idPesanan, String statusBaru) async {
    try {
      await ApiClient.dio
          .patch('/pesanan/$idPesanan/status', data: {'status': statusBaru});
      _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status diubah menjadi $statusBaru')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
    }
  }

  Future<void> _dialogCatatPesanan() async {
    List<MenuItem> daftarMenu = [];
    try {
      final res = await ApiClient.dio.get('/menu');
      daftarMenu = (res.data['data'] as List)
          .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
          .where((m) => m.tersedia)
          .toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
      return;
    }

    if (daftarMenu.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Tidak ada menu tersedia')));
      }
      return;
    }

    int menuTerpilihId = daftarMenu.first.id;
    int jumlah = 1;
    String tipePesanan = 'makan_di_tempat';
    final catatanCtrl = TextEditingController();

    final sukses = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Catat Pesanan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: tipePesanan,
                  decoration: const InputDecoration(
                      labelText: 'Tipe Pesanan', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: 'makan_di_tempat',
                        child: Text('Makan di tempat')),
                    DropdownMenuItem(value: 'bungkus', child: Text('Bungkus')),
                    DropdownMenuItem(value: 'antar', child: Text('Antar')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tipePesanan = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: menuTerpilihId,
                  decoration: const InputDecoration(
                      labelText: 'Menu', border: OutlineInputBorder()),
                  items: daftarMenu
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text('${m.nama} (${rupiah.format(m.harga)})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => menuTerpilihId = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Jumlah'),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: jumlah > 1
                              ? () => setDialogState(() => jumlah--)
                              : null,
                        ),
                        Text('$jumlah'),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () => setDialogState(() => jumlah++),
                        ),
                      ],
                    ),
                  ],
                ),
                TextField(
                  controller: catatanCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                try {
                  await ApiClient.dio.post('/pesanan', data: {
                    'tipe_pesanan': tipePesanan,
                    'catatan': catatanCtrl.text.trim().isEmpty
                        ? null
                        : catatanCtrl.text.trim(),
                    'items': [
                      {'id_menu': menuTerpilihId, 'jumlah': jumlah}
                    ],
                  });
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text(pesanError(e))));
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (sukses == true) {
      _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pesanan berhasil dicatat')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _dialogCatatPesanan,
        icon: const Icon(Icons.add),
        label: const Text('Catat Pesanan'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _muat();
          await _future.catchError((_) => <dynamic>[]);
        },
        child: FutureBuilder<List<dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(child: Text(pesanError(snap.error!))),
                  Center(
                    child: TextButton(
                        onPressed: _muat, child: const Text('Coba lagi')),
                  ),
                ],
              );
            }
            final rows = snap.data ?? <dynamic>[];
            if (rows.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Belum ada pesanan')),
                ],
              );
            }
            return ListView.builder(
              itemCount: rows.length,
              itemBuilder: (_, i) {
                final p = rows[i] as Map;
                final id = int.tryParse(
                        (p['id_pesanan'] ?? p['id'])?.toString() ?? '') ??
                    0;
                final statusSaatIni =
                    _statusList.contains(p['status']?.toString())
                        ? p['status'].toString()
                        : 'pending';
                final total =
                    double.tryParse(p['total_harga']?.toString() ?? '') ?? 0;

                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Pesanan #$id',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(rupiah.format(total),
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.primary)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                            'Pembeli: ${p['nama_pembeli'] ?? p['nama'] ?? '-'} • ${p['tipe_pesanan'] ?? '-'}'),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: statusSaatIni,
                          decoration: const InputDecoration(
                            labelText: 'Status Pesanan',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: _statusList
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s.toUpperCase()),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null && val != statusSaatIni && id > 0) {
                              _gantiStatus(id, val);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}