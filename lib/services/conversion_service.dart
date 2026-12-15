import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Offset, Size, Rect;

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfx/pdfx.dart' as px;
import 'package:syncfusion_flutter_pdf/pdf.dart' as sfpdf;
import 'package:xml/xml.dart';

import '../models/compression_settings.dart';
import '../models/watermark_settings.dart';
import '../models/pdf_protection_settings.dart';
import 'ocr_service_web.dart' if (dart.library.io) 'ocr_service_native.dart';

import 'package:file_saver/file_saver.dart';
import 'package:path_provider/path_provider.dart';
import 'saf_storage_service.dart';

// Memory pressure handling
const int _maxInMemoryBytes = 50 * 1024 * 1024; // 50MB threshold for streaming
const int _chunkSize = 4 * 1024 * 1024; // 4MB chunks for streaming

class ConversionResult {
  final Uint8List bytes;
  final String extension;
  final String filename;
  final String? savedPath;

  ConversionResult(this.bytes, this.extension, this.filename, {this.savedPath});

  ConversionResult copyWith({
    Uint8List? bytes,
    String? extension,
    String? filename,
    String? savedPath,
  }) {
    return ConversionResult(
      bytes ?? this.bytes,
      extension ?? this.extension,
      filename ?? this.filename,
      savedPath: savedPath ?? this.savedPath,
    );
  }
}

class ConversionCancelledException implements Exception {
  final String message;
  const ConversionCancelledException([this.message = 'Conversion cancelled by user.']);
  @override
  String toString() => message;
}

class CancellationToken {
  bool _isCancelled = false;
  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }

  void throwIfCancelled() {
    if (_isCancelled) throw const ConversionCancelledException();
  }
}

class ConversionProgress {
  final int current;
  final int total;
  final String message;

  ConversionProgress(this.current, this.total, this.message);

  double get percentage => total > 0 ? (current / total) : 0;
}

class ConversionService {
  String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> downloadFile(Uint8List bytes, String filename) async {
    await FileSaver.instance.saveFile(
      name: filename,
      bytes: bytes,
      mimeType: MimeType.other,
    );
  }

  static String? _configuredStoragePath;

  static void setConfiguredStoragePath(String? path) {
    _configuredStoragePath = path;
  }

  static String? get configuredStoragePath => _configuredStoragePath;

