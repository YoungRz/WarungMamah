import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/language_provider.dart';
import '../providers/auth_provider.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? _localPreviewBytes;
  bool _sibuk = false;

  String? _resolveFullPhotoUrl(String? rawUrl) {
    final raw = rawUrl?.trim() ?? '';
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final cleanBase = AppConfig.baseUrl.trim().endsWith('/')
        ? AppConfig.baseUrl
            .trim()
            .substring(0, AppConfig.baseUrl.trim().length - 1)
        : AppConfig.baseUrl.trim();
    final cleanPath = raw.startsWith('/') ? raw : '/$raw';
    return '$cleanBase$cleanPath';
  }

  String? _extractPhotoUrl(dynamic user) {
    if (user == null) return null;
    for (final getter in [
      () => (user as dynamic).fotoUrl,
      () => (user as dynamic).foto_url,
      () => (user as dynamic).fotoProfil,
      () => (user as dynamic).foto_profil,
      () => (user as dynamic).photoUrl,
      () => (user as dynamic).photo_url,
      () => (user as dynamic).avatar,
      () => (user as dynamic).foto,
    ]) {
      try {
        final val = getter();
        if (val is String && val.trim().isNotEmpty) return val.trim();
      } catch (_) {}
    }
    return null;
  }

  ImageProvider? _buildAvatar(dynamic user) {
    if (_localPreviewBytes != null) {
      return MemoryImage(_localPreviewBytes!);
    }
    final fullUrl = _resolveFullPhotoUrl(_extractPhotoUrl(user));
    if (fullUrl != null) {
      return NetworkImage(fullUrl);
    }
    return null;
  }

  Future<void> _gantiFoto() async {
    final lang = context.read<LanguageProvider>();
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      setState(() {
        _localPreviewBytes = bytes;
        _sibuk = true;
      });

      await context.read<AuthProvider>().gantiFotoProfil(picked);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang.t('Foto profil diperbarui.', 'Profile photo updated.'),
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
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _dialogEditNama(String namaSekarang) async {
    final lang = context.read<LanguageProvider>();
    final ctrl = TextEditingController(text: namaSekarang);

    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('Ubah Nama', 'Edit Name')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: lang.t('Nama', 'Name'),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(lang.t('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(lang.t('Simpan', 'Save')),
          ),
        ],
      ),
    );

    ctrl.dispose();
    if (hasil == null || hasil.isEmpty || !mounted) return;

    setState(() => _sibuk = true);
    try {
      await context.read<AuthProvider>().gantiNama(hasil);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang.t('Nama diperbarui.', 'Name updated.')),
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
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _dialogGantiPassword() async {
    final lang = context.read<LanguageProvider>();
    final lamaCtrl = TextEditingController();
    final baruCtrl = TextEditingController();
    final konfirmCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('Ubah Kata Sandi', 'Change Password')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: lamaCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: lang.t('Kata Sandi Lama', 'Current Password'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: baruCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: lang.t('Kata Sandi Baru', 'New Password'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: konfirmCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText:
                      lang.t('Konfirmasi Kata Sandi', 'Confirm Password'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(lang.t('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(lang.t('Simpan', 'Save')),
          ),
        ],
      ),
    );

    final pLama = lamaCtrl.text;
    final pBaru = baruCtrl.text;
    final pKonfirm = konfirmCtrl.text;
    lamaCtrl.dispose();
    baruCtrl.dispose();
    konfirmCtrl.dispose();

    if (ok != true || !mounted) return;

    if (pLama.isEmpty || pBaru.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.t(
              'Kata sandi lama dan baru wajib diisi.',
              'Current and new password are required.',
            ),
          ),
        ),
      );
      return;
    }

    if (pBaru != pKonfirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.t(
              'Konfirmasi kata sandi tidak cocok.',
              'Passwords do not match.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _sibuk = true);
    try {
      await context.read<AuthProvider>().gantiPassword(
            passwordLama: pLama,
            passwordBaru: pBaru,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang.t('Kata sandi diperbarui.', 'Password updated.'),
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
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final auth = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final user = auth.user;

    final nama = user?.nama ?? '-';
    final email = user?.email ?? '-';
    final role = user?.role ?? '-';
    final avatar = _buildAvatar(user);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: lang.t('Kembali', 'Back'),
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(lang.t('Profil', 'Profile')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _sibuk ? null : _gantiFoto,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: colorScheme.primaryContainer,
                            backgroundImage: avatar,
                            child: avatar == null
                                ? Icon(
                                    Icons.person,
                                    size: 36,
                                    color: colorScheme.onPrimaryContainer,
                                  )
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.camera_alt,
                                size: 14,
                                color: colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            style:
                                Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colorScheme.outline),
                            ),
                            child: Text(
                              role,
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(lang.t('Ubah Nama', 'Edit Name')),
                    subtitle: Text(nama),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _sibuk ? null : () => _dialogEditNama(nama),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: Text(
                        lang.t('Ganti Foto Profil', 'Change Profile Photo')),
                    subtitle: Text(
                      lang.t(
                          'Pilih foto dari galeri', 'Choose photo from gallery'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _sibuk ? null : _gantiFoto,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_outlined),
                    title: Text(lang.t('Ubah Kata Sandi', 'Change Password')),
                    subtitle: Text(
                      lang.t('Perbarui kata sandi akun',
                          'Update account password'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _sibuk ? null : _dialogGantiPassword,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: Text(lang.t('Pengaturan Aplikasi', 'App Settings')),
                    subtitle: Text(
                      lang.t(
                        'Bahasa (ID/EN) dan preferensi aplikasi',
                        'Language (ID/EN) and app preferences',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SettingsScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => context.read<AuthProvider>().logout(),
              icon: const Icon(Icons.logout),
              label: Text(lang.t('Keluar', 'Sign Out')),
            ),
          ],
        ),
      ),
    );
  }
}