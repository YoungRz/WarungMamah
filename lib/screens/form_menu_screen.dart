import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/language_provider.dart';
import '../models/menu_item.dart';

class FormMenuScreen extends StatefulWidget {
  final MenuItem? editItem;

  const FormMenuScreen({super.key, this.editItem});

  @override
  State<FormMenuScreen> createState() => _FormMenuScreenState();
}

class _FormMenuScreenState extends State<FormMenuScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _namaCtrl;
  late final TextEditingController _deskCtrl;
  late final TextEditingController _hargaCtrl;
  late final TextEditingController _gbrCtrl;

  late int _idKategori;
  late bool _tersedia;
  Uint8List? _pickedBytes;
  String? _pickedFileName;
  String _pickedMimeSubType = 'jpeg';
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    final item = widget.editItem;
    _namaCtrl = TextEditingController(text: item?.nama ?? '');
    _deskCtrl = TextEditingController(text: item?.deskripsi ?? '');
    _hargaCtrl = TextEditingController(
      text: item != null ? item.harga.toStringAsFixed(0) : '',
    );
    _gbrCtrl = TextEditingController(text: item?.gambarUrl ?? '');

    _idKategori = 1;
    final katAwal = item?.namaKategori.toLowerCase() ?? '';
    if (katAwal.contains('makanan') || katAwal.contains('main')) {
      _idKategori = 2;
    } else if (katAwal.contains('cemilan') ||
        katAwal.contains('camilan') ||
        katAwal.contains('snack')) {
      _idKategori = 3;
    }

    _tersedia = item?.tersedia ?? true;
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _deskCtrl.dispose();
    _hargaCtrl.dispose();
    _gbrCtrl.dispose();
    super.dispose();
  }

  String? _resolveUrl(String? raw) {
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

  Future<void> _pilihFotoMenu() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lowerName = file.name.toLowerCase();
      final lowerMime = (file.mimeType ?? '').toLowerCase();

      String subType = 'jpeg';
      String ext = 'jpg';
      if (lowerMime.contains('png') || lowerName.endsWith('.png')) {
        subType = 'png';
        ext = 'png';
      } else if (lowerMime.contains('webp') || lowerName.endsWith('.webp')) {
        subType = 'webp';
        ext = 'webp';
      }

      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedMimeSubType = subType;
        _pickedFileName = lowerName.contains('.')
            ? file.name.trim()
            : 'menu_foto.$ext';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanError(e))),
      );
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final path =
        widget.editItem == null ? '/menu' : '/menu/${widget.editItem!.id}';
    final harga = double.parse(_hargaCtrl.text.trim());
    final namaMenu = _namaCtrl.text.trim();
    final deskripsi = _deskCtrl.text.trim();
    final urlManual = _gbrCtrl.text.trim().isEmpty ? null : _gbrCtrl.text.trim();

    try {
      if (_pickedBytes != null) {
        final formData = FormData.fromMap({
          'id_kategori': _idKategori.toString(),
          'nama_menu': namaMenu,
          'deskripsi': deskripsi,
          'harga': harga.toString(),
          'is_tersedia': _tersedia.toString(),
          'gambar': MultipartFile.fromBytes(
            _pickedBytes!,
            filename: _pickedFileName ?? 'menu_foto.jpg',
            contentType: MediaType('image', _pickedMimeSubType),
          ),
        });

        if (widget.editItem == null) {
          await ApiClient.dio.post(path, data: formData);
        } else {
          await ApiClient.dio.put(path, data: formData);
        }
      } else {
        final payload = {
          'id_kategori': _idKategori,
          'nama_menu': namaMenu,
          'deskripsi': deskripsi,
          'harga': harga,
          'gambar_url': urlManual,
          'is_tersedia': _tersedia,
        };
        if (widget.editItem == null) {
          await ApiClient.dio.post(path, data: payload);
        } else {
          await ApiClient.dio.put(path, data: payload);
        }
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesanError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Widget _previewGambar() {
    const double tinggi = 160;
    if (_pickedBytes != null) {
      return Image.memory(
        _pickedBytes!,
        height: tinggi,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    }
    final resolved = _resolveUrl(_gbrCtrl.text);
    if (resolved != null) {
      return CachedNetworkImage(
        imageUrl: resolved,
        height: tinggi,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          height: tinggi,
          color: Colors.grey.shade200,
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (_, _, _) => Container(
          height: tinggi,
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image),
        ),
      );
    }
    return Container(
      height: tinggi,
      width: double.infinity,
      color: Colors.grey.shade200,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, size: 36),
          SizedBox(height: 6),
          Text('Belum ada foto dipilih'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final isEdit = widget.editItem != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? lang.t('Edit Menu', 'Edit Menu')
              : lang.t('Tambah Menu Baru', 'Add New Menu'),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _previewGambar(),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _menyimpan ? null : _pilihFotoMenu,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  lang.t(
                    'Pilih Foto Makanan (Galeri)',
                    'Pick Food Photo (Gallery)',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _idKategori,
                decoration: InputDecoration(
                  labelText: lang.t('Kategori', 'Category'),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 1,
                    child: Text(lang.t('Minuman', 'Drinks')),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text(lang.t('Makanan Berat', 'Main Dishes')),
                  ),
                  DropdownMenuItem(
                    value: 3,
                    child: Text(lang.t('Cemilan', 'Snacks')),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _idKategori = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _namaCtrl,
                decoration: InputDecoration(
                  labelText: lang.t('Nama menu', 'Menu name'),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? lang.t('Nama menu wajib diisi', 'Menu name is required')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hargaCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: lang.t('Harga', 'Price'),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) {
                  final h = double.tryParse(v?.trim() ?? '');
                  if (h == null || h <= 0) {
                    return lang.t(
                      'Harga harus lebih dari 0',
                      'Price must be greater than 0',
                    );
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _deskCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: lang.t('Deskripsi', 'Description'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _gbrCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: lang.t(
                    'URL Gambar (opsional)',
                    'Image URL (optional)',
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(lang.t('Tersedia', 'Available')),
                value: _tersedia,
                onChanged: (v) => setState(() => _tersedia = v),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _menyimpan ? null : _simpan,
                  child: _menyimpan
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          isEdit
                              ? lang.t('Update Menu', 'Update Menu')
                              : lang.t('Simpan Menu', 'Save Menu'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}