import '../platform/platform_io.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ShareIntake {
  const ShareIntake({required this.files, this.toolId});

  final List<PlatformFile> files;
  final String? toolId;
}

class ShareIntakeService {
  ShareIntakeService._();

  static const MethodChannel _channel =
      MethodChannel('aeroconvert/share_intake');

  static void setOnFilesReceived(
    Future<void> Function(ShareIntake intake) onFilesReceived, {
    required void Function(String message) onError,
  }) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'sharedFilesReceived') {
        await _channel.invokeMethod<void>('acknowledgeSharedFiles');
        final intake = await _readPayload(call.arguments);
        if (intake != null) await onFilesReceived(intake);
      } else if (call.method == 'shareReceiveError') {
        onError(
            call.arguments?.toString() ?? 'Could not read the shared files.');
      }
    });
  }

  static Future<ShareIntake?> takePendingShare() async {
    if (kIsWeb) return null;
    final payload = await _channel.invokeMapMethod<String, Object?>(
      'takePendingShares',
    );
    return _readPayload(payload);
  }

  static Future<ShareIntake?> _readPayload(Object? value) async {
    if (value is! Map) return null;
    final sourceFiles = value['files'];
    if (sourceFiles is! List) return null;

    final files = <PlatformFile>[];
    for (final item in sourceFiles) {
      if (item is! Map) continue;
      final path = item['path']?.toString();
      final name = item['name']?.toString();
      if (path == null || name == null) continue;

      final bytes = await File(path).readAsBytes();
      await File(path).delete();
      files.add(PlatformFile(
        name: name,
        path: path,
        size: bytes.length,
        bytes: bytes,
      ));
    }
    return ShareIntake(
      files: files,
      toolId: value['toolId']?.toString(),
    );
  }
}
