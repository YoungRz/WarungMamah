import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/language_provider.dart';
import '../providers/auth_provider.dart';
import '../widget/profile_avatar_icon.dart';
import 'menu_screen.dart';
import 'pemilik/statistik_screen.dart';
import 'pesanan_karyawan_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _openScreen(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final auth = context.watch<AuthProvider>();

    final pages = <Widget>[
      const MenuScreen(),
      const PesananKaryawanScreen(),
      const StatistikScreen(),
    ];

    final titles = <String>[
      lang.t('Menu', 'Menu'),
      lang.t('Pesanan', 'Orders'),
      lang.t('Statistik', 'Stats'),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: ProfileAvatarIcon(
          fotoUrl: auth.user?.fotoUrl,
          onTap: () => _openScreen(const ProfileScreen()),
        ),
        title: Text(titles[_index]),
        actions: [
          IconButton(
            tooltip: lang.t('Pengaturan', 'Settings'),
            icon: const Icon(Icons.settings),
            onPressed: () => _openScreen(const SettingsScreen()),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu_outlined),
            selectedIcon: const Icon(Icons.restaurant_menu),
            label: lang.t('Menu', 'Menu'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: lang.t('Pesanan', 'Orders'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: lang.t('Statistik', 'Stats'),
          ),
        ],
      ),
    );
  }
}