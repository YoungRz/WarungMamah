import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'menu_screen.dart';
import 'profile_screen.dart';

class _Tab {
  final String label;
  final IconData icon;
  final Widget page;
  const _Tab(this.label, this.icon, this.page);
}

class _Segera extends StatelessWidget {
  final String nama;
  const _Segera(this.nama);

  @override
  Widget build(BuildContext context) =>
      Center(child: Text('Halaman $nama segera dibuat'));
}

/// Bottom navigation yang beda per role. Ini yang dimaksud
/// "pembatasan tampilan berdasarkan role" di syarat tugas.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  List<_Tab> _tabs(String role) {
    const profil = _Tab('Profil', Icons.person, ProfileScreen());
    switch (role) {
      case 'pemilik':
        return const [
          _Tab('Laporan', Icons.bar_chart, _Segera('Laporan')),
          _Tab('Menu', Icons.restaurant_menu, MenuScreen()),
          _Tab('Pesanan', Icons.receipt_long, _Segera('Pesanan')),
          _Tab('Karyawan', Icons.badge, _Segera('Karyawan')),
          profil,
        ];
      case 'karyawan':
        return const [
          _Tab('Pesanan', Icons.receipt_long, _Segera('Pesanan Masuk')),
          _Tab('Menu', Icons.restaurant_menu, MenuScreen()),
          profil,
        ];
      default: // pembeli
        return const [
          _Tab('Menu', Icons.restaurant_menu, MenuScreen()),
          _Tab('Pesanan', Icons.receipt_long, _Segera('Pesanan Saya')),
          profil,
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    final tabs = _tabs(user.role);
    if (_i >= tabs.length) _i = 0;

    return Scaffold(
      appBar: AppBar(title: Text(tabs[_i].label)),
      body: IndexedStack(
        index: _i,
        children: tabs.map((t) => t.page).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: tabs
            .map((t) => NavigationDestination(icon: Icon(t.icon), label: t.label))
            .toList(),
      ),
    );
  }
}
