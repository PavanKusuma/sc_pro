# Offline AI Summarizer — Flutter

A Flutter app that summarizes JSON data into a **3-sentence on-device summary**
using a compact language model. No internet connection is required after the
initial one-time model download. No API keys, no cloud.

---

## How it works

```
JSON input  →  flutter_gemma (MediaPipe LLM)  →  3-line summary
                  ↑
          runs 100% on device
```

1. The user selects a model and downloads it once (~135 MB – 500 MB).
2. The model file is stored in the app's local documents directory.
3. On subsequent launches the cached model is loaded directly — no download.
4. The user pastes JSON data; the model streams a 3-sentence summary.

---

## Supported models (no authentication required)

| Model | Size | Quality | Speed |
|---|---|---|---|
| **SmolLM2 135M** *(default)* | ~135 MB | Good for simple data | Very fast |
| **Gemma 3 270M** | ~300 MB | Better prose quality | Fast |
| **Gemma 3 1B** | ~500 MB | Best quality | Moderate |

All models are INT4 quantized `.task` files for the MediaPipe runtime.

---

## Tech stack

| Layer | Choice | Why |
|---|---|---|
| On-device LLM | [`flutter_gemma`](https://pub.dev/packages/flutter_gemma) v0.12.4 | Most mature Flutter LLM plugin; wraps MediaPipe GenAI (Android/iOS) and LiteRT-LM (desktop) |
| State management | `provider` | Lightweight, zero boilerplate for this scale |
| Persistence | `shared_preferences` | Persists model choice and download state |
| File paths | `path_provider` | Cross-platform app documents directory |

---

## Project structure

```
lib/
├── main.dart                   Entry point — initializes services, runs app
├── app.dart                    MaterialApp + root router
├── models/
│   └── model_config.dart       Model metadata (URLs, sizes, ModelType enum)
├── services/
│   ├── model_manager_service.dart  Download, cache, init lifecycle
│   └── summarizer_service.dart     Streaming chat inference via flutter_gemma
├── providers/
│   └── summarizer_provider.dart    UI state for streaming summary
├── screens/
│   ├── setup_screen.dart       Model selection + download progress
│   └── summarizer_screen.dart  JSON input + summary output
└── widgets/
    ├── model_selector_card.dart    Model picker UI
    ├── download_progress_widget.dart  Download / load progress
    └── summary_display_widget.dart    Streaming summary with blinking cursor
assets/
└── sample_data.json            Sample financial report JSON for testing
```

---

## Platform requirements

| Platform | Minimum version | Notes |
|---|---|---|
| Android | API 24 (Android 7.0) | MediaPipe LLM Inference API requirement |
| iOS | 16.0 | MediaPipe LLM Inference API requirement |

Hardware acceleration:
- **Android**: Qualcomm QNN / Google Tensor NPU via MediaPipe delegate (auto-detected)
- **iOS**: Metal GPU via Core ML (A11 Bionic and later)

---

## Getting started

```bash
# Install dependencies
flutter pub get

# Run on Android
flutter run -d android

# Run on iOS
flutter run -d ios
```

### First launch
1. Select a model (SmolLM2 135M recommended for quick testing).
2. Tap **Download & Set Up**.
3. Wait for the one-time download and initialization (~30 seconds on Wi-Fi).
4. Paste any JSON object and tap **Summarize**.

### Switching models
Tap **Change model** in the top-right corner of the summarizer screen. This
deletes the current model file and returns to the setup screen.

---

## Prompt design

The summarization prompt is engineered to produce clean 3-sentence output:

```
You are a concise analyst. Read the JSON data below and write a summary
in EXACTLY 3 sentences. Each sentence must be on its own line.
Do not use bullet points, headings, markdown, or any extra commentary.

JSON data:
{ ... }

Summary:
```

The trailing `Summary:` anchor steers the model to respond immediately without
preamble (e.g., "Here is a summary:…").

---

## Known limitations & notes

- **Context window**: Models in this size class typically support 2 048 – 8 192
  tokens. Very large JSON payloads (> ~4 KB) may be silently truncated.
  Summarize individual sections rather than entire datasets.
- **Model URLs**: The HuggingFace URLs in `model_config.dart` point to
  community INT4-quantized `.task` files. If a URL becomes stale, update
  `ModelConfig.downloadUrl` for the relevant model.
- **Desktop**: flutter_gemma uses a different backend on desktop
  (LiteRT-LM gRPC server). The `.task` format shown here is for
  Android/iOS. Desktop support requires `.litertlm` files and a separate
  initialization path — not yet wired in this project.
- **Token budget**: `maxTokens: 1024` covers both input and output. If your
  JSON is large, reduce it to `maxTokens: 512` and truncate the JSON input.
