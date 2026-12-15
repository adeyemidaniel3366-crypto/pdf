import 'dart:ui' show Offset, Size, Rect;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sfpdf;
import '../models/pdf_operation_settings.dart';
import '../models/watermark_settings.dart';
import '../models/pdf_protection_settings.dart';
import 'conversion_service.dart';

class _PdfOpArgs {
  final Uint8List bytes;
  final PdfOperationSettings settings;
  const _PdfOpArgs(this.bytes, this.settings);
}

Uint8List _mergePdfsIsolate(List<Uint8List> pdfsBytes) {
  final merged = sfpdf.PdfDocument();
  try {
    for (final bytes in pdfsBytes) {
      final src = sfpdf.PdfDocument(inputBytes: bytes);
      for (int p = 0; p < src.pages.count; p++) {
        final srcPage = src.pages[p];
        final template = srcPage.createTemplate();
        final destPage = merged.pages.add();
        destPage.graphics.drawPdfTemplate(
          template,
          const Offset(0, 0),
          Size(srcPage.size.width, srcPage.size.height),
        );
      }
      src.dispose();
    }
    return Uint8List.fromList(merged.saveSync());
  } finally {
    merged.dispose();
  }
}

Uint8List _splitPdfIsolate(_PdfOpArgs args) {
  final src = sfpdf.PdfDocument(inputBytes: args.bytes);
  final total = src.pages.count;
  final rangeExpr = args.settings.pageRanges.trim().isNotEmpty
      ? args.settings.pageRanges.trim()
      : '1-${total > 0 ? total : 1}';
  final ranges = PdfManipulationService._parsePageRanges(rangeExpr, total);
  if (ranges.isEmpty) {
    src.dispose();
    throw Exception('Invalid page range "$rangeExpr". Document has $total page(s).');
  }

  final outDoc = sfpdf.PdfDocument();
  try {
    final pageIndices = ranges.expand((r) => r).toSet().toList()..sort();
    for (final p in pageIndices) {
      if (p >= 0 && p < total) {
        final srcPage = src.pages[p];
        final template = srcPage.createTemplate();
        final destPage = outDoc.pages.add();
        destPage.graphics.drawPdfTemplate(
          template,
          const Offset(0, 0),
          Size(srcPage.size.width, srcPage.size.height),
        );
      }
    }
    if (outDoc.pages.count == 0) {
      throw Exception('No valid pages matched range "$rangeExpr".');
    }
    return Uint8List.fromList(outDoc.saveSync());
  } finally {
    outDoc.dispose();
    src.dispose();
  }
}

Uint8List _extractPagesIsolate(_PdfOpArgs args) {
  final src = sfpdf.PdfDocument(inputBytes: args.bytes);
  final total = src.pages.count;
  final outDoc = sfpdf.PdfDocument();

  final pagesToExtract = args.settings.selectedPages.isNotEmpty
      ? args.settings.selectedPages
      : PdfManipulationService._parseCommaIndices(args.settings.pageRanges, total);

  try {
    for (final p in pagesToExtract) {
      if (p >= 0 && p < total) {
        final srcPage = src.pages[p];
        final template = srcPage.createTemplate();
        final destPage = outDoc.pages.add();
        destPage.graphics.drawPdfTemplate(
          template,
          const Offset(0, 0),
          Size(srcPage.size.width, srcPage.size.height),
        );
      }
    }
    if (outDoc.pages.count == 0) {
      throw Exception('No valid pages selected to extract (document has $total pages).');
    }
    return Uint8List.fromList(outDoc.saveSync());
  } finally {
    outDoc.dispose();
    src.dispose();
  }
}

