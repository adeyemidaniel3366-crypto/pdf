import '../platform/platform_io.dart' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SafStorageService {
  static const MethodChannel _channel =
      MethodChannel('aeroconvert/storage_access');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static bool isTreeUri(String? value) =>
      isSupported && value != null && value.startsWith('content://');

  static Future<Map<String, String>?> getSelectedFolder() async {
    if (!isSupported) return null;
    final result =
        await _channel.invokeMapMethod<String, String>('getSelectedFolder');
    return result;
  }

  static Future<Map<String, String>?> pickFolder() async {
    if (!isSupported) return null;
    return _channel.invokeMapMethod<String, String>('pickFolder');
  }

  static Future<void> clearSelectedFolder() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('clearSelectedFolder');
  }

  static Future<void> saveFile({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('saveFile', {
      'bytes': bytes,
      'fileName': fileName,
    });
  }
}
