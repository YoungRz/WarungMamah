import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/language_provider.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('Pengaturan', 'Settings')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      themeProv.isDark
                          ? Icons.dark_mode
                          : Icons.light_mode_outlined,
                    ),
                    title: Text(lang.t('Mode Gelap', 'Dark Mode')),
                    subtitle: Text(
                      themeProv.isDark
                          ? lang.t('Aktif', 'Enabled')
                          : lang.t('Nonaktif', 'Disabled'),
                    ),
                    value: themeProv.isDark,
                    onChanged: (val) => themeProv.setDarkMode(val),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: Text(lang.t('Bahasa', 'Language')),
                    subtitle: Text(
                      lang.isIndonesian ? 'Bahasa Indonesia' : 'English',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: lang.toggleLanguage,
                      child: Text(lang.isIndonesian ? 'ID → EN' : 'EN → ID'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}