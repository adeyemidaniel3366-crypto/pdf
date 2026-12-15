import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _envOcrApiKey = String.fromEnvironment(
  'OCR_SPACE_API_KEY',
  defaultValue: '',
);

String? _customOcrApiKey;
SharedPreferences? _prefs;

Future<void> _initPrefs() async {
  _prefs ??= await SharedPreferences.getInstance();
  _customOcrApiKey = _prefs?.getString('customOcrApiKey');
}

void setCustomOcrApiKey(String? key) async {
  await _initPrefs();
  final trimmed = key?.trim();
  _customOcrApiKey = (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
  if (_customOcrApiKey == null) {
    await _prefs?.remove('customOcrApiKey');
  } else {
    await _prefs?.setString('customOcrApiKey', _customOcrApiKey!);
  }
}

String get _activeOcrApiKey {
  if (_customOcrApiKey != null && _customOcrApiKey!.isNotEmpty) {
    return _customOcrApiKey!;
  }
  if (_envOcrApiKey.isNotEmpty) {
    return _envOcrApiKey;
  }
  throw Exception('OCR API key not configured. Please set OCR_SPACE_API_KEY environment variable or configure a custom key in settings.');
}

// Hybrid implementation of OCR using local ML Kit with Cloud OCR fallback for high accuracy.
Future<String> runOcr(PlatformFile file, Uint8List bytes) async {
  String text = '';
  Object? localError;

  // 1. Try native Google ML Kit first on mobile
  if (!kIsWeb) {
    try {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      File? tempFile;
      try {
        String imagePath;
        if (file.path != null && file.path!.isNotEmpty && File(file.path!).existsSync()) {
          imagePath = file.path!;
        } else {
          final tempDir = await getTemporaryDirectory();
          tempFile = File('${tempDir.path}/ocr_temp_${DateTime.now().millisecondsSinceEpoch}.png');
          await tempFile.writeAsBytes(bytes);
          imagePath = tempFile.path;
        }
        final inputImage = InputImage.fromFilePath(imagePath);
        final result = await recognizer.processImage(inputImage);
        text = result.text.trim();
      } finally {
        recognizer.close();
        if (tempFile != null && tempFile.existsSync()) {
          try {
            await tempFile.delete();
          } catch (_) {}
        }
      }
    } catch (e) {
      localError = e;
    }
  }

  // 2. If ML Kit returns empty text or is unconfigured, fallback to OCR API engine
  if (text.isEmpty && bytes.isNotEmpty) {
    try {
      text = await _runCloudOcrFallback(bytes);
    } catch (e) {
      if (localError != null) {
        throw Exception('OCR failed locally ($localError) and on cloud ($e)');
      }
      rethrow;
    }
  }

  return text;
}

Future<String> _runCloudOcrFallback(Uint8List bytes) async {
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
