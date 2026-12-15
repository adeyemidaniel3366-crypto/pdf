import 'dart:convert';

enum ConversionStatus {
  completed,
  failed,
  cancelled,
}

class ConversionRecord {
  final String id;
  final String filename;
  final String sourceFormat;
  final String outputFormat;
  final DateTime timestamp;
  final ConversionStatus status;
  final int fileSizeBytes;
  final int? outputSizeBytes;
  final String toolId;
  final String? errorMessage;
  final int fileCount;
  final String? outputFileName;
  final String? filePath;

  const ConversionRecord({
    required this.id,
    required this.filename,
    required this.sourceFormat,
    required this.outputFormat,
    required this.timestamp,
    required this.status,
    required this.fileSizeBytes,
    this.outputSizeBytes,
    required this.toolId,
    this.errorMessage,
    this.fileCount = 1,
    this.outputFileName,
    this.filePath,
  });

  String get sourceFileName => filename;

  String get formattedDate =>
      '${timestamp.year}-${timestamp.month.toString().padLeft(2, '0')}-${timestamp.day.toString().padLeft(2, '0')} ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filename': filename,
      'sourceFormat': sourceFormat,
      'outputFormat': outputFormat,
      'timestamp': timestamp.toIso8601String(),
      'status': status.name,
      'fileSizeBytes': fileSizeBytes,
      'outputSizeBytes': outputSizeBytes,
      'toolId': toolId,
      'errorMessage': errorMessage,
      'fileCount': fileCount,
      'outputFileName': outputFileName,
      'filePath': filePath,
    };
  }

  Map<String, dynamic> toJson() => toMap();

  factory ConversionRecord.fromMap(Map<String, dynamic> map) {
    return ConversionRecord(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      filename: map['filename'] as String? ?? (map['sourceFileName'] as String? ?? 'Untitled'),
      sourceFormat: map['sourceFormat'] as String? ?? 'FILE',
      outputFormat: map['outputFormat'] as String? ?? 'PDF',
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] is DateTime
              ? map['timestamp'] as DateTime
              : DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now())
          : DateTime.now(),
      status: ConversionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ConversionStatus.completed,
      ),
      fileSizeBytes: (map['fileSizeBytes'] as num?)?.toInt() ??
          (map['inputSizeBytes'] as num?)?.toInt() ??
          0,
      outputSizeBytes: (map['outputSizeBytes'] as num?)?.toInt(),
      toolId: map['toolId'] as String? ?? 'unknown',
      errorMessage: map['errorMessage'] as String?,
      fileCount: (map['fileCount'] as num?)?.toInt() ?? 1,
      outputFileName: map['outputFileName'] as String?,
      filePath: map['filePath'] as String?,
    );
  }

  String toJsonString() => jsonEncode(toMap());

  factory ConversionRecord.fromJson(dynamic source) {
    if (source is Map<String, dynamic>) {
      return ConversionRecord.fromMap(source);
    }
    return ConversionRecord.fromMap(jsonDecode(source.toString()) as Map<String, dynamic>);
  }
}