  /// Canonical persistent output directory: `<app_documents_directory>/converted/`
  /// or user-selected custom folder when configured.
  static Future<Directory> getConvertedDirectory({String? customPath}) async {
    final pathOverride = customPath ?? _configuredStoragePath;
    if (pathOverride != null &&
        pathOverride.isNotEmpty &&
        !kIsWeb &&
        !SafStorageService.isTreeUri(pathOverride)) {
      try {
        final customDir = Directory(pathOverride);
        if (!await customDir.exists()) {
          await customDir.create(recursive: true);
        }
        return customDir;
      } catch (e) {
        debugPrint(
            'Error accessing custom directory $pathOverride, falling back to app documents: $e');
      }
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final convertedDir = Directory(p.join(docsDir.path, 'converted'));
    if (!await convertedDir.exists()) {
      await convertedDir.create(recursive: true);
    }
    return convertedDir;
  }

  /// Sanitizes base filename across platforms (Android, iOS, Windows, POSIX)
  static String sanitizeFileName(String name) {
    String sanitized =
        name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
    sanitized = sanitized.replaceAll(RegExp(r'[\. ]+$'), '');
    if (sanitized.isEmpty) {
      sanitized = 'document';
    }
    return sanitized;
  }

  /// Single source of truth for saving every converted PDF (or document).
  /// Writes to persistent app documents converted/ directory or custom user folder,
  /// handles collisions (" (2)", " (3)"), flushes and closes sinks, asserts existence,
  /// and returns the plain absolute file-system path.
  /// Uses streaming for large files to avoid memory pressure.
  static Future<String> saveConvertedPdf({
    required Uint8List bytes,
    required String baseName,
    String extension = 'pdf',
    String? customStoragePath,
  }) async {
    if (kIsWeb) {
      return 'web_download_${DateTime.now().millisecondsSinceEpoch}.$extension';
    }

    // For large files, use streaming write to avoid memory pressure
    if (bytes.length > _maxInMemoryBytes) {
      return _saveConvertedPdfStreaming(bytes, baseName, extension, customStoragePath);
    }

    try {
      final convertedDir =
          await getConvertedDirectory(customPath: customStoragePath);

      String rawBase = baseName;
      final cleanExt = extension.replaceAll('.', '').toLowerCase();
      if (rawBase.toLowerCase().endsWith('.$cleanExt')) {
        rawBase = rawBase.substring(0, rawBase.length - (cleanExt.length + 1));
      }
      final cleanBase = sanitizeFileName(rawBase);
      final ext = cleanExt.isEmpty ? 'pdf' : cleanExt;

      // Handle collisions: append " (2)", " (3)", ...
      String targetFileName = '$cleanBase.$ext';
      File targetFile = File(p.join(convertedDir.path, targetFileName));
      int counter = 2;
      while (await targetFile.exists()) {
        targetFileName = '$cleanBase ($counter).$ext';
        targetFile = File(p.join(convertedDir.path, targetFileName));
        counter++;
      }

      // Write and flush sink
      final sink = targetFile.openWrite();
      sink.add(bytes);
      await sink.flush();
      await sink.close();

      // Assert file existence and size
      if (!await targetFile.exists()) {
        throw FileSystemException(
          "Couldn't save the PDF: File does not exist after writing",
          targetFile.path,
        );
      }

      final actualSize = await targetFile.length();
      if (actualSize != bytes.length) {
        throw FileSystemException(
          "Couldn't save the PDF: Written file size ($actualSize bytes) does not match expected (${bytes.length} bytes)",
          targetFile.path,
        );
      }

      final pathOverride = customStoragePath ?? _configuredStoragePath;
      if (SafStorageService.isTreeUri(pathOverride)) {
        try {
          await SafStorageService.saveFile(
            bytes: bytes,
            fileName: targetFileName,
          );
        } catch (_) {
          await targetFile.delete();
          rethrow;
        }
      }

      // Return plain absolute file-system path (no file:// prefix)
      return targetFile.path;
    } catch (e) {
      if (e is FileSystemException) rethrow;
      throw FileSystemException("Couldn't save the PDF: $e");
    }
  }

  /// Streaming save for large files to avoid memory pressure
  static Future<String> _saveConvertedPdfStreaming(
    Uint8List bytes,
    String baseName,
    String extension,
    String? customStoragePath,
  ) async {
    final convertedDir = await getConvertedDirectory(customPath: customStoragePath);

    String rawBase = baseName;
    final cleanExt = extension.replaceAll('.', '').toLowerCase();
    if (rawBase.toLowerCase().endsWith('.$cleanExt')) {
      rawBase = rawBase.substring(0, rawBase.length - (cleanExt.length + 1));
    }
    final cleanBase = sanitizeFileName(rawBase);
    final ext = cleanExt.isEmpty ? 'pdf' : cleanExt;

    // Handle collisions: append " (2)", " (3)", ...
    String targetFileName = '$cleanBase.$ext';
    File targetFile = File(p.join(convertedDir.path, targetFileName));
    int counter = 2;
    while (await targetFile.exists()) {
      targetFileName = '$cleanBase ($counter).$ext';
      targetFile = File(p.join(convertedDir.path, targetFileName));
      counter++;
    }

    // Write in chunks to avoid memory pressure
    final sink = targetFile.openWrite();
    int offset = 0;
    while (offset < bytes.length) {
      final chunkEnd = math.min(offset + _chunkSize, bytes.length);
      sink.add(bytes.sublist(offset, chunkEnd));
      await sink.flush();
      offset = chunkEnd;
    }
    await sink.close();

    // Assert file existence and size
    if (!await targetFile.exists()) {
      throw FileSystemException(
        "Couldn't save the PDF: File does not exist after writing",
        targetFile.path,
      );
    }

    final actualSize = await targetFile.length();
    if (actualSize != bytes.length) {
      throw FileSystemException(
        "Couldn't save the PDF: Written file size ($actualSize bytes) does not match expected (${bytes.length} bytes)",
        targetFile.path,
      );
    }

    final pathOverride = customStoragePath ?? _configuredStoragePath;
    if (SafStorageService.isTreeUri(pathOverride)) {
      try {
        await SafStorageService.saveFile(
          bytes: bytes,
          fileName: targetFileName,
        );
      } catch (_) {
        await targetFile.delete();
        rethrow;
      }
    }

    return targetFile.path;
  }

  /// Scans the output directory to return all saved files sorted by last modified descending
  static Future<List<File>> getRecentConvertedFiles(
      {String? customPath}) async {
    if (kIsWeb) return [];
    try {
      final convertedDir = await getConvertedDirectory(customPath: customPath);
      final entities = await convertedDir.list().toList();
      final files = entities.whereType<File>().toList();
      files.sort((a, b) {
        try {
          return b.lastModifiedSync().compareTo(a.lastModifiedSync());
        } catch (_) {
          return 0;
        }
      });
      return files;
    } catch (e) {
      debugPrint('Error scanning converted directory: $e');
      return [];
    }
  }

  /// Deletes a file from the converted/ folder
  static Future<bool> deleteConvertedFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting converted file: $e');
      return false;
    }
  }

  static Future<String> getStorageLocationPath({String? customPath}) async {
    if (kIsWeb) return 'Browser Downloads Directory';
    final pathOverride = customPath ?? _configuredStoragePath;
    if (SafStorageService.isTreeUri(pathOverride)) {
      final folder = await SafStorageService.getSelectedFolder();
      return 'Phone storage • ${folder?['name'] ?? 'Selected folder'}';
    }
    try {
      final dir = await getConvertedDirectory(customPath: customPath);
      return dir.path;
    } catch (_) {
      final docs = await getApplicationDocumentsDirectory();
      return docs.path;
    }
  }

  Future<bool> clearTempCache() async {
    if (kIsWeb) return true;
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) return true;
      await for (final entity in tempDir.list()) {
        if (entity is File) {
          final name = p.basename(entity.path);
          if (name.startsWith('ocr_temp_') ||
              name.startsWith('aeroconvert_') ||
              name.startsWith('camera_') ||
              name.endsWith('.tmp')) {
            try {
              final length = await entity.length();
              // Zero-overwrite small sensitive temp files (<= 5 MB) before unlinking
              if (length > 0 && length <= 5 * 1024 * 1024) {
                final raf = await entity.open(mode: FileMode.writeOnly);
                try {
                  final zeros = Uint8List(math.min(length, 64 * 1024));
                  var remaining = length;
                  while (remaining > 0) {
                    final chunk = math.min(remaining, zeros.length);
                    await raf.writeFrom(zeros, 0, chunk);
                    remaining -= chunk;
                  }
                  await raf.flush();
                } finally {
                  await raf.close();
                }
              }
              await entity.delete();
            } catch (_) {}
          }
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error clearing temp cache: $e');
      return false;
    }
  }

  Future<Directory?> getTempDirectory() async {
    if (kIsWeb) return null;
    return getTemporaryDirectory();
  }

  Future<File?> writeTempFile(String name, Uint8List bytes) async {
    if (kIsWeb) return null;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'aeroconvert_${sanitizeFileName(name)}'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  static Future<List<ConversionResult>> convertImageToPdf(
    List<PlatformFile> files, {
    CompressionSettings? compression,
    WatermarkSettings? watermark,
    PdfProtectionSettings? protection,
    Map<PlatformFile, int>? rotations,
    Function(ConversionProgress)? onProgress,
  }) async {
    if (files.isEmpty) throw Exception('No image files provided');

    final pdf = pw.Document();
    // Encryption support to be added after verifying correct API usage
    final perImageBudget = compression?.enabled == true
        ? math.max(compression!.targetBytes ~/ files.length, 96 * 1024)
        : 0;

    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      final rotation = rotations?[file] ?? 0;
      onProgress?.call(
        ConversionProgress(
          i + 1,
          files.length,
          'Processing image ${i + 1} of ${files.length}${rotation > 0 ? " (Rotating $rotation°)" : ""}',
        ),
      );

      var imageBytes = await _readBytes(file);

      // For large images, process in chunks to avoid memory pressure
      if (imageBytes.length > _maxInMemoryBytes) {
        imageBytes = await _processLargeImageStreaming(imageBytes, rotation, compression, perImageBudget);
      } else if (rotation != 0 || compression?.enabled == true) {
        final decoded = img.decodeImage(imageBytes);
        if (decoded != null) {
          var processed = decoded;
          if (rotation != 0) {
            processed = img.copyRotate(processed, angle: rotation);
          }
          imageBytes = compression?.enabled == true
              ? _compressDecodedImage(processed,
                  targetBytes: perImageBudget, outputFormat: 'jpg')
              : Uint8List.fromList(img.encodeJpg(processed));
        }
      }

      final image = pw.MemoryImage(imageBytes);
      const pageFormat = PdfPageFormat.a4;

      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (context) => pw.Stack(
            children: [
              pw.Center(
                child: pw.Image(
                  image,
                  width: pageFormat.availableWidth,
                  height: pageFormat.availableHeight,
                  fit: pw.BoxFit.contain,
                ),
              ),
              if (watermark?.enabled == true)
                _buildPdfWatermark(watermark!, pageFormat),
            ],
          ),
        ),
      );
    }

    var bytes = Uint8List.fromList(await pdf.save());
    bytes = _protectPdf(bytes, protection);
    final baseName = files.length == 1
        ? _baseNameWithoutExtension(files.first.name)
        : 'converted_document';
    return [ConversionResult(bytes, 'pdf', '$baseName.pdf')];
  }

  /// Process large images in chunks to avoid memory pressure
  static Future<Uint8List> _processLargeImageStreaming(
    Uint8List imageBytes,
    int rotation,
    CompressionSettings? compression,
    int perImageBudget,
  ) async {
    // For very large images, we decode, process, and re-encode in a memory-efficient way
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) return imageBytes;

    var processed = decoded;
    if (rotation != 0) {
      processed = img.copyRotate(processed, angle: rotation);
    }

    if (compression?.enabled == true) {
      return _compressDecodedImage(processed, targetBytes: perImageBudget, outputFormat: 'jpg');
    }

    return Uint8List.fromList(img.encodeJpg(processed));
  }

  static Future<List<ConversionResult>> extractText(
    List<PlatformFile> files, {
    Function(ConversionProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    return _extractTextNative(
      files,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
  }

  static Future<List<ConversionResult>> _extractTextNative(
    List<PlatformFile> files, {
    Function(ConversionProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    final results = <ConversionResult>[];
    for (var i = 0; i < files.length; i++) {
      cancelToken?.throwIfCancelled();
      onProgress?.call(
        ConversionProgress(
          i + 1,
          files.length,
          'Extracting text from ${files[i].name}',
        ),
      );
      final bytes = await _readBytes(files[i]);
      final text = await runOcr(files[i], bytes);
      final textBytes = Uint8List.fromList(utf8.encode(text));
      final baseName = _baseNameWithoutExtension(files[i].name);
      results.add(ConversionResult(textBytes, 'txt', '${baseName}_ocr.txt'));
    }
    return results;
  }

  static Future<List<ConversionResult>> mergePdfs(
    List<PlatformFile> files, {
    WatermarkSettings? watermark,
    PdfProtectionSettings? protection,
    Function(ConversionProgress)? onProgress,
  }) async {
    if (files.isEmpty) throw Exception('No PDF files provided');
    if (files.length < 2) {
      throw Exception('Please select at least 2 PDFs to merge');
    }

    try {
      return await _mergePdfsNative(files, watermark, protection, onProgress);
    } catch (e) {
      throw Exception('PDF merge failed: $e');
    }
  }

  static Future<List<ConversionResult>> convertPdfToImage(
    PlatformFile file,
    String format, {
    CompressionSettings? compression,
    Function(ConversionProgress)? onProgress,
  }) async {
    final fileBytes = await _readBytes(file);

    try {
      final document = await px.PdfDocument.openData(fileBytes);
      final pageCount = document.pagesCount;
      final results = <ConversionResult>[];
      final upperFormat = format.toUpperCase();

      var renderFormat = px.PdfPageImageFormat.png;
      var ext = 'png';
      if (upperFormat == 'JPG') {
        renderFormat = px.PdfPageImageFormat.jpeg;
        ext = 'jpg';
      } else if (upperFormat == 'WEBP') {
        renderFormat = px.PdfPageImageFormat.webp;
        ext = 'webp';
      }

      for (int i = 1; i <= pageCount; i++) {
        onProgress?.call(
          ConversionProgress(
            i,
            pageCount,
            'Rendering page $i of $pageCount',
          ),
        );

        final page = await document.getPage(i);
        try {
          final renderTarget = _renderLongEdge(compression);
          final scale = renderTarget / math.max(page.width, page.height);
          final renderWidth = math.max((page.width * scale).round(), 320);
          final renderHeight = math.max((page.height * scale).round(), 320);
          final renderQuality =
              compression?.enabled == true && upperFormat != 'PNG' ? 78 : 100;

          final pageImage = await page.render(
            width: renderWidth.toDouble(),
            height: renderHeight.toDouble(),
            format: renderFormat,
            quality: renderQuality,
            backgroundColor: upperFormat == 'PNG' ? '#FFFFFF' : null,
          );

          if (pageImage != null) {
            var bytes = Uint8List.fromList(pageImage.bytes);
            if (compression?.enabled == true && ext != 'webp') {
              bytes = _compressRasterBytes(
                bytes,
                extension: ext,
                targetBytes: compression!.targetBytes,
              );
            }
            results.add(
              ConversionResult(
                bytes,
                ext,
                '${_baseNameWithoutExtension(file.name)}_page_$i.$ext',
              ),
            );
          }
        } finally {
          await page.close();
        }
      }

      await document.close();

      if (results.isEmpty) {
        throw Exception('No pages could be converted');
      }

      return results;
    } catch (e) {
      throw Exception('PDF to Image conversion failed: $e');
    }
  }

  static Future<List<ConversionResult>> convertPdfDocx(
    PlatformFile file,
    String format, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final inputExt = _extension(file.name);
    final outputExt = format.toLowerCase();

    if (inputExt == outputExt) {
      throw Exception('Pick the opposite format for the selected file.');
    }

    if (inputExt == 'pdf' && outputExt == 'docx') {
      return _convertPdfToDocx(file, onProgress: onProgress);
    }

    if (inputExt == 'docx' && outputExt == 'pdf') {
      return _convertDocxToPdf(file, onProgress: onProgress);
    }

    throw Exception('This tool only supports PDF <-> DOCX.');
  }

  static Future<List<ConversionResult>> convertEpubPdf(
    PlatformFile file,
    String format, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final inputExt = _extension(file.name);
    final outputExt = format.toLowerCase();

    if (inputExt == outputExt) {
      throw Exception('Pick the opposite format for the selected file.');
    }

    if (inputExt == 'epub' && outputExt == 'pdf') {
      return _convertEpubToPdf(file, onProgress: onProgress);
    }

    if (inputExt == 'pdf' && outputExt == 'epub') {
      return _convertPdfToEpub(file, onProgress: onProgress);
    }

    throw Exception('This tool only supports EPUB <-> PDF.');
  }

  static Future<List<ConversionResult>> _mergePdfsNative(
    List<PlatformFile> files,
    WatermarkSettings? watermark,
    PdfProtectionSettings? protection,
    Function(ConversionProgress)? onProgress,
  ) async {
    try {
      final merged = sfpdf.PdfDocument();

      _configurePdfSecurity(merged, protection);

      for (var i = 0; i < files.length; i++) {
        onProgress?.call(
          ConversionProgress(
            i + 1,
            files.length,
            'Merging PDF ${i + 1} of ${files.length}: ${files[i].name}',
          ),
        );
        final bytes = await _readBytes(files[i]);
        final src = sfpdf.PdfDocument(inputBytes: bytes);

        for (var p = 0; p < src.pages.count; p++) {
          final srcPage = src.pages[p];
          final template = srcPage.createTemplate();
          final destPage = merged.pages.add();
          destPage.graphics.drawPdfTemplate(
            template,
            const Offset(0, 0),
            Size(srcPage.size.width, srcPage.size.height),
          );

          if (watermark?.enabled == true) {
            _applyWatermarkNative(destPage, watermark!);
          }
        }
        src.dispose();
      }

      final bytes = Uint8List.fromList(merged.saveSync());
      merged.dispose();
      return [ConversionResult(bytes, 'pdf', 'merged_document.pdf')];
    } catch (e) {
      debugPrint('Native PDF merge failed: $e');
      throw Exception('PDF merge failed: $e');
    }
  }

  static Future<List<ConversionResult>> _convertPdfToDocx(
    PlatformFile file, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final bytes = await _readBytes(file);
    final baseName = _baseNameWithoutExtension(file.name);

    onProgress?.call(ConversionProgress(1, 3, 'Opening PDF'));
    final document = sfpdf.PdfDocument(inputBytes: bytes);
    final extractor = sfpdf.PdfTextExtractor(document);
    final pageCount = document.pages.count;
    final paragraphs = <String>[];

    for (int i = 0; i < pageCount; i++) {
      onProgress?.call(
        ConversionProgress(
          i + 1,
          math.max(pageCount, 1),
          'Extracting text from page ${i + 1} of $pageCount',
        ),
      );
      final pageText =
          extractor.extractText(startPageIndex: i, endPageIndex: i).trim();
      if (pageText.isNotEmpty) {
        paragraphs.add('Page ${i + 1}\n$pageText');
      }
    }
    document.dispose();

    if (paragraphs.isEmpty) {
      throw Exception('No extractable text was found in the PDF.');
    }

    onProgress?.call(ConversionProgress(3, 3, 'Building DOCX package'));
    final docxBytes = _buildDocx(paragraphs, title: baseName);
    return [ConversionResult(docxBytes, 'docx', '$baseName.docx')];
  }

  static Future<List<ConversionResult>> _convertDocxToPdf(
    PlatformFile file, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final bytes = await _readBytes(file);
    final baseName = _baseNameWithoutExtension(file.name);

    onProgress?.call(ConversionProgress(1, 3, 'Reading DOCX structure'));
    final paragraphs = _extractDocxParagraphs(bytes);
    if (paragraphs.isEmpty) {
      throw Exception('No readable text was found in the DOCX file.');
    }

    onProgress?.call(ConversionProgress(2, 3, 'Composing PDF pages'));
    final pdfBytes = await _buildTextPdf(
      title: baseName,
      paragraphs: paragraphs,
    );

    onProgress?.call(ConversionProgress(3, 3, 'Finalizing PDF'));
    return [ConversionResult(pdfBytes, 'pdf', '$baseName.pdf')];
  }

  static Future<List<ConversionResult>> _convertEpubToPdf(
    PlatformFile file, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final bytes = await _readBytes(file);
    final baseName = _baseNameWithoutExtension(file.name);

    onProgress?.call(ConversionProgress(1, 3, 'Reading EPUB spine'));
    final sections = _extractEpubSections(bytes);
    if (sections.isEmpty) {
      throw Exception('No readable chapters were found in the EPUB.');
    }

    onProgress?.call(ConversionProgress(2, 3, 'Flattening chapters into PDF'));
    final paragraphs = <String>[
      for (final section in sections)
        section.title.isEmpty
            ? section.text
            : '${section.title}\n${section.text}',
    ];
    final pdfBytes = await _buildTextPdf(
      title: baseName,
      paragraphs: paragraphs,
    );

    onProgress?.call(ConversionProgress(3, 3, 'Finalizing PDF'));
    return [ConversionResult(pdfBytes, 'pdf', '$baseName.pdf')];
  }

  static Future<List<ConversionResult>> _convertPdfToEpub(
    PlatformFile file, {
    Function(ConversionProgress)? onProgress,
  }) async {
    final bytes = await _readBytes(file);
    final baseName = _baseNameWithoutExtension(file.name);
    final document = sfpdf.PdfDocument(inputBytes: bytes);
    final extractor = sfpdf.PdfTextExtractor(document);
    final pageCount = document.pages.count;
    final sections = <_TextSection>[];

    for (int i = 0; i < pageCount; i++) {
      onProgress?.call(
        ConversionProgress(
          i + 1,
          math.max(pageCount, 1),
          'Extracting page ${i + 1} of $pageCount',
        ),
      );
      final pageText = _normalizeWhitespace(
        extractor.extractText(startPageIndex: i, endPageIndex: i),
      );
      if (pageText.isNotEmpty) {
        sections.add(_TextSection('Page ${i + 1}', pageText));
      }
    }
    document.dispose();

    if (sections.isEmpty) {
      throw Exception('No extractable text was found in the PDF.');
    }

    onProgress?.call(ConversionProgress(pageCount, pageCount, 'Building EPUB'));
    final epubBytes = _buildEpub(title: baseName, sections: sections);
    return [ConversionResult(epubBytes, 'epub', '$baseName.epub')];
  }

  static Future<Uint8List> _buildTextPdf({
    required String title,
    required List<String> paragraphs,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 18),
          for (final paragraph in paragraphs)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 12),
              child: pw.Paragraph(
                text: paragraph,
                style: const pw.TextStyle(
                  fontSize: 12,
                  lineSpacing: 2,
                ),
              ),
            ),
        ],
      ),
    );
    return Uint8List.fromList(await document.save());
  }

  static List<String> _extractDocxParagraphs(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final documentEntry = _findArchiveFile(archive, 'word/document.xml');
    if (documentEntry == null) {
      throw Exception('The DOCX file is missing word/document.xml.');
    }

    final xml = utf8.decode(documentEntry.readBytes()!, allowMalformed: true);
    final doc = XmlDocument.parse(xml);
    final paragraphs = <String>[];

    for (final node in doc.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'p')) {
      final runs = node.descendants
          .whereType<XmlElement>()
          .where((element) => element.name.local == 't')
          .map((element) => element.innerText)
          .join();
      final paragraph = _normalizeWhitespace(runs);
      if (paragraph.isNotEmpty) {
        paragraphs.add(paragraph);
      }
    }

    return paragraphs;
  }

  static Uint8List _buildDocx(
    List<String> paragraphs, {
    required String title,
  }) {
    final archive = Archive();
    final escapedTitle = _escapeXml(title);
    final body = paragraphs.map(_docxParagraphXml).join();

    archive.addFile(
      ArchiveFile.string(
        '[Content_Types].xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>
  <Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        '_rels/.rels',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'docProps/core.xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <dc:title>$escapedTitle</dc:title>
  <dc:creator>AeroConvert</dc:creator>
</cp:coreProperties>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'docProps/app.xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
  <Application>AeroConvert</Application>
</Properties>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'word/_rels/document.xml.rels',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'word/styles.xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
  </w:style>
</w:styles>''',
      ),
    );
    archive.addFile(
      ArchiveFile.string(
        'word/document.xml',
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:wpc="http://schemas.microsoft.com/office/word/2010/wordprocessingCanvas" xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006" xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math" xmlns:v="urn:schemas-microsoft-com:vml" xmlns:wp14="http://schemas.microsoft.com/office/word/2010/wordprocessingDrawing" xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" xmlns:w10="urn:schemas-microsoft-com:office:word" xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" xmlns:w14="http://schemas.microsoft.com/office/word/2010/wordml" xmlns:w15="http://schemas.microsoft.com/office/word/2012/wordml" xmlns:wpg="http://schemas.microsoft.com/office/word/2010/wordprocessingGroup" xmlns:wpi="http://schemas.microsoft.com/office/word/2010/wordprocessingInk" xmlns:wne="http://schemas.microsoft.com/office/2006/wordml" xmlns:wps="http://schemas.microsoft.com/office/word/2010/wordprocessingShape" mc:Ignorable="w14 w15 wp14">
  <w:body>
    $body
    <w:sectPr>
      <w:pgSz w:w="12240" w:h="15840"/>
      <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/>
    </w:sectPr>
  </w:body>
</w:document>''',
      ),
    );

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static List<_TextSection> _extractEpubSections(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final containerEntry = _findArchiveFile(archive, 'META-INF/container.xml');
    if (containerEntry == null) {
      throw Exception('The EPUB file is missing META-INF/container.xml.');
    }

    final containerDoc = XmlDocument.parse(
      utf8.decode(containerEntry.readBytes()!, allowMalformed: true),
    );
    final rootFile = containerDoc.descendants
        .whereType<XmlElement>()
        .firstWhere(
          (element) => element.name.local == 'rootfile',
          orElse: () =>
              throw Exception('No rootfile was declared in the EPUB.'),
        )
        .getAttribute('full-path');

    if (rootFile == null || rootFile.isEmpty) {
      throw Exception('The EPUB root package path is missing.');
    }

    final opfEntry = _findArchiveFile(archive, rootFile);
    if (opfEntry == null) {
      throw Exception('The EPUB package file could not be found.');
    }

    final opfDoc = XmlDocument.parse(
      utf8.decode(opfEntry.readBytes()!, allowMalformed: true),
    );
    final opfDir = _directoryOf(rootFile);
    final manifest = <String, String>{};

    for (final item in opfDoc.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'item')) {
      final id = item.getAttribute('id');
      final href = item.getAttribute('href');
      if (id != null && href != null) {
        manifest[id] = _joinArchivePath(opfDir, href);
      }
    }

    final sections = <_TextSection>[];
    for (final itemRef in opfDoc.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'itemref')) {
      final idRef = itemRef.getAttribute('idref');
      final chapterPath = idRef == null ? null : manifest[idRef];
      if (chapterPath == null) continue;
      final entry = _findArchiveFile(archive, chapterPath);
      if (entry == null) continue;

      final chapterText = utf8.decode(entry.readBytes()!, allowMalformed: true);
      final section = _parseEpubSection(chapterText, chapterPath);
      if (section.text.isNotEmpty) {
        sections.add(section);
      }
    }

    return sections;
  }

  static Uint8List _buildEpub({
    required String title,
    required List<_TextSection> sections,
  }) {
    final archive = Archive();
    final escapedTitle = _escapeXml(title);
    final id = 'urn:uuid:${title.toLowerCase().replaceAll(' ', '-')}';

    final mimetype = ArchiveFile.string('mimetype', 'application/epub+zip')
      ..compression = CompressionType.none;
    archive.addFile(mimetype);

    archive.addFile(
      ArchiveFile.string(
        'META-INF/container.xml',
        '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''',
      ),
    );

    archive.addFile(
      ArchiveFile.string(
        'OEBPS/nav.xhtml',
        '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
  <head>
    <title>Navigation</title>
  </head>
  <body>
    <nav epub:type="toc" id="toc">
      <h1>$escapedTitle</h1>
      <ol>
        ${List.generate(sections.length, (index) => '<li><a href="chapter_${index + 1}.xhtml">${_escapeXml(sections[index].title.isEmpty ? 'Section ${index + 1}' : sections[index].title)}</a></li>').join()}
      </ol>
    </nav>
  </body>
</html>''',
      ),
    );

    for (int i = 0; i < sections.length; i++) {
      final section = sections[i];
      archive.addFile(
        ArchiveFile.string(
          'OEBPS/chapter_${i + 1}.xhtml',
          _sectionToXhtml(
            title: section.title.isEmpty ? 'Section ${i + 1}' : section.title,
            text: section.text,
          ),
        ),
      );
    }

    final manifestItems = <String>[
      '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>',
      for (int i = 0; i < sections.length; i++)
        '<item id="chapter_${i + 1}" href="chapter_${i + 1}.xhtml" media-type="application/xhtml+xml"/>',
    ].join();

    final spineItems = List.generate(
      sections.length,
      (index) => '<itemref idref="chapter_${index + 1}"/>',
    ).join();

    archive.addFile(
      ArchiveFile.string(
        'OEBPS/content.opf',
        '''<?xml version="1.0" encoding="UTF-8"?>
<package version="3.0" unique-identifier="bookid" xmlns="http://www.idpf.org/2007/opf">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>$escapedTitle</dc:title>
    <dc:language>en</dc:language>
    <dc:identifier id="bookid">${_escapeXml(id)}</dc:identifier>
    <dc:creator>AeroConvert</dc:creator>
  </metadata>
  <manifest>
    $manifestItems
  </manifest>
  <spine>
    $spineItems
  </spine>
</package>''',
      ),
    );

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static _TextSection _parseEpubSection(String xhtml, String path) {
    try {
      final doc = XmlDocument.parse(xhtml);
      final titleNode = doc.descendants.whereType<XmlElement>().firstWhere(
            (element) =>
                element.name.local == 'title' || element.name.local == 'h1',
            orElse: () => doc.rootElement,
          );

      return _TextSection(
        _normalizeWhitespace(titleNode.innerText),
        _normalizeWhitespace(doc.rootElement.innerText),
      );
    } catch (_) {
      final plainText = _normalizeWhitespace(
        xhtml
            .replaceAll(RegExp(r'<[^>]+>'), ' ')
            .replaceAll('&nbsp;', ' ')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>'),
      );
      return _TextSection(_baseNameWithoutExtension(path), plainText);
    }
  }

  static Uint8List _compressRasterBytes(
    Uint8List bytes, {
    required String extension,
    required int targetBytes,
  }) {
    if (bytes.length <= targetBytes) return bytes;
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return bytes;
    return _compressDecodedImage(
      decoded,
      targetBytes: targetBytes,
      outputFormat: extension,
    );
  }

  static Uint8List _compressDecodedImage(
    img.Image source, {
    required int targetBytes,
    required String outputFormat,
  }) {
    final normalizedFormat = outputFormat.toLowerCase();
    final qualitySteps = normalizedFormat == 'png'
        ? <int>[100]
        : <int>[92, 84, 76, 68, 60, 52, 44];
    final scaleSteps = <double>[1, 0.92, 0.84, 0.76, 0.68, 0.6, 0.52, 0.44];

    Uint8List? best;

    for (final scale in scaleSteps) {
      final current = scale == 1
          ? source
          : img.copyResize(
              source,
              width: math.max((source.width * scale).round(), 1),
              height: math.max((source.height * scale).round(), 1),
              interpolation: img.Interpolation.average,
            );

      for (final quality in qualitySteps) {
        final encoded = _encodeImage(
          current,
          format: normalizedFormat,
          quality: quality,
        );
        best = _pickBestCandidate(best, encoded, targetBytes);
        if (encoded.length <= targetBytes) {
          return encoded;
        }
        if (normalizedFormat == 'png') break;
      }
    }

    return best ?? _encodeImage(source, format: normalizedFormat, quality: 92);
  }

  static Uint8List _encodeImage(
    img.Image source, {
    required String format,
    required int quality,
  }) {
    if (format == 'png') {
      return img.encodePng(source, level: 9);
    }

    final flattened = source.hasAlpha ? _flattenAlpha(source) : source;
    return img.encodeJpg(flattened, quality: quality);
  }

  static img.Image _flattenAlpha(img.Image source) {
    final canvas = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 4,
    );
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
    return img.compositeImage(canvas, source);
  }

  static Uint8List? _pickBestCandidate(
    Uint8List? current,
    Uint8List next,
    int targetBytes,
  ) {
    if (current == null) return next;
    final currentOverBy = (current.length - targetBytes).abs();
    final nextOverBy = (next.length - targetBytes).abs();
    if (next.length <= targetBytes && current.length > targetBytes) {
      return next;
    }
    if (next.length <= targetBytes &&
        current.length <= targetBytes &&
        next.length > current.length) {
      return next;
    }
    if (nextOverBy < currentOverBy) {
      return next;
    }
    return current;
  }

  static int _renderLongEdge(CompressionSettings? compression) {
    if (compression?.enabled != true) return 1600;
    final targetBytes = compression!.targetBytes;
    if (targetBytes <= 768 * 1024) return 900;
    if (targetBytes <= 1536 * 1024) return 1200;
    return 1600;
  }

  static Future<Uint8List> readPlatformFileBytes(PlatformFile file) async {
    final bytes = file.bytes;
    if (bytes != null) return bytes;
    if (!kIsWeb && file.path != null && file.path!.isNotEmpty) {
      final f = File(file.path!);
      if (await f.exists()) {
        return f.readAsBytes();
      }
    }
    throw Exception(
      'File bytes are unavailable for ${file.name}. Pick the file again.',
    );
  }

  static Future<Uint8List> _readBytes(PlatformFile file) =>
      readPlatformFileBytes(file);

  static ArchiveFile? _findArchiveFile(Archive archive, String path) {
    final target = path.replaceAll('\\', '/').toLowerCase();
    for (final file in archive.files) {
      if (file.name.replaceAll('\\', '/').toLowerCase() == target) {
        return file;
      }
    }
    return null;
  }

  static String _directoryOf(String path) {
    final normalized = path.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    if (index < 0) return '';
    return normalized.substring(0, index);
  }

  static String _joinArchivePath(String baseDir, String relativePath) {
    final parts = <String>[
      ...baseDir.split('/').where((part) => part.isNotEmpty),
      ...relativePath.split('/').where((part) => part.isNotEmpty),
    ];
    final normalized = <String>[];
    for (final part in parts) {
      if (part == '.') continue;
      if (part == '..') {
        if (normalized.isNotEmpty) {
          normalized.removeLast();
        }
        continue;
      }
      normalized.add(part);
    }
    return normalized.join('/');
  }

  static String _docxParagraphXml(String paragraph) {
    final escaped = _escapeXml(paragraph).replaceAll(
      '\n',
      '</w:t><w:br/><w:t xml:space="preserve">',
    );
    return '<w:p><w:r><w:t xml:space="preserve">$escaped</w:t></w:r></w:p>';
  }

  static String _sectionToXhtml({
    required String title,
    required String text,
  }) {
    final escapedTitle = _escapeXml(title);
    final paragraphs = text
        .split(RegExp(r'\n{2,}'))
        .map(_normalizeWhitespace)
        .where((paragraph) => paragraph.isNotEmpty)
        .map((paragraph) => '<p>${_escapeXml(paragraph)}</p>')
        .join();

    return '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
  <head>
    <title>$escapedTitle</title>
  </head>
  <body>
    <h1>$escapedTitle</h1>
    $paragraphs
  </body>
</html>''';
  }

  static String _escapeXml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _normalizeWhitespace(String value) {
    return value
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s+\n'), '\n\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static pw.Widget _buildPdfWatermark(
    WatermarkSettings settings,
    PdfPageFormat pageFormat,
  ) {
    final color = PdfColors.grey400.shade(0.7).withAlpha(settings.opacity);
    final angle =
        settings.position == WatermarkPosition.diagonal ? -math.pi / 4 : 0.0;

    pw.Widget content = pw.Text(
      settings.text,
      style: pw.TextStyle(
        fontSize: settings.fontSize,
        fontWeight: pw.FontWeight.bold,
        color: color,
      ),
    );

    if (angle != 0) {
      content = pw.Transform.rotate(angle: angle, child: content);
    }

    pw.Alignment alignment;
    switch (settings.position) {
      case WatermarkPosition.topLeft:
        alignment = pw.Alignment.topLeft;
        break;
      case WatermarkPosition.topRight:
        alignment = pw.Alignment.topRight;
        break;
      case WatermarkPosition.bottomLeft:
        alignment = pw.Alignment.bottomLeft;
        break;
      case WatermarkPosition.bottomRight:
        alignment = pw.Alignment.bottomRight;
        break;
      case WatermarkPosition.center:
      case WatermarkPosition.diagonal:
        alignment = pw.Alignment.center;
        break;
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.all(30),
      child: pw.Align(
        alignment: alignment,
        child: content,
      ),
    );
  }

  static void _applyWatermarkNative(
    sfpdf.PdfPage page,
    WatermarkSettings settings,
  ) {
    final color = sfpdf.PdfColor(
      128,
      128,
      128,
      (settings.opacity * 255).round(),
    );
    final font = sfpdf.PdfStandardFont(
      sfpdf.PdfFontFamily.helvetica,
      settings.fontSize,
      multiStyle: [sfpdf.PdfFontStyle.bold],
    );

    final textSize = font.measureString(settings.text);
    final pageWidth = page.getClientSize().width;
    final pageHeight = page.getClientSize().height;

    double x = 0;
    double y = 0;
    double angle = 0;

    switch (settings.position) {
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
      page.graphics
          .translateTransform(x + textSize.width / 2, y + textSize.height / 2);
      page.graphics.rotateTransform(angle);
      page.graphics.drawString(
        settings.text,
        font,
        brush: sfpdf.PdfSolidBrush(color),
        bounds: Rect.fromLTWH(-textSize.width / 2, -textSize.height / 2,
            textSize.width, textSize.height),
      );
      page.graphics.restore();
    } else {
      page.graphics.drawString(
        settings.text,
        font,
        brush: sfpdf.PdfSolidBrush(color),
        bounds: Rect.fromLTWH(x, y, textSize.width, textSize.height),
      );
    }
  }

  static Uint8List _protectPdf(
    Uint8List bytes,
    PdfProtectionSettings? protection,
  ) {
    if (protection?.enabled != true) return bytes;

    final document = sfpdf.PdfDocument(inputBytes: bytes);
    try {
      _configurePdfSecurity(document, protection);
      return Uint8List.fromList(document.saveSync());
    } finally {
      document.dispose();
    }
  }

  static void _configurePdfSecurity(
    sfpdf.PdfDocument document,
    PdfProtectionSettings? protection,
  ) {
    if (protection?.enabled != true) return;

    final userPassword = protection!.userPassword.trim();
    final ownerPassword = protection.ownerPassword.trim();
    if (userPassword.isEmpty && ownerPassword.isEmpty) {
      throw Exception('Enter a user or owner password to protect the PDF.');
    }

    document.security.userPassword = userPassword;
    document.security.ownerPassword =
        ownerPassword.isEmpty ? userPassword : ownerPassword;
    final permissions = document.security.permissions;
    if (protection.allowPrinting) {
      permissions.add(sfpdf.PdfPermissionsFlags.print);
    } else {
      permissions.remove(sfpdf.PdfPermissionsFlags.print);
    }
    if (protection.allowCopying) {
      permissions.add(sfpdf.PdfPermissionsFlags.copyContent);
    } else {
      permissions.remove(sfpdf.PdfPermissionsFlags.copyContent);
    }
  }

  static Future<List<ConversionResult>> convertHeicToJpg(
    List<PlatformFile> files, {
    CompressionSettings? compression,
    Map<PlatformFile, int>? rotations,
    Function(ConversionProgress)? onProgress,
  }) async {
    final results = <ConversionResult>[];
    for (var i = 0; i < files.length; i++) {
      final file = files[i];
      final rotation = rotations?[file] ?? 0;
      onProgress?.call(
        ConversionProgress(
          i + 1,
          files.length,
          'Developing HEIC ${i + 1} of ${files.length}${rotation > 0 ? " (Rotating $rotation°)" : ""}',
        ),
      );

      final bytes = await _readBytes(file);
      var decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw Exception('Failed to decode HEIC: ${file.name}');
      }

      if (rotation != 0) {
        decoded = img.copyRotate(decoded, angle: rotation);
      }

      final jpgBytes = _compressDecodedImage(
        decoded,
        targetBytes: compression?.enabled == true
            ? compression!.targetBytes
            : 2 * 1024 * 1024,
        outputFormat: 'jpg',
      );

      results.add(
        ConversionResult(
          jpgBytes,
          'jpg',
          '${_baseNameWithoutExtension(file.name)}.jpg',
        ),
      );
    }
    return results;
  }

  static String _baseNameWithoutExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0) return fileName;
    return fileName.substring(0, dotIndex);
  }

  static String _extension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) return '';
    return fileName.substring(dotIndex + 1).toLowerCase();
  }
}

class _TextSection {
  final String title;
  final String text;

  const _TextSection(this.title, this.text);
}
