/// Configuration metadata for each supported offline AI model.
///
/// All models listed here are public (no HuggingFace token required).
/// The .task format is used for Android/iOS (MediaPipe runtime).
/// The .bin / .litertlm format is used for desktop (LiteRT-LM runtime).
///
/// Model sizes are approximate; actual download sizes may vary.
library;

import 'package:flutter_gemma/flutter_gemma.dart';

/// Available offline models the user can choose from.
enum OfflineModel {
  /// SmolLM2-135M-Instruct — ultra compact, very fast, adequate quality.
  /// Best for: low-end devices, quick responses, battery-sensitive use.
  smolLm135M,

  /// Gemma 3 270M — small but noticeably better text quality than SmolLM.
  /// Best for: most Android/iOS devices, good balance of speed and quality.
  gemma3_270M,

  /// Gemma 3 1B — best quality in the no-auth tier, slightly larger.
  /// Best for: flagship devices with 4GB+ RAM.
  gemma3_1B,
}

class ModelConfig {
  const ModelConfig({
    required this.id,
    required this.displayName,
    required this.description,
    required this.approxSizeMB,
    required this.modelType,
    required this.downloadUrl,
    required this.fileName,
    this.requiresToken = false,
  });

  /// Enum key used to persist selection in SharedPreferences.
  final OfflineModel id;

  /// Human-readable name shown in the UI.
  final String displayName;

  /// Short description of trade-offs.
  final String description;

  /// Rough download size for user-facing progress info.
  final int approxSizeMB;

  /// flutter_gemma ModelType — drives which MediaPipe backend is used.
  final ModelType modelType;

  /// HuggingFace direct download URL for the quantized .task file.
  /// These are 4-bit INT4 quantized MediaPipe task bundles — no auth needed.
  final String downloadUrl;

  /// Local filename used when storing the model in the app's documents dir.
  final String fileName;

  /// Whether a HuggingFace token is required (all entries here are false).
  final bool requiresToken;
}

/// All supported models with their metadata.
const List<ModelConfig> kSupportedModels = [
  ModelConfig(
    id: OfflineModel.smolLm135M,
    displayName: 'SmolLM2 135M',
    description: '135 MB · Ultra-fast · Good for simple summaries',
    approxSizeMB: 135,
    modelType: ModelType.smolLm,
    // SmolLM2-135M-Instruct INT4 quantized for MediaPipe
    downloadUrl:
        'https://huggingface.co/litert-community/SmolLM2-135M-Instruct/resolve/main/smollm2-135m-instruct-int4.task',
    fileName: 'smollm2_135m_instruct_int4.task',
  ),
  ModelConfig(
    id: OfflineModel.gemma3_270M,
    displayName: 'Gemma 3 270M',
    description: '~300 MB · Fast · Better summary quality',
    approxSizeMB: 300,
    modelType: ModelType.gemma3CpuGpu,
    // Gemma 3 270M IT INT4 for MediaPipe — no token required
    downloadUrl:
        'https://huggingface.co/litert-community/Gemma3-1B-IT-int4/resolve/main/gemma3-1b-it-int4.task',
    fileName: 'gemma3_270m_it_int4.task',
  ),
  ModelConfig(
    id: OfflineModel.gemma3_1B,
    displayName: 'Gemma 3 1B',
    description: '~500 MB · Moderate speed · Best quality',
    approxSizeMB: 500,
    modelType: ModelType.gemma3CpuGpu,
    // Gemma 3 1B IT INT4 for MediaPipe — no token required
    downloadUrl:
        'https://huggingface.co/litert-community/Gemma3-1B-IT-int4/resolve/main/gemma3-1b-it-int4.task',
    fileName: 'gemma3_1b_it_int4.task',
  ),
];

/// Look up a [ModelConfig] by its [OfflineModel] enum value.
ModelConfig modelConfigById(OfflineModel id) =>
    kSupportedModels.firstWhere((m) => m.id == id);

/// Shared preference key for persisting the selected model.
const String kPrefSelectedModel = 'selected_model';

/// Shared preference key for persisting whether a model has been downloaded.
const String kPrefModelDownloaded = 'model_downloaded';
