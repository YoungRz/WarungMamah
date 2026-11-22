import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../providers/auth_provider.dart';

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
          const SnackBar(content: Text('Registrasi berhasil, silakan login')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(pesanError(e))));
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _dec(String label) =>
      InputDecoration(labelText: label, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nama,
                decoration: _dec('Nama'),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Nama minimal 2 karakter'
                    : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _gender,
                decoration: _dec('Gender'),
                items: const [
                  DropdownMenuItem(value: 'laki-laki', child: Text('Laki-laki')),
                  DropdownMenuItem(value: 'perempuan', child: Text('Perempuan')),
                ],
                onChanged: (v) => setState(() => _gender = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lokasi,
                decoration: _dec('Lokasi sekitar'),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Lokasi minimal 3 karakter'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: _dec('Email'),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass,
                obscureText: true,
                decoration: _dec('Password'),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Password minimal 6 karakter'
                    : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _loading ? null : _daftar,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Daftar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
