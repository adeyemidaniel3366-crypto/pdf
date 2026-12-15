import 'package:file_picker/file_picker.dart';
import '../services/conversion_service.dart';

enum BatchItemStatus {
  pending,
  converting,
  completed,
  failed,
  cancelled,
}

class BatchItem {
  final String id;
  final PlatformFile file;
  BatchItemStatus status;
  double progress;
  String? statusMessage;
  ConversionResult? result;
  String? errorMessage;

  BatchItem({
    required this.id,
    required this.file,
    this.status = BatchItemStatus.pending,
    this.progress = 0.0,
    this.statusMessage,
    this.result,
    this.errorMessage,
  });

  BatchItem copyWith({
    String? id,
    PlatformFile? file,
    BatchItemStatus? status,
    double? progress,
    String? statusMessage,
    ConversionResult? result,
    String? errorMessage,
  }) {
    return BatchItem(
      id: id ?? this.id,
      file: file ?? this.file,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      statusMessage: statusMessage ?? this.statusMessage,
      result: result ?? this.result,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
