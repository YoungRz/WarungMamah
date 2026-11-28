import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../core/language_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _lokasi = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String _gender = 'laki-laki';
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _nama.dispose();
    _lokasi.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    final lang = context.read<LanguageProvider>();
    if (!_form.currentState!.validate()) return;

    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      await context.read<AuthProvider>().register({
        'nama': _nama.text.trim(),
        'gender': _gender,
        'lokasi_sekitar': _lokasi.text.trim(),
        'email': _email.text.trim(),
        'password': _pass.text,
      });
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            lang.t(
              'Pendaftaran berhasil, silakan masuk.',
              'Registration successful, please sign in.',
            ),
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(pesanError(e))));
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dec(
    String label, {
    required IconData prefixIcon,
    Widget? suffixIcon,
    String? hintText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hintText,
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('Daftar Akun', 'Create Account')),
        actions: [
          IconButton(
            tooltip: themeProv.isDark
                ? lang.t('Mode Terang', 'Light Mode')
                : lang.t('Mode Gelap', 'Dark Mode'),
            onPressed: () => themeProv.setDarkMode(!themeProv.isDark),
            icon: Icon(
              themeProv.isDark ? Icons.light_mode : Icons.dark_mode,
            ),
          ),
          TextButton.icon(
            onPressed: lang.toggleLanguage,
            icon: const Icon(Icons.language),
            label: Text(lang.isIndonesian ? 'ID → EN' : 'EN → ID'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.restaurant,
                          size: 44,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'WarungMamah',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lang.t(
                        'Buat akun baru untuk mulai memesan atau mengelola warung.',
                        'Create a new account to start ordering or managing the warung.',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                          ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nama,
                      decoration: _dec(
                        lang.t('Nama Lengkap', 'Full Name'),
                        prefixIcon: Icons.person_outline,
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? lang.t(
                              'Nama minimal 2 huruf',
                              'Name must be at least 2 characters',
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _gender,
                      decoration: _dec(
                        lang.t('Jenis Kelamin', 'Gender'),
                        prefixIcon: Icons.wc_outlined,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'laki-laki',
                          child: Text(lang.t('Laki-laki', 'Male')),
                        ),
                        DropdownMenuItem(
                          value: 'perempuan',
                          child: Text(lang.t('Perempuan', 'Female')),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _gender = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _lokasi,
                      decoration: _dec(
                        lang.t('Lokasi Sekitar', 'Nearby Location'),
                        prefixIcon: Icons.location_on_outlined,
                        hintText: lang.t(
                          'Contoh: Beji, Depok',
                          'Example: Beji, Depok',
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? lang.t(
                              'Lokasi minimal 3 huruf',
                              'Location must be at least 3 characters',
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _dec(
                        lang.t('Alamat Email', 'Email Address'),
                        prefixIcon: Icons.email_outlined,
                      ),
                      validator: (v) => (v == null || !v.contains('@'))
                          ? lang.t(
                              'Alamat email tidak valid',
                              'Invalid email address',
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pass,
                      obscureText: _obscure,
                      decoration: _dec(
                        lang.t('Kata Sandi', 'Password'),
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6)
                          ? lang.t(
                              'Kata sandi minimal 6 karakter',
                              'Password must be at least 6 characters',
                            )
                          : null,
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _loading ? null : _daftar,
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(lang.t('Daftar', 'Sign Up')),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      child: Text(
                        lang.t(
                          'Sudah punya akun? Masuk di sini',
                          'Already have an account? Sign in',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}