Uint8List _rotatePagesIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  final sfAngle = switch (args.settings.rotationAngle) {
    90 => sfpdf.PdfPageRotateAngle.rotateAngle90,
    180 => sfpdf.PdfPageRotateAngle.rotateAngle180,
    270 => sfpdf.PdfPageRotateAngle.rotateAngle270,
    _ => sfpdf.PdfPageRotateAngle.rotateAngle0,
  };
  try {
    for (int i = 0; i < doc.pages.count; i++) {
      doc.pages[i].rotation = sfAngle;
    }
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _deletePagesIsolate(_PdfOpArgs args) {
  final src = sfpdf.PdfDocument(inputBytes: args.bytes);
  final total = src.pages.count;
  final deleteIndices = (args.settings.selectedPages.isNotEmpty
          ? args.settings.selectedPages
          : PdfManipulationService._parseCommaIndices(args.settings.pageRanges, total))
      .toSet();
  if (deleteIndices.isEmpty) {
    src.dispose();
    throw Exception('No valid page numbers specified to delete (document has $total pages).');
  }
  final outDoc = sfpdf.PdfDocument();
  try {
    for (int i = 0; i < total; i++) {
      if (!deleteIndices.contains(i)) {
        final srcPage = src.pages[i];
        final template = srcPage.createTemplate();
        final destPage = outDoc.pages.add();
        destPage.graphics.drawPdfTemplate(
          template,
          const Offset(0, 0),
          Size(srcPage.size.width, srcPage.size.height),
        );
      }
    }
    if (outDoc.pages.count == 0) {
      throw Exception('Cannot delete all pages from the PDF.');
    }
    return Uint8List.fromList(outDoc.saveSync());
  } finally {
    outDoc.dispose();
    src.dispose();
  }
}

Uint8List _reorderPagesIsolate(_PdfOpArgs args) {
  final src = sfpdf.PdfDocument(inputBytes: args.bytes);
  final total = src.pages.count;
  final orderedPages = args.settings.selectedPages.isNotEmpty
      ? args.settings.selectedPages
      : PdfManipulationService._parseCommaIndices(args.settings.pageRanges, total);
  final outDoc = sfpdf.PdfDocument();
  try {
    for (final p in orderedPages) {
      if (p >= 0 && p < total) {
        final srcPage = src.pages[p];
        final template = srcPage.createTemplate();
        final destPage = outDoc.pages.add();
        destPage.graphics.drawPdfTemplate(
          template,
          const Offset(0, 0),
          Size(srcPage.size.width, srcPage.size.height),
        );
      }
    }
    if (outDoc.pages.count == 0) {
      throw Exception('No valid pages in the requested order.');
    }
    return Uint8List.fromList(outDoc.saveSync());
  } finally {
    outDoc.dispose();
    src.dispose();
  }
}

Uint8List _addPageNumbersIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  final total = doc.pages.count;
  final font = sfpdf.PdfStandardFont(sfpdf.PdfFontFamily.helvetica, 10);
  final brush = sfpdf.PdfSolidBrush(sfpdf.PdfColor(100, 116, 139));
  try {
    for (int i = 0; i < total; i++) {
      final page = doc.pages[i];
      final text = args.settings.pageNumberFormat
          .replaceAll('{n}', '${i + 1}')
          .replaceAll('{total}', '$total');
      final textSize = font.measureString(text);
      final pageWidth = page.getClientSize().width;
      final pageHeight = page.getClientSize().height;
      final x = (pageWidth - textSize.width) / 2;
      final y = pageHeight - textSize.height - 20;
      page.graphics.drawString(
        text,
        font,
        brush: brush,
        bounds: Rect.fromLTWH(x, y, textSize.width, textSize.height),
      );
    }
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _addWatermarkIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  try {
    for (int i = 0; i < doc.pages.count; i++) {
      PdfManipulationService._drawWatermark(doc.pages[i], args.settings.watermark);
    }
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _passwordProtectIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  try {
    PdfManipulationService._applySecurity(doc, args.settings.protection);
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _updateMetadataIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  try {
    PdfManipulationService._applyMetadata(doc, args.settings.metadata);
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _addAnnotationsIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  if (doc.pages.count == 0) {
    doc.dispose();
    throw Exception('PDF document has no pages.');
  }
  try {
    final page = doc.pages[0];
    final font = sfpdf.PdfStandardFont(
      sfpdf.PdfFontFamily.helvetica,
      10,
      multiStyle: [sfpdf.PdfFontStyle.italic],
    );
    final brush = sfpdf.PdfSolidBrush(sfpdf.PdfColor(124, 58, 237));
    final pen = sfpdf.PdfPen(sfpdf.PdfColor(124, 58, 237), width: 1);
    page.graphics.drawRectangle(
      brush: sfpdf.PdfSolidBrush(sfpdf.PdfColor(245, 243, 255)),
      pen: pen,
      bounds: Rect.fromLTWH(20, 20, page.getClientSize().width - 40, 40),
    );
    page.graphics.drawString(
      'Note: ${args.settings.annotationText}',
      font,
      brush: brush,
      bounds: Rect.fromLTWH(30, 30, page.getClientSize().width - 60, 25),
    );
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

Uint8List _compressPdfIsolate(_PdfOpArgs args) {
  final doc = sfpdf.PdfDocument(inputBytes: args.bytes);
  try {
    final level = switch (args.settings.pageRanges.toLowerCase()) {
      'low' => sfpdf.PdfCompressionLevel.bestSpeed,
      'high' => sfpdf.PdfCompressionLevel.best,
      _ => sfpdf.PdfCompressionLevel.normal,
    };
    doc.compressionLevel = level;
    return Uint8List.fromList(doc.saveSync());
  } finally {
    doc.dispose();
  }
}

class PdfManipulationService {
  static Future<Uint8List> _readBytes(PlatformFile file) =>
      ConversionService.readPlatformFileBytes(file);

  /// Validates a page range expression (e.g. "1-3, 5") against [maxPages] if known.
  /// Returns `null` if valid, or a user-friendly error message.
  static String? validatePageRangeExpression(String expr, {int? maxPages}) {
    final trimmed = expr.trim();
    if (trimmed.isEmpty) return 'Enter a page number or range (e.g. 1-3, 5).';
    final parts = trimmed.split(',');
    for (final raw in parts) {
      final part = raw.trim();
      if (part.isEmpty) return 'Remove trailing or empty commas in "$trimmed".';
      if (part.contains('-')) {
        final bounds = part.split('-');
        if (bounds.length != 2) return 'Invalid range "$part". Use format like 1-3.';
        final start = int.tryParse(bounds[0].trim());
        final end = int.tryParse(bounds[1].trim());
        if (start == null || end == null || start < 1 || end < 1) {
          return 'Page numbers in "$part" must be positive integers.';
        }
        if (start > end) return 'Range "$part" is reversed (start > end).';
        if (maxPages != null && end > maxPages) {
          return 'Page $end exceeds document length ($maxPages pages).';
        }
      } else {
        final single = int.tryParse(part);
        if (single == null || single < 1) {
          return 'Invalid page number "$part".';
        }
        if (maxPages != null && single > maxPages) {
          return 'Page $single exceeds document length ($maxPages pages).';
        }
      }
    }
    return null;
  }

  // ── Byte-level operations (Single / Batch Byte Buffers) ───────────────

  Future<Uint8List> mergePdfs(List<Uint8List> pdfsBytes) async {
    if (pdfsBytes.length < 2) {
      throw Exception('Please provide at least 2 PDF files to merge.');
    }
    return compute(_mergePdfsIsolate, pdfsBytes);
  }

  Future<Uint8List> splitPdf(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_splitPdfIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> extractPages(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_extractPagesIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> rotatePages(Uint8List bytes, PdfOperationSettings settings) async {
    if (!const [0, 90, 180, 270].contains(settings.rotationAngle)) {
      throw Exception('Rotation angle must be 0, 90, 180, or 270 degrees.');
    }
    return compute(_rotatePagesIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> deletePages(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_deletePagesIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> reorderPages(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_reorderPagesIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> addPageNumbers(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_addPageNumbersIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> addWatermark(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_addWatermarkIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> passwordProtect(Uint8List bytes, PdfOperationSettings settings) async {
    if (settings.protection.enabled &&
        settings.protection.userPassword.trim().isEmpty &&
        settings.protection.ownerPassword.trim().isEmpty) {
      throw Exception('Please enter a password to protect the PDF.');
    }
    return compute(_passwordProtectIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> updateMetadata(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_updateMetadataIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> addAnnotations(Uint8List bytes, PdfOperationSettings settings) async {
    return compute(_addAnnotationsIsolate, _PdfOpArgs(bytes, settings));
  }

  Future<Uint8List> compressPdf(Uint8List bytes, {String level = 'high'}) async {
    return compute(
      _compressPdfIsolate,
      _PdfOpArgs(
        bytes,
        PdfOperationSettings(toolType: PdfToolType.compress, pageRanges: level),
      ),
    );
  }

  // ── PlatformFile Batch Operations ─────────────────────────────────────

  static Future<List<ConversionResult>> mergePlatformFiles(
    List<PlatformFile> files, {
    PdfOperationSettings? settings,
    Function(ConversionProgress)? onProgress,
  }) async {
    final bytesList = <Uint8List>[];
    for (final file in files) {
      bytesList.add(await _readBytes(file));
    }
    final merged = await PdfManipulationService().mergePdfs(bytesList);
    return [ConversionResult(merged, 'pdf', 'merged_document.pdf')];
  }

  // ── Helpers ──────────────────────────────────────────────────────────

  static void _applySecurity(sfpdf.PdfDocument doc, PdfProtectionSettings prot) {
    if (!prot.enabled) return;
    final userPass = prot.userPassword.trim();
    final ownerPass = prot.ownerPassword.trim();

    if (userPass.isNotEmpty || ownerPass.isNotEmpty) {
      doc.security.userPassword = userPass;
      doc.security.ownerPassword = ownerPass.isNotEmpty ? ownerPass : userPass;
      final perms = doc.security.permissions;
      if (prot.allowPrinting) {
        perms.add(sfpdf.PdfPermissionsFlags.print);
      } else {
        perms.remove(sfpdf.PdfPermissionsFlags.print);
      }
      if (prot.allowCopying) {
        perms.add(sfpdf.PdfPermissionsFlags.copyContent);
      } else {
        perms.remove(sfpdf.PdfPermissionsFlags.copyContent);
      }
    }
  }

  static void _applyMetadata(sfpdf.PdfDocument doc, PdfMetadataSettings meta) {
    if (meta.title.isNotEmpty) doc.documentInformation.title = meta.title;
    if (meta.author.isNotEmpty) doc.documentInformation.author = meta.author;
    if (meta.subject.isNotEmpty) doc.documentInformation.subject = meta.subject;
    if (meta.keywords.isNotEmpty) doc.documentInformation.keywords = meta.keywords;
    doc.documentInformation.creator = meta.creator;
    doc.documentInformation.creationDate = DateTime.now();
  }

  static void _drawWatermark(sfpdf.PdfPage page, WatermarkSettings wm) {
    final color = sfpdf.PdfColor(128, 128, 128, (wm.opacity * 255).round());
    final font = sfpdf.PdfStandardFont(
      sfpdf.PdfFontFamily.helvetica,
      wm.fontSize,
      multiStyle: [sfpdf.PdfFontStyle.bold],
    );

    final textSize = font.measureString(wm.text);
    final pageWidth = page.getClientSize().width;
    final pageHeight = page.getClientSize().height;

    double x = 30;
    double y = 30;
    double angle = 0;

    switch (wm.position) {
      case WatermarkPosition.topLeft:
        x = 30;
        y = 30;
        break;
      case WatermarkPosition.topRight:
        x = pageWidth - textSize.width - 30;
        y = 30;
        break;
      case WatermarkPosition.bottomLeft:
        x = 30;
        y = pageHeight - textSize.height - 30;
        break;
      case WatermarkPosition.bottomRight:
        x = pageWidth - textSize.width - 30;
        y = pageHeight - textSize.height - 30;
        break;
      case WatermarkPosition.center:
        x = (pageWidth - textSize.width) / 2;
        y = (pageHeight - textSize.height) / 2;
        break;
      case WatermarkPosition.diagonal:
        x = (pageWidth - textSize.width) / 2;
        y = (pageHeight - textSize.height) / 2;
        angle = -45;
        break;
    }

    if (angle != 0) {
      page.graphics.save();
      page.graphics.translateTransform(x + textSize.width / 2, y + textSize.height / 2);
      page.graphics.rotateTransform(angle);
      page.graphics.drawString(
        wm.text,
        font,
        brush: sfpdf.PdfSolidBrush(color),
        bounds: Rect.fromLTWH(-textSize.width / 2, -textSize.height / 2, textSize.width, textSize.height),
      );
      page.graphics.restore();
    } else {
      page.graphics.drawString(
        wm.text,
        font,
        brush: sfpdf.PdfSolidBrush(color),
        bounds: Rect.fromLTWH(x, y, textSize.width, textSize.height),
      );
    }
  }

  static List<List<int>> _parsePageRanges(String expr, int maxPages) {
    final result = <List<int>>[];
    final parts = expr.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty);

    for (final part in parts) {
      if (part.contains('-')) {
        final bounds = part.split('-');
        if (bounds.length != 2) continue;
        final start = int.tryParse(bounds[0].trim());
        final end = int.tryParse(bounds[1].trim());
        if (start != null && end != null && start <= end) {
          final rangeList = <int>[];
          for (int p = start; p <= end; p++) {
            if (p >= 1 && p <= maxPages) {
              rangeList.add(p - 1);
            }
          }
          if (rangeList.isNotEmpty) result.add(rangeList);
        }
      } else {
        final single = int.tryParse(part);
        if (single != null && single >= 1 && single <= maxPages) {
          result.add([single - 1]);
        }
      }
    }
    return result;
  }

  static List<int> _parseCommaIndices(String expr, int maxPages) {
    final result = <int>[];
    final parts = expr.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty);
    for (final part in parts) {
      final val = int.tryParse(part);
      if (val != null && val >= 1 && val <= maxPages) {
        result.add(val - 1);
      }
    }
    return result;
  }
}
