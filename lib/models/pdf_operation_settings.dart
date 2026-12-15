import 'watermark_settings.dart';
import 'pdf_protection_settings.dart';

enum PdfToolType {
  merge,
  split,
  extract,
  rotate,
  deletePages,
  reorder,
  pageNumbers,
  watermark,
  protect,
  metadata,
  annotations,
  compress,
}

enum PdfOperationType {
  merge('Merge PDFs'),
  split('Split PDF'),
  extractPages('Extract Pages'),
  rotate('Rotate Pages'),
  deletePages('Delete Pages'),
  reorderPages('Reorder Pages'),
  addPageNumbers('Add Page Numbers'),
  addWatermark('Add Watermark'),
  passwordProtect('Password Protect'),
  metadata('Edit Metadata'),
  annotations('Add Annotations'),
  compress('Compress PDF');

  final String displayName;
  const PdfOperationType(this.displayName);
}

enum PageNumberPosition {
  bottomCenter,
  bottomRight,
  bottomLeft,
  topCenter,
  topRight,
}

class PdfMetadataSettings {
  final String title;
  final String author;
  final String subject;
  final String keywords;
  final String creator;

  const PdfMetadataSettings({
    this.title = '',
    this.author = '',
    this.subject = '',
    this.keywords = '',
    this.creator = 'AeroConvert',
  });

  PdfMetadataSettings copyWith({
    String? title,
    String? author,
    String? subject,
    String? keywords,
    String? creator,
  }) {
    return PdfMetadataSettings(
      title: title ?? this.title,
      author: author ?? this.author,
      subject: subject ?? this.subject,
      keywords: keywords ?? this.keywords,
      creator: creator ?? this.creator,
    );
  }
}

class PdfOperationSettings {
  final PdfToolType toolType;
  final String pageRanges; // e.g. "1-3, 5, 7-10"
  final int rotationAngle; // 90, 180, 270
  final List<int> selectedPages; // 0-indexed page numbers
  final PageNumberPosition pageNumberPosition;
  final String pageNumberFormat; // "{n}" or "Page {n} of {total}"
  final WatermarkSettings watermark;
  final PdfProtectionSettings protection;
  final PdfMetadataSettings metadata;
  final String annotationText;

  const PdfOperationSettings({
    this.toolType = PdfToolType.merge,
    this.pageRanges = '',
    this.rotationAngle = 90,
    this.selectedPages = const [],
    this.pageNumberPosition = PageNumberPosition.bottomCenter,
    this.pageNumberFormat = 'Page {n} of {total}',
    this.watermark = WatermarkSettings.disabled,
    this.protection = PdfProtectionSettings.disabled,
    this.metadata = const PdfMetadataSettings(),
    this.annotationText = '',
  });

  PdfOperationSettings copyWith({
    PdfToolType? toolType,
    String? pageRanges,
    int? rotationAngle,
    List<int>? selectedPages,
    PageNumberPosition? pageNumberPosition,
    String? pageNumberFormat,
    WatermarkSettings? watermark,
    PdfProtectionSettings? protection,
    PdfMetadataSettings? metadata,
    String? annotationText,
  }) {
    return PdfOperationSettings(
      toolType: toolType ?? this.toolType,
      pageRanges: pageRanges ?? this.pageRanges,
      rotationAngle: rotationAngle ?? this.rotationAngle,
      selectedPages: selectedPages ?? this.selectedPages,
      pageNumberPosition: pageNumberPosition ?? this.pageNumberPosition,
      pageNumberFormat: pageNumberFormat ?? this.pageNumberFormat,
      watermark: watermark ?? this.watermark,
      protection: protection ?? this.protection,
      metadata: metadata ?? this.metadata,
      annotationText: annotationText ?? this.annotationText,
    );
  }
}
