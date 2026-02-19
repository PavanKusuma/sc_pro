/// ModelManagerService handles the full lifecycle of the on-device LLM:
///   1. Selecting which model to use
///   2. Downloading (once) and caching locally
///   3. Initializing the flutter_gemma runtime
///   4. Exposing download progress for UI
///
/// The model is stored in the app's documents directory so it persists
/// between app restarts. We skip the download if the file is already present.
library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/model_config.dart';

enum ModelState {
  /// No model selected yet.
  uninitialized,

  /// Model is being downloaded.
  downloading,

  /// Model is downloaded and the runtime is being loaded.
  loading,

  /// Model is ready for inference.
  ready,

  /// An error occurred.
  error,
}

class ModelManagerService extends ChangeNotifier {
  ModelManagerService(this._prefs);

  final SharedPreferences _prefs;

  ModelState _state = ModelState.uninitialized;
  ModelState get state => _state;

  ModelConfig? _activeConfig;
  ModelConfig? get activeConfig => _activeConfig;

  double _downloadProgress = 0.0;
  double get downloadProgress => _downloadProgress;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ── Initialization ──────────────────────────────────────────────────────────

  /// Call once at startup to restore the previous model selection.
  Future<void> init() async {
    final savedModelName = _prefs.getString(kPrefSelectedModel);
    if (savedModelName == null) return;

    final modelId = OfflineModel.values.asNameMap()[savedModelName];
    if (modelId == null) return;

    final config = modelConfigById(modelId);
    final alreadyDownloaded = _prefs.getBool(kPrefModelDownloaded) ?? false;

    if (alreadyDownloaded && await _modelFileExists(config)) {
      await _loadModel(config);
    } else {
      // File missing even though prefs said it was downloaded — clear pref.
      await _prefs.remove(kPrefModelDownloaded);
    }
  }

  // ── Public API ───────────────────────────────────────────────────────────────

  /// Download (if needed) and load the given model into the flutter_gemma
  /// runtime. Safe to call even if the file already exists locally.
  Future<void> downloadAndLoad(ModelConfig config) async {
    _errorMessage = null;

    final fileExists = await _modelFileExists(config);

    if (!fileExists) {
      await _downloadModel(config);
      if (_state == ModelState.error) return;
    }

    await _loadModel(config);
  }

  /// Reset to uninitialized state, removing the local model file if present.
  Future<void> resetModel() async {
    if (_activeConfig != null) {
      final file = await _modelFilePath(_activeConfig!);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    await _prefs.remove(kPrefSelectedModel);
    await _prefs.remove(kPrefModelDownloaded);

    _activeConfig = null;
    _downloadProgress = 0.0;
    _errorMessage = null;
    _setState(ModelState.uninitialized);
  }

  // ── Private helpers ──────────────────────────────────────────────────────────

  Future<void> _downloadModel(ModelConfig config) async {
    _setState(ModelState.downloading);
    _downloadProgress = 0.0;
    notifyListeners();

    try {
      final filePath = (await _modelFilePath(config)).path;

      // flutter_gemma builder pattern: installModel → fromNetwork → install
      // withProgress callback receives a value from 0.0 to 1.0.
      await FlutterGemmaPlugin.instance
          .installModel(modelType: config.modelType)
          .fromNetwork(config.downloadUrl)
          .withProgress((progress) {
            _downloadProgress = progress.clamp(0.0, 1.0);
            notifyListeners();
          })
          .toPath(filePath)
          .install();

      await _prefs.setBool(kPrefModelDownloaded, true);
      await _prefs.setString(kPrefSelectedModel, config.id.name);
    } catch (e) {
      _errorMessage = 'Download failed: $e';
      _setState(ModelState.error);
      debugPrint('[ModelManager] Download error: $e');
    }
  }

  Future<void> _loadModel(ModelConfig config) async {
    _setState(ModelState.loading);

    try {
      final filePath = (await _modelFilePath(config)).path;

      // Initialize the flutter_gemma plugin with the model path.
      // maxTokens covers both input + output — 1024 is safe for JSON summaries.
      await FlutterGemmaPlugin.instance.init(
        modelPath: filePath,
        maxTokens: 1024,
        temperature: 0.7,
        topK: 40,
        randomSeed: 42,
      );

      _activeConfig = config;
      await _prefs.setString(kPrefSelectedModel, config.id.name);
      _setState(ModelState.ready);
    } catch (e) {
      _errorMessage = 'Failed to load model: $e';
      _setState(ModelState.error);
      debugPrint('[ModelManager] Load error: $e');
    }
  }

  Future<bool> _modelFileExists(ModelConfig config) async {
    final file = await _modelFilePath(config);
    return file.existsSync();
  }

  Future<File> _modelFilePath(ModelConfig config) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/${config.fileName}');
  }

  void _setState(ModelState newState) {
    _state = newState;
    notifyListeners();
  }
}
