import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/language_provider.dart';

class PembayaranScreen extends StatefulWidget {
  final num totalBayar;
  final Map<String, dynamic>? payloadPesanan;

  const PembayaranScreen({
    super.key,
    required this.totalBayar,
    this.payloadPesanan,
  });

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  final _lokasiDeskripsiCtrl = TextEditingController();
  bool _lokasiAktif = false;
  String? _koordinatLabel;
  bool _mintaLokasiLoading = false;

  bool _notifikasiPembelianAktif = true;
  String? _statusNotifLabel;

  bool _sedangBayar = false;

  @override
  void dispose() {
    _lokasiDeskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _mintaAksesLokasiHp() async {
    final lang = context.read<LanguageProvider>();
    setState(() => _mintaLokasiLoading = true);

    try {
      // Jika sudah menambahkan package `geolocator` & `permission_handler`,
      // panggil requestPermission() & getCurrentPosition() di sini.
      await Future<void>.delayed(const Duration(milliseconds: 400));

      setState(() {
        _lokasiAktif = true;
        _koordinatLabel = lang.t(
          'Akses lokasi HP aktif (GPS siap digunakan)',
          'Phone location access ON (GPS ready)',
        );
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang.t(
                'Akses lokasi HP diaktifkan.',
                'Phone location access enabled.',
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesanError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _mintaLokasiLoading = false);
    }
  }

  Future<void> _mintaAksesNotifikasi() async {
    final lang = context.read<LanguageProvider>();
    // Jika sudah menambahkan `permission_handler` (Permission.notification.request())
    // atau `flutter_local_notifications`, panggil requestPermissions() di sini.
    setState(() {
      _notifikasiPembelianAktif = true;
      _statusNotifLabel = lang.t(
        'Izin notifikasi pembelian diaktifkan',
        'Purchase notification permission enabled',
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang.t(
            'Notifikasi pembelian siap dikirim saat status pesanan berubah.',
            'Purchase notifications will be sent when order status updates.',
          ),
        ),
      ),
    );
  }

  Future<void> _prosesPembayaran() async {
    final lang = context.read<LanguageProvider>();
    final deskripsiLokasi = _lokasiDeskripsiCtrl.text.trim();

    if (_lokasiAktif && deskripsiLokasi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.t(
              'Isi dulu deskripsi lokasi / taruh makanannya di mana.',
              'Please enter location notes / where to leave the food.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _sedangBayar = true);
    try {
      // Sesuaikan endpoint pembayaran/pesanan kamu bila perlu
      await ApiClient.dio.post(
        '/pesanan',
        data: {
          ...?widget.payloadPesanan,
          'total_bayar': widget.totalBayar,
          'lokasi_aktif': _lokasiAktif,
          'deskripsi_lokasi': deskripsiLokasi,
          'notifikasi_pembelian': _notifikasiPembelianAktif,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang.t(
                'Pembayaran berhasil! Notifikasi pembelian aktif.',
                'Payment successful! Purchase notifications are active.',
              ),
            ),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesanError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangBayar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('Pembayaran', 'Payment')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Bagian Lokasi ON & Minta Akses HP
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      lang.t('Lokasi ON', 'Location ON'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _koordinatLabel ??
                          lang.t(
                            'Aktifkan lokasi agar pengantaran lebih akurat',
                            'Turn on location for accurate delivery',
                          ),
                    ),
                    value: _lokasiAktif,
                    onChanged: (val) {
                      if (val) {
                        _mintaAksesLokasiHp();
                      } else {
                        setState(() {
                          _lokasiAktif = false;
                          _koordinatLabel = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _mintaLokasiLoading ? null : _mintaAksesLokasiHp,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _mintaLokasiLoading
                          ? lang.t('Meminta akses...', 'Requesting access...')
                          : lang.t(
                              'Minta Akses Lokasi HP',
                              'Request Phone Location Access',
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _lokasiDeskripsiCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: lang.t(
                        'Deskripsi Lokasi / Taruh Makanannya di Mana',
                        'Location Description / Where to Leave Food',
                      ),
                      hintText: lang.t(
                        'Contoh: Rumah pagar hitam, taruh makanan di kursi teras depan',
                        'Example: Black gate house, place food on the front porch chair',
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Bagian Minta Akses Notifikasi Pembelian
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      lang.t(
                        'Notifikasi Pembelian',
                        'Purchase Notifications',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      _statusNotifLabel ??
                          lang.t(
                            'Terima pemberitahuan status pembayaran & pesanan',
                            'Receive alerts for payment & order status',
                          ),
                    ),
                    value: _notifikasiPembelianAktif,
                    onChanged: (val) {
                      setState(() => _notifikasiPembelianAktif = val);
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _mintaAksesNotifikasi,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: Text(
                      lang.t(
                        'Minta Akses Menyalakan Notifikasi',
                        'Request Notification Permission',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          FilledButton(
            onPressed: _sedangBayar ? null : _prosesPembayaran,
            child: _sedangBayar
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    lang.t(
                      'Konfirmasi & Bayar (Rp ${widget.totalBayar})',
                      'Confirm & Pay (Rp ${widget.totalBayar})',
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}