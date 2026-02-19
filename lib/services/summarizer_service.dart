/// SummarizerService wraps flutter_gemma's chat API to produce streaming
/// 3-line summaries from arbitrary JSON data.
///
/// Design notes:
///   • Uses the Chat API (stateless single-turn) rather than multi-turn,
///     since summarization doesn't require conversation history.
///   • Streams tokens for a responsive UX; caller can collect into a String
///     or display progressively.
///   • The prompt is carefully engineered to force exactly 3 sentences and
///     avoid markdown formatting or bullet points.
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

class SummarizerService {
  /// Summarize [jsonData] and stream the response token by token.
  ///
  /// The model must already be loaded via [ModelManagerService] before calling.
  /// Throws a [SummarizerException] on failure.
  Stream<String> summarize(Map<String, dynamic> jsonData) async* {
    final prompt = _buildPrompt(jsonData);

    try {
      // Obtain a single-use chat session from the active model.
      // We use the shared FlutterGemmaPlugin instance that was initialized
      // by ModelManagerService.init().
      final chat = await FlutterGemmaPlugin.instance.getChatSession();

      // Send the user message.
      chat.addQueryChunk(InferenceMessage.human(prompt));

      // Stream tokens as they are generated.
      await for (final token in chat.generateChatResponseAsync()) {
        if (token.isNotEmpty) yield token;
      }
    } catch (e) {
      debugPrint('[Summarizer] Error: $e');
      throw SummarizerException('Summarization failed: $e');
    }
  }

  /// Alternative non-streaming variant — returns the full summary at once.
  Future<String> summarizeOnce(Map<String, dynamic> jsonData) async {
    final buffer = StringBuffer();
    await for (final token in summarize(jsonData)) {
      buffer.write(token);
    }
    return buffer.toString().trim();
  }

  // ── Prompt engineering ───────────────────────────────────────────────────────

  String _buildPrompt(Map<String, dynamic> data) {
    final prettyJson = const JsonEncoder.withIndent('  ').convert(data);

    // The prompt:
    //  1. Assigns a clear role (concise analyst).
    //  2. Gives a hard constraint (exactly 3 sentences, plain prose).
    //  3. Provides the JSON inline.
    //  4. Ends with a leading phrase to steer the model into the answer
    //     immediately — avoiding preamble like "Here is a summary:".
    return '''You are a concise analyst. Read the JSON data below and write a summary in EXACTLY 3 sentences. Each sentence must be on its own line. Do not use bullet points, headings, markdown, or any extra commentary. Only output the 3 sentences.

JSON data:
$prettyJson

Summary:
''';
  }
}

class SummarizerException implements Exception {
  const SummarizerException(this.message);
  final String message;

  @override
  String toString() => message;
}
