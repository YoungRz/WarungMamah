import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../core/language_provider.dart';
import '../../providers/auth_provider.dart';

class StatistikScreen extends StatefulWidget {
  const StatistikScreen({super.key});

  @override
  State<StatistikScreen> createState() => _StatistikScreenState();
}

class _StatistikScreenState extends State<StatistikScreen> {
  String _periode = 'semua';
  bool _loading = true;
  bool _menyimpan = false;
  String? _error;

  int _totalTransaksi = 0;
  int _totalItemTerjual = 0;
  num _totalOmzet = 0;
  num _totalProfit = 0;
  List<dynamic> _rincianMenu = [];

  @override
  void initState() {
    super.initState();
    _ambilStatistik();
  }

  Future<void> _ambilStatistik() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await ApiClient.dio.get(
        '/laporan/statistik',
        queryParameters: {'periode': _periode},
      );
      final data = (res.data['data'] ?? {}) as Map<String, dynamic>;

      setState(() {
        _totalTransaksi = ((data['total_transaksi'] ?? 0) as num).toInt();
        _totalItemTerjual = ((data['total_item_terjual'] ?? 0) as num).toInt();
        _totalOmzet = (data['total_omzet'] ?? 0) as num;
        _totalProfit = (data['total_profit'] ?? _totalOmzet) as num;
        _rincianMenu = List<dynamic>.from(
          data['rincian_menu'] ?? const [],
        );
      });
    } catch (e) {
      setState(() => _error = pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bukaFormTambahStatistik() async {
    final lang = context.read<LanguageProvider>();
    final itemsMenu = [];

    try {
      final res = await ApiClient.dio.get('/menu');
      final rawList = (res.data['data'] ?? const []) as List;
      for (final e in rawList) {
        if (e is Map) {
          itemsMenu.add(Map<String, dynamic>.from(e));
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError(e))),
      );
      return;
    }

    if (itemsMenu.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.t('Belum ada menu tersedia', 'No menu items available'),
          ),
        ),
      );
      return;
    }

    final firstItem = itemsMenu.first as Map<String, dynamic>;
    int? selectedMenuId = ((firstItem['id'] ?? firstItem['id_menu']) as num?)
        ?.toInt();
    final jumlahCtrl = TextEditingController(text: '1');
    final catatanCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    if (!mounted) return;
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      lang.t(
                        'Tambah Data Statistik',
                        'Add Statistics Data',
                      ),
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField(
                      initialValue: selectedMenuId,
                      decoration: InputDecoration(
                      
                        labelText: lang.t('Pilih Menu', 'Select Menu'),
                        border: const OutlineInputBorder(),
                      ),
                      items: itemsMenu.map((raw) {
                        final m = raw as Map<String, dynamic>;
                        final idVal =
                            ((m['id'] ?? m['id_menu']) as num).toInt();
                        final namaVal =
                            m['nama_menu']?.toString() ?? 'Menu #$idVal';
                        return DropdownMenuItem(
                          value: idVal,
                          child: Text(namaVal),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setModalState(() => selectedMenuId = val as int?);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: jumlahCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: lang.t('Jumlah Terjual', 'Quantity Sold'),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) {
                          return lang.t(
                            'Masukkan jumlah minimal 1',
                            'Enter a quantity of at least 1',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: catatanCtrl,
                      decoration: InputDecoration(
                        labelText: lang.t(
                          'Catatan (opsional)',
                          'Note (optional)',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _menyimpan
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              if (selectedMenuId == null) return;

                              setModalState(() => _menyimpan = true);
                              try {
                                await ApiClient.dio.post(
                                  '/laporan/statistik',
                                  data: {
                                    'id_menu': selectedMenuId,
                                    'jumlah_terjual':
                                        int.parse(jumlahCtrl.text.trim()),
                                    'catatan': catatanCtrl.text.trim().isEmpty
                                        ? null
                                        : catatanCtrl.text.trim(),
                                  },
                                );
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text(pesanError(e))),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setModalState(() => _menyimpan = false);
                                }
                              }
                            },
                      child: Text(
                        lang.t('Simpan Data', 'Save Data'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    jumlahCtrl.dispose();
    catatanCtrl.dispose();

    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.t(
              'Data statistik berhasil ditambahkan',
              'Statistics data added',
            ),
          ),
        ),
      );
      await _ambilStatistik();
    }
  }

  String _rupiah(num nilai) {
    final angka = nilai.round().toString();
    final pola = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return 'Rp ${angka.replaceAllMapped(pola, (m) => '${m[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final role = context.watch<AuthProvider>().user?.role ?? 'pembeli';
    final isPemilik = role == 'pemilik';

    final maxTerjual = _rincianMenu.isEmpty
        ? 1
        : _rincianMenu
            .map((e) => ((e['jumlah_terjual'] ?? 0) as num).toInt())
            .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      floatingActionButton: isPemilik
          ? FloatingActionButton.extended(
              onPressed: _bukaFormTambahStatistik,
              icon: const Icon(Icons.add_chart),
              label: Text(lang.t('Tambah Data', 'Add Data')),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _ambilStatistik,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'hari_ini',
                  label: Text(lang.t('Hari Ini', 'Today')),
                ),
                ButtonSegment(
                  value: 'bulan_ini',
                  label: Text(lang.t('Bulan Ini', 'This Month')),
                ),
                ButtonSegment(
                  value: 'semua',
                  label: Text(lang.t('Semua', 'All')),
                ),
              ],
              selected: {_periode},
              onSelectionChanged: (pilihan) {
                setState(() => _periode = pilihan.first);
                _ambilStatistik();
              },
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _ambilStatistik,
                        child: Text(lang.t('Coba Lagi', 'Try Again')),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.t('Total Profit', 'Total Profit'),
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _rupiah(_totalProfit),
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${lang.t('Omzet', 'Revenue')} ${_rupiah(_totalOmzet)} • $_totalTransaksi ${lang.t('pesanan selesai', 'completed orders')}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.inventory_2_outlined),
                            const SizedBox(height: 8),
                            Text(
                              '$_totalItemTerjual ${lang.t('item', 'items')}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(lang.t('Barang Terjual', 'Items Sold')),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_circle_outline),
                            const SizedBox(height: 8),
                            Text(
                              '$_totalTransaksi ${lang.t('order', 'orders')}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(lang.t('Pesanan Selesai', 'Completed Orders')),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                lang.t('Rincian Barang Terjual', 'Sales Breakdown by Item'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (_rincianMenu.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        lang.t(
                          'Belum ada barang terjual pada periode ini.',
                          'No items sold in this period.',
                        ),
                      ),
                    ),
                  ),
                )
              else
                ..._rincianMenu.map((item) {
                  final nama = item['nama_menu']?.toString() ?? '-';
                  final terjual = ((item['jumlah_terjual'] ?? 0) as num).toInt();
                  final pendapatan = (item['pendapatan'] ?? 0) as num;
                  final rasio = maxTerjual > 0 ? terjual / maxTerjual : 0.0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                '$terjual ${lang.t('terjual', 'sold')}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: rasio.toDouble(),
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${lang.t('Pendapatan', 'Revenue')}: ${_rupiah(pendapatan)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}