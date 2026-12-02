import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../models/menu_item.dart';
import '../providers/auth_provider.dart';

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

  Future<void> _muat() async {
    try {
      final data = await _ambilPesanan();
      if (!mounted) return;
      setState(() {
        _future = Future.value(data);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _future = Future.error(e);
      });
    }
  }

  String _resolveGambar(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = ApiClient.dio.options.baseUrl.replaceAll(RegExp(r'/$'), '');
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '$base$path';
  }

  Future<void> _gantiStatus(int idPesanan, String statusBaru) async {
    String? alasanBatal;
    if (statusBaru == 'dibatalkan') {
      alasanBatal = await _dialogTeks(
        judul: 'Alasan Pembatalan',
        label: 'Alasan pembatalan',
        teksTindakan: 'Batalkan',
      );
      if (alasanBatal == null || alasanBatal.trim().isEmpty) return;
    }

    try {
      await ApiClient.dio.patch(
        '/pesanan/$idPesanan/status',
        data: {
          'status': statusBaru,
          if (alasanBatal != null) 'alasan_batal': alasanBatal.trim(),
        },
      );
      await _muat();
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

  Future<void> _dialogCatatanKaryawan(int idPesanan, String? catatanLama) async {
    final hasil = await _dialogTeks(
      judul: 'Deskripsi / Catatan Pesanan',
      label: 'Catatan dari karyawan/pemilik',
      nilaiAwal: catatanLama ?? '',
      teksTindakan: 'Simpan',
    );
    if (hasil == null) return;

    try {
      await ApiClient.dio.patch(
        '/pesanan/$idPesanan/catatan',
        data: {
          'catatan_karyawan': hasil.trim().isEmpty ? null : hasil.trim(),
        },
      );
      await _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan pesanan diperbarui')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
    }
  }

  Future<void> _dialogAjukanBatal(int idPesanan) async {
    final alasan = await _dialogTeks(
      judul: 'Ajukan Pembatalan',
      label: 'Alasan pengajuan pembatalan',
      teksTindakan: 'Ajukan',
    );
    if (alasan == null || alasan.trim().isEmpty) return;

    try {
      await ApiClient.dio.patch(
        '/pesanan/$idPesanan/batal',
        data: {'alasan_batal': alasan.trim()},
      );
      await _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengajuan pembatalan dikirim')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
    }
  }

  Future<void> _hapusPesanan(int idPesanan) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pesanan'),
        content: Text('Hapus Pesanan #$idPesanan secara permanen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    try {
      await ApiClient.dio.delete('/pesanan/$idPesanan');
      await _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pesanan #$idPesanan dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(pesanError(e))));
      }
    }
  }

  Future<String?> _dialogTeks({
    required String judul,
    required String label,
    String nilaiAwal = '',
    required String teksTindakan,
  }) {
    final ctrl = TextEditingController(text: nilaiAwal);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: Text(teksTindakan),
          ),
        ],
      ),
    );
  }

  Future<void> _bukaDetailPesanan(Map rawPesanan, String role) async {
    final id = int.tryParse(
            (rawPesanan['id_pesanan'] ?? rawPesanan['id'])?.toString() ?? '') ??
        0;
    Map detail = rawPesanan;
    if (id > 0) {
      try {
        final res = await ApiClient.dio.get('/pesanan/$id');
        if (res.data['data'] is Map) {
          detail = res.data['data'] as Map;
        }
      } catch (_) {}
    }

    if (!mounted) return;
    final items = (detail['items'] as List?) ?? <dynamic>[];
    final status = (detail['status'] ?? 'dimasak').toString();
    final catatanKaryawan = detail['catatan_karyawan']?.toString();
    final alasanBatal = detail['alasan_batal']?.toString();
    final total = double.tryParse(detail['total_harga']?.toString() ?? '') ?? 0;
    final isStaff = role == 'karyawan' || role == 'pemilik';
    final isPembeli = role == 'pembeli';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, sc) => Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: sc,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Detail Pesanan #$id',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  Chip(label: Text(status.toUpperCase())),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                  'Pembeli: ${detail['nama_pembeli'] ?? '-'} • ${detail['tipe_pesanan'] ?? '-'}'),
              if (detail['nomor_meja'] != null)
                Text('Meja: ${detail['nomor_meja']}'),
              if (detail['alamat_antar'] != null)
                Text('Alamat: ${detail['alamat_antar']}'),
              const Divider(height: 20),

              if (catatanKaryawan != null && catatanKaryawan.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Deskripsi / Catatan:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(catatanKaryawan),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              if (alasanBatal != null && alasanBatal.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Text(
                    alasanBatal,
                    style: TextStyle(color: Colors.red.shade800),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              const Text('Item Pesanan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              ...items.map((rawIt) {
                final it = rawIt as Map;
                final imgUrl = _resolveGambar(it['gambar']?.toString());
                final hargaSatuan =
                    double.tryParse(it['harga_satuan']?.toString() ?? '') ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: imgUrl.isNotEmpty
                          ? Image.network(
                              imgUrl,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _thumbFallback(),
                            )
                          : _thumbFallback(),
                    ),
                    title: Text(it['nama_menu']?.toString() ?? 'Menu'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${it['jumlah']}x • ${rupiah.format(hargaSatuan)}'),
                        if (it['catatan'] != null &&
                            it['catatan'].toString().isNotEmpty)
                          Text('Catatan: ${it['catatan']}'),
                      ],
                    ),
                  ),
                );
              }),

              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(rupiah.format(total),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 16),

              if (isStaff && id > 0) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _dialogCatatanKaryawan(id, catatanKaryawan);
                  },
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Beri / Edit Deskripsi'),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _hapusPesanan(id);
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus Pesanan'),
                ),
              ],

              if (isPembeli &&
                  id > 0 &&
                  (status == 'pending' || status == 'dimasak')) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _dialogAjukanBatal(id);
                  },
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Ajukan Pembatalan'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbFallback() => Container(
        width: 56,
        height: 56,
        color: Colors.grey.shade200,
        child: const Icon(Icons.fastfood, color: Colors.grey),
      );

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
                    'items': [
                      {
                        'id_menu': menuTerpilihId,
                        'jumlah': jumlah,
                        'catatan': catatanCtrl.text.trim().isEmpty
                            ? null
                            : catatanCtrl.text.trim(),
                      }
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
      await _muat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pesanan berhasil dicatat')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().user?.role ?? 'pembeli';
    final isStaff = role == 'karyawan' || role == 'pemilik';
    final isPembeli = role == 'pembeli';

    return Scaffold(
      floatingActionButton: isPembeli
          ? FloatingActionButton.extended(
              onPressed: _dialogCatatPesanan,
              icon: const Icon(Icons.add),
              label: const Text('Buat Pesanan'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _muat,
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
                        : 'dimasak';
                final total =
                    double.tryParse(p['total_harga']?.toString() ?? '') ?? 0;
                final catatanKaryawan = p['catatan_karyawan']?.toString();
                final alasanBatal = p['alasan_batal']?.toString();

                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: InkWell(
                    onTap: () => _bukaDetailPesanan(p, role),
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
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              Text(rupiah.format(total),
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                              'Pembeli: ${p['nama_pembeli'] ?? p['nama'] ?? '-'} • ${p['tipe_pesanan'] ?? '-'}'),
                          const SizedBox(height: 8),

                          if (isStaff) ...[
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
                                if (val != null &&
                                    val != statusSaatIni &&
                                    id > 0) {
                                  _gantiStatus(id, val);
                                }
                              },
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: id > 0
                                      ? () => _dialogCatatanKaryawan(
                                          id, catatanKaryawan)
                                      : null,
                                  icon: const Icon(Icons.edit_note, size: 18),
                                  label: const Text('Deskripsi'),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                      foregroundColor: Colors.red),
                                  onPressed:
                                      id > 0 ? () => _hapusPesanan(id) : null,
                                  icon:
                                      const Icon(Icons.delete_outline, size: 18),
                                  label: const Text('Hapus'),
                                ),
                              ],
                            ),
                          ],

                          if (isPembeli) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Chip(
                                  label: Text(
                                      'Proses: ${statusSaatIni.toUpperCase()}'),
                                ),
                                if (id > 0 &&
                                    (statusSaatIni == 'pending' ||
                                        statusSaatIni == 'dimasak'))
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                        foregroundColor: Colors.red),
                                    onPressed: () => _dialogAjukanBatal(id),
                                    icon: const Icon(Icons.cancel_outlined,
                                        size: 18),
                                    label: const Text('Ajukan Batal'),
                                  ),
                              ],
                            ),
                          ],

                          if (catatanKaryawan != null &&
                              catatanKaryawan.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text('Deskripsi: $catatanKaryawan',
                                style: const TextStyle(fontSize: 12)),
                          ],
                          if (alasanBatal != null && alasanBatal.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(alasanBatal,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.red.shade700)),
                          ],
                        ],
                      ),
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