import 'dart:convert';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

const String _envOcrApiKey = String.fromEnvironment(
  'OCR_SPACE_API_KEY',
  defaultValue: 'helloworld',
);

String? _customOcrApiKey;
void setCustomOcrApiKey(String? key) {
  final trimmed = key?.trim();
  _customOcrApiKey = (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
}

String get _activeOcrApiKey => _customOcrApiKey ?? _envOcrApiKey;

// Web OCR implementation using OCR engine.
Future<String> runOcr(PlatformFile file, Uint8List bytes) async {
  if (bytes.isEmpty) return '';
  final base64Image = 'data:image/png;base64,${base64Encode(bytes)}';
  final response = await http.post(
    Uri.parse('https://api.ocr.space/parse/image'),
    headers: {
      'apikey': _activeOcrApiKey,
    },
    body: {
      'base64Image': base64Image,
      'language': 'eng',
      'isOverlayRequired': 'false',
      'scale': 'true',
      'OCREngine': '2',
    },
  ).timeout(const Duration(seconds: 15));

  if (response.statusCode == 429) {
    throw Exception('Cloud OCR rate limit reached. Please try again later or configure OCR_SPACE_API_KEY.');
  }
  if (response.statusCode != 200) {
    throw Exception('Cloud OCR request failed (HTTP ${response.statusCode}).');
  }

  final data = jsonDecode(response.body);
  if (data['IsErroredOnProcessing'] == true) {
    final err = data['ErrorMessage'];
    throw Exception('Cloud OCR error: ${err is List ? err.join(', ') : err}');
  }
  if (data['ParsedResults'] != null && (data['ParsedResults'] as List).isNotEmpty) {
    final parsedText = data['ParsedResults'][0]['ParsedText'] as String?;
    if (parsedText != null && parsedText.trim().isNotEmpty) {
      return parsedText.trim();
    }
  }
  return '';
}
