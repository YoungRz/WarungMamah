import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/language_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home_shell.dart' as home_shell;

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..cekSesi()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..muatTema()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()..muatBahasa()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();
    final langProv = context.watch<LanguageProvider>();

    return MaterialApp(
      title: 'WarungMamah',
      debugShowCheckedModeBanner: false,
      locale: langProv.locale,
      supportedLocales: const [
        Locale('id'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routes: {
        '/register': (_) => const RegisterScreen(),
      },
      themeMode: themeProv.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9C4A27),
          brightness: Brightness.light,
        ).copyWith(
          surface: const Color(0xFFFAF4EC),
          surfaceContainerLowest: const Color(0xFFFFFCF8),
          surfaceContainerLow: const Color(0xFFF6EFE6),
          surfaceContainer: const Color(0xFFF1E8DD),
          surfaceContainerHigh: const Color(0xFFEBE0D3),
          surfaceContainerHighest: const Color(0xFFE3D6C7),
          onSurface: const Color(0xFF2B211B),
          onSurfaceVariant: const Color(0xFF5C4D43),
        ),
        scaffoldBackgroundColor: const Color(0xFFFAF4EC),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD88A63),
          brightness: Brightness.dark,
        ).copyWith(
          surface: const Color(0xFF241E1B),
          surfaceContainerLowest: const Color(0xFF1D1715),
          surfaceContainerLow: const Color(0xFF2A231F),
          surfaceContainer: const Color(0xFF312824),
          surfaceContainerHigh: const Color(0xFF3A302B),
          surfaceContainerHighest: const Color(0xFF443832),
          onSurface: const Color(0xFFF2E9E1),
          onSurfaceVariant: const Color(0xFFCBBBA9),
        ),
        scaffoldBackgroundColor: const Color(0xFF241E1B),
      ),
      home: const Gate(),
    );
  }
}

class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.memeriksa) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.user == null) return const LoginScreen();
    return const home_shell.HomeShell();
  }
}