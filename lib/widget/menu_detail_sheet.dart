import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/language_provider.dart';

class MenuDetailSheet extends StatelessWidget {
  final String namaMenu;
  final String deskripsi;
  final num harga;
  final String? kategori;
  final VoidCallback? onTambah;

  const MenuDetailSheet({
    super.key,
    required this.namaMenu,
    required this.deskripsi,
    required this.harga,
    this.kategori,
    this.onTambah,
  });

  String _formatRupiah(num nilai) {
    final s = nilai.round().toString();
    return 'Rp ${s.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          if (kategori != null && kategori!.isNotEmpty) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(kategori!)),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            namaMenu,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            _formatRupiah(harga),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            lang.t('Deskripsi Makanan', 'Food Description'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Text(
              deskripsi.trim().isEmpty
                  ? lang.t(
                      'Belum ada deskripsi untuk menu ini.',
                      'No description available for this item yet.',
                    )
                  : deskripsi,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ),
          if (onTambah != null) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onTambah!();
              },
              icon: const Icon(Icons.add_shopping_cart),
              label: Text(lang.t('Tambah ke Pesanan', 'Add to Order')),
            ),
          ],
        ],
      ),
    );
  }
}