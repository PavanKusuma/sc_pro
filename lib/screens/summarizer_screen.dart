/// SummarizerScreen — the main screen shown after the model is loaded.
///
/// Features:
///   • Multiline JSON text field with validation
///   • "Load sample JSON" to quickly test
///   • Streaming summary display with blinking cursor
///   • Copy-to-clipboard on completion
///   • "Change model" option in the app bar
library;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';

import '../providers/summarizer_provider.dart';
import '../services/model_manager_service.dart';
import '../widgets/summary_display_widget.dart';
import 'setup_screen.dart';

class SummarizerScreen extends StatefulWidget {
  const SummarizerScreen({super.key});

  @override
  State<SummarizerScreen> createState() => _SummarizerScreenState();
}

class _SummarizerScreenState extends State<SummarizerScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final manager = context.watch<ModelManagerService>();
    final summarizer = context.watch<SummarizerProvider>();

    final isRunning = summarizer.state == SummaryState.running;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Offline AI Summarizer',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (manager.activeConfig != null)
              Text(
                manager.activeConfig!.displayName,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          // Model chip — tap to go back to setup and switch model
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(Icons.memory, size: 16),
              label: const Text('Change model'),
              onPressed: isRunning
                  ? null
                  : () async {
                      final confirmed = await _confirmChangeModel(context);
                      if (confirmed && context.mounted) {
                        await context.read<ModelManagerService>().resetModel();
                        if (context.mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const SetupScreen(),
                            ),
                          );
                        }
                      }
                    },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Section label ───────────────────────────────────────────
                _SectionLabel(
                  label: 'JSON Input',
                  trailing: TextButton.icon(
                    onPressed: isRunning ? null : _loadSampleJson,
                    icon: const Icon(Icons.data_object, size: 16),
                    label: const Text('Load sample'),
                  ),
                ),

                const SizedBox(height: 8),

                // ── JSON text field ─────────────────────────────────────────
                TextFormField(
                  controller: _controller,
                  maxLines: 12,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: '{\n  "section": "Q3 Results",\n  ...\n}',
                    hintStyle: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant.withOpacity(0.5),
                    ),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: colorScheme.outlineVariant,
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: colorScheme.error),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter JSON data to summarize.';
                    }
                    try {
                      final decoded = jsonDecode(value);
                      if (decoded is! Map) {
                        return 'JSON must be an object (map), not a list or primitive.';
                      }
                    } catch (_) {
                      return 'Invalid JSON. Please check the format.';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ── Summarize button ────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: isRunning ? null : _onSummarize,
                    icon: isRunning
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      isRunning ? 'Summarizing…' : 'Summarize',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ── Summary output ──────────────────────────────────────────
                _SectionLabel(
                  label: 'Summary',
                  trailing: summarizer.state == SummaryState.done
                      ? TextButton.icon(
                          onPressed: () {
                            summarizer.reset();
                            _controller.clear();
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Clear'),
                        )
                      : null,
                ),

                const SizedBox(height: 8),

                SummaryDisplayWidget(
                  state: summarizer.state,
                  summary: summarizer.summary,
                  errorMessage: summarizer.errorMessage,
                ),

                const SizedBox(height: 32),

                // ── Tip ─────────────────────────────────────────────────────
                _TipCard(theme: theme, colorScheme: colorScheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onSummarize() {
    if (!_formKey.currentState!.validate()) return;

    final jsonText = _controller.text.trim();
    context.read<SummarizerProvider>().summarize(jsonText);

    // Scroll down after a short delay so summary becomes visible.
    Future.delayed(const Duration(milliseconds: 400), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadSampleJson() async {
    try {
      final raw = await rootBundle.loadString('assets/sample_data.json');
      // Pretty-print it so it reads nicely in the text field.
      final prettyJson =
          const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
      _controller.text = prettyJson;
      context.read<SummarizerProvider>().reset();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load sample: $e')),
        );
      }
    }
  }

  Future<bool> _confirmChangeModel(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change model?'),
        content: const Text(
          'This will delete the current model file from your device. '
          'You will need to download a model again before summarizing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.theme, required this.colorScheme});

  final ThemeData theme;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 18,
            color: colorScheme.tertiary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tip: The model produces best results with structured JSON (objects with named fields). '
              'Large JSON objects (>5 KB) may be truncated by the model\'s context window.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
