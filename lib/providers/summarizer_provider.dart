/// SummarizerProvider bridges the SummarizerService with the UI.
///
/// Manages:
///   • The streaming summary text
///   • Whether inference is currently running
///   • Any error state during summarization
library;

import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../services/summarizer_service.dart';

enum SummaryState { idle, running, done, error }

class SummarizerProvider extends ChangeNotifier {
  SummarizerProvider(this._service);

  final SummarizerService _service;

  SummaryState _state = SummaryState.idle;
  SummaryState get state => _state;

  String _summary = '';
  String get summary => _summary;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// Parse [jsonText] and start streaming the summary.
  /// Returns false if [jsonText] is not valid JSON.
  Future<bool> summarize(String jsonText) async {
    // Validate JSON first
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map<String, dynamic>) {
        _errorMessage = 'JSON must be an object (map), not a list or primitive.';
        _setState(SummaryState.error);
        return false;
      }
      data = decoded;
    } catch (e) {
      _errorMessage = 'Invalid JSON: $e';
      _setState(SummaryState.error);
      return false;
    }

    _summary = '';
    _errorMessage = null;
    _setState(SummaryState.running);

    try {
      await for (final token in _service.summarize(data)) {
        _summary += token;
        notifyListeners();
      }
      _setState(SummaryState.done);
    } on SummarizerException catch (e) {
      _errorMessage = e.message;
      _setState(SummaryState.error);
    } catch (e) {
      _errorMessage = 'Unexpected error: $e';
      _setState(SummaryState.error);
      debugPrint('[SummarizerProvider] $e');
    }

    return _state == SummaryState.done;
  }

  void reset() {
    _summary = '';
    _errorMessage = null;
    _setState(SummaryState.idle);
  }

  void _setState(SummaryState s) {
    _state = s;
    notifyListeners();
  }
}
