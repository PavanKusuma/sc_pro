/// Entry point for the Offline AI Summarizer app.
///
/// Architecture overview:
///   • flutter_gemma (v0.12.4) — on-device LLM inference via MediaPipe GenAI.
///   • SmolLM2 135M or Gemma 3 270M/1B — no HuggingFace token needed.
///   • provider — lightweight state management.
///   • ModelManagerService — handles model download, caching, and init.
///   • SummarizerService — wraps the flutter_gemma chat API for summarization.
///   • SummarizerProvider — wires streaming tokens to the UI.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/model_manager_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load SharedPreferences once; pass to ModelManagerService so it can
  // persist model selection and download state across launches.
  final prefs = await SharedPreferences.getInstance();
  final modelManager = ModelManagerService(prefs);

  // Attempt to reload the previously downloaded model (no-op if not found).
  await modelManager.init();

  runApp(
    // ModelManagerService is provided at the root so every widget can access it.
    ChangeNotifierProvider<ModelManagerService>.value(
      value: modelManager,
      child: const OfflineAiSummarizerApp(),
    ),
  );
}
