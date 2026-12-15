import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/conversion_record.dart';

class HistoryProvider extends ChangeNotifier {
  SharedPreferences? _prefs;
  bool _initialized = false;
  List<ConversionRecord> _records = [];
  late final Future<void> _initialization;
  Timer? _saveDebounceTimer;

  static const String _key = 'aeroconvert_history_records';

  HistoryProvider() {
    _initialization = _init();
  }

  Future<void> ensureInitialized() => _initialization;
  bool get isInitialized => _initialized;
  List<ConversionRecord> get records => List.unmodifiable(_records);

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _loadHistory();
    } catch (e) {
      debugPrint('Error initializing HistoryProvider: $e');
      _records = [];
    }
    _initialized = true;
    notifyListeners();
  }

  void _loadHistory() {
    try {
      final jsonList = _prefs?.getStringList(_key) ?? [];
      _records = jsonList
          .map((jsonStr) => ConversionRecord.fromJson(jsonStr))
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (e) {
      debugPrint('Error loading conversion history: $e');
      _records = [];
    }
  }

  Future<void> addRecordItem(ConversionRecord record) async {
    await _initialization;
    _records.insert(0, record);
    // Keep last 100 entries for lightweight storage
    if (_records.length > 100) {
      _records = _records.sublist(0, 100);
    }
    _scheduleSave();
    notifyListeners();
  }

  Future<void> addRecordsBatch(List<ConversionRecord> records) async {
    if (records.isEmpty) return;
    await _initialization;
    _records.insertAll(0, records);
    if (_records.length > 100) {
      _records = _records.sublist(0, 100);
    }
    await _save();
    notifyListeners();
  }

  Future<void> addRecord({
    required String toolId,
    required String sourceFileName,
    required String sourceFormat,
    required String outputFormat,
    required int inputSizeBytes,
    int? outputSizeBytes,
    String? outputFileName,
    String? filePath,
    ConversionStatus status = ConversionStatus.completed,
    String? errorMessage,
  }) async {
    final record = ConversionRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      filename: sourceFileName,
      sourceFormat: sourceFormat,
      outputFormat: outputFormat,
      timestamp: DateTime.now(),
      status: status,
      fileSizeBytes: inputSizeBytes,
      outputSizeBytes: outputSizeBytes,
      toolId: toolId,
      errorMessage: errorMessage,
      outputFileName: outputFileName,
      filePath: filePath,
    );
    await addRecordItem(record);
  }

  Future<void> deleteRecord(String id) async {
    await _initialization;
    _records.removeWhere((r) => r.id == id);
    _scheduleSave();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await _initialization;
    _saveDebounceTimer?.cancel();
    _records.clear();
    await _prefs?.remove(_key);
    notifyListeners();
  }

  void _scheduleSave() {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      _save();
    });
  }

  Future<void> flushSaves() async {
    _saveDebounceTimer?.cancel();
    await _save();
  }

  Future<void> _save() async {
    final list = _records.map((r) => r.toJsonString()).toList();
    await _prefs?.setStringList(_key, list);
  }

  @override
  void dispose() {
    _saveDebounceTimer?.cancel();
    super.dispose();
  }

  String exportHistoryJson() {
    return jsonEncode(_records.map((r) => r.toMap()).toList());
  }

  Future<void> importHistoryJson(String source) async {
    await _initialization;
    final decoded = jsonDecode(source);
    if (decoded is! List) {
      throw const FormatException('The history backup is not a JSON list.');
    }

    final imported = decoded
        .whereType<Map>()
        .map((map) => ConversionRecord.fromMap(
              map.cast<String, dynamic>(),
            ))
        .toList();
    if (imported.isEmpty) return;

    final byId = <String, ConversionRecord>{};
    for (final record in [...imported, ..._records]) {
      byId[record.id] = record;
    }
    _records = byId.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (_records.length > 100) {
      _records = _records.sublist(0, 100);
    }
    await _save();
    notifyListeners();
  }
}
