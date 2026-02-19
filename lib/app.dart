import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/summarizer_provider.dart';
import 'screens/setup_screen.dart';
import 'screens/summarizer_screen.dart';
import 'services/model_manager_service.dart';
import 'services/summarizer_service.dart';

class OfflineAiSummarizerApp extends StatelessWidget {
  const OfflineAiSummarizerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ModelManagerService is provided by main.dart (already initialized).
        // We only add SummarizerProvider here since it depends on the service.
        ChangeNotifierProvider<SummarizerProvider>(
          create: (_) => SummarizerProvider(SummarizerService()),
        ),
      ],
      child: MaterialApp(
        title: 'Offline AI Summarizer',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        // The home widget decides which screen to show based on model state.
        home: const _AppRouter(),
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final base = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6750A4),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      fontFamily: 'Roboto',
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

/// Decides whether to show [SetupScreen] or [SummarizerScreen]
/// based on the current [ModelManagerService] state.
class _AppRouter extends StatelessWidget {
  const _AppRouter();

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<ModelManagerService>();

    return switch (manager.state) {
      ModelState.ready => const SummarizerScreen(),
      _ => const SetupScreen(),
    };
  }
}
