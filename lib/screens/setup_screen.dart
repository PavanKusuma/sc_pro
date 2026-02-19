/// SetupScreen — shown when no model is loaded yet.
///
/// Lets the user:
///   1. Choose which offline model to download (SmolLM / Gemma 3 270M / 1B)
///   2. See download + load progress
///   3. Navigate to the summarizer once ready
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/model_config.dart';
import '../services/model_manager_service.dart';
import '../widgets/download_progress_widget.dart';
import '../widgets/model_selector_card.dart';
import 'summarizer_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  OfflineModel _selectedModel = OfflineModel.smolLm135M;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final manager = context.watch<ModelManagerService>();

    // Auto-navigate once the model is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (manager.state == ModelState.ready && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SummarizerScreen()),
        );
      }
    });

    final isActive = manager.state == ModelState.downloading ||
        manager.state == ModelState.loading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.psychology_outlined,
                      color: colorScheme.onPrimaryContainer,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Offline AI Summarizer',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'On-device · No cloud · No API key',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ── How it works ──────────────────────────────────────────────
              _InfoBanner(colorScheme: colorScheme, theme: theme),

              const SizedBox(height: 24),

              // ── Model selection ───────────────────────────────────────────
              AbsorbPointer(
                absorbing: isActive,
                child: Opacity(
                  opacity: isActive ? 0.5 : 1.0,
                  child: ModelSelectorCard(
                    selectedModel: _selectedModel,
                    onChanged: (m) => setState(() => _selectedModel = m),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Progress (shown during download/load) ─────────────────────
              if (isActive || manager.state == ModelState.error)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: DownloadProgressWidget(
                    state: manager.state,
                    config: manager.activeConfig ??
                        modelConfigById(_selectedModel),
                    progress: manager.downloadProgress,
                    errorMessage: manager.errorMessage,
                    onRetry: () => _start(context),
                  ),
                ),

              // ── CTA button ────────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: isActive ? null : () => _start(context),
                  icon: isActive
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(
                    isActive ? 'Setting up…' : 'Download & Set Up',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Storage note ──────────────────────────────────────────────
              Center(
                child: Text(
                  'The model is downloaded once (~${modelConfigById(_selectedModel).approxSizeMB} MB)\nand stored locally for all future sessions.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _start(BuildContext context) {
    final manager = context.read<ModelManagerService>();
    final config = modelConfigById(_selectedModel);
    manager.downloadAndLoad(config);
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.colorScheme,
    required this.theme,
  });

  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withOpacity(0.4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How it works',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 10),
          ...[
            ('1.', 'Download a compact language model once (no account needed)'),
            ('2.', 'Paste your JSON data into the app'),
            ('3.', 'The model runs fully on-device and returns a 3-line summary'),
          ].map(
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      row.$1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      row.$2,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
