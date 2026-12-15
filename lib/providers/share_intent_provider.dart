import 'dart:collection';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/convert_tool.dart';

typedef ShareConversionSelection = ({
  List<PlatformFile> files,
  ConvertTool tool,
  String? preferredFormat,
});

class ShareIntentProvider extends ChangeNotifier {
  static const String _storageKey = 'aeroconvert_pending_share_queue';

  final Queue<ShareConversionSelection> _queue = Queue();
  SharedPreferences? _prefs;
  late final Future<void> _initialization;

  ShareIntentProvider() {
    _initialization = _restoreQueue();
  }

  Future<void> ensureInitialized() => _initialization;
  bool get hasPending => _queue.isNotEmpty;
  int get pendingCount => _queue.length;

  Future<void> _restoreQueue() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final rawList = _prefs?.getStringList(_storageKey) ?? const [];
      for (final raw in rawList) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final toolId = decoded['toolId'] as String?;
        final preferredFormat = decoded['preferredFormat'] as String?;
        final fileMaps = (decoded['files'] as List?) ?? const [];
        ConvertTool? matchedTool;
        for (final t in ConvertTool.all) {
          if (t.id == toolId) {
            matchedTool = t;
            break;
          }
        }
        if (matchedTool == null || fileMaps.isEmpty) continue;
        final files = fileMaps.map((entry) {
          final map = entry as Map<String, dynamic>;
          return PlatformFile(
            name: map['name'] as String? ?? 'shared_file',
            size: map['size'] as int? ?? 0,
            path: map['path'] as String?,
          );
        }).toList();
        if (files.isNotEmpty) {
          _queue.add((
            files: files,
            tool: matchedTool,
            preferredFormat: preferredFormat,
          ));
        }
      }
      if (_queue.isNotEmpty) {
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error restoring pending share queue: $e');
    }
  }

  Future<void> _persistQueue() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final encoded = _queue.map((item) {
        return jsonEncode({
          'toolId': item.tool.id,
          'preferredFormat': item.preferredFormat,
          'files': item.files
              .map((f) => {
                    'name': f.name,
                    'size': f.size,
                    'path': f.path,
                  })
              .toList(),
        });
      }).toList();
      if (encoded.isEmpty) {
        await _prefs?.remove(_storageKey);
      } else {
        await _prefs?.setStringList(_storageKey, encoded);
      }
    } catch (e) {
      debugPrint('Error persisting share queue: $e');
    }
  }

  void selectConversion({
    required List<PlatformFile> files,
    required ConvertTool tool,
    String? preferredFormat,
  }) {
    if (files.isEmpty) return;
    _queue.add((
      files: files,
      tool: tool,
      preferredFormat: preferredFormat,
    ));
    _persistQueue();
    notifyListeners();
  }

  ShareConversionSelection? takeSelection() {
    if (_queue.isEmpty) return null;
    final next = _queue.removeFirst();
    _persistQueue();
    return next;
  }
}
