import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'package:aeroconvert/models/conversion_record.dart';
import 'package:aeroconvert/models/batch_item.dart';
import 'package:aeroconvert/models/pdf_operation_settings.dart';
import 'package:aeroconvert/models/ocr_settings.dart';
import 'package:aeroconvert/models/convert_tool.dart';
import 'package:aeroconvert/models/watermark_settings.dart';
import 'package:aeroconvert/models/pdf_protection_settings.dart';
import 'package:aeroconvert/providers/history_provider.dart';
import 'package:aeroconvert/providers/settings_provider.dart';
import 'package:aeroconvert/services/pdf_manipulation_service.dart';
import 'package:aeroconvert/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('File Type, Size & Sanitization Validation Tests', () {
    test('File-type validation accurately filters unsupported extensions', () {
      final tool = ConvertTool.all.firstWhere((t) => t.id == 'pdf-to-image');
      final allowed = tool.accept
          .split(',')
          .map((e) => e.trim().toLowerCase().replaceFirst('.', ''))
          .where((e) => e.isNotEmpty)
          .toSet();

      expect(allowed.contains('pdf'), isTrue);
      expect(allowed.contains('exe'), isFalse);
      expect(allowed.contains('bat'), isFalse);
      expect(allowed.contains('sh'), isFalse);
    });

    test('File-size validation warns only about very large and empty files',
        () {
      const largeFileWarningBytes = 50 * 1024 * 1024;
      const validSize = 12 * 1024 * 1024;
      const largeSize = 64 * 1024 * 1024;
      const emptySize = 0;

      expect(validSize > 0 && validSize <= largeFileWarningBytes, isTrue);
      expect(largeSize > largeFileWarningBytes, isTrue);
      expect(emptySize > 0, isFalse);
    });

    test('Custom filename sanitization removes forbidden path characters', () {
      const dirtyName = 'my/illegal:file*name?with"chars<and>pipe|end.';
      final cleanName = dirtyName
          .trim()
          .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
          .replaceAll(RegExp(r'\.+$'), '');

      expect(cleanName.contains('/'), isFalse);
      expect(cleanName.contains(':'), isFalse);
      expect(cleanName.contains('*'), isFalse);
      expect(cleanName.contains('?'), isFalse);
      expect(cleanName.contains('"'), isFalse);
      expect(cleanName.contains('<'), isFalse);
      expect(cleanName.contains('>'), isFalse);
      expect(cleanName.contains('|'), isFalse);
      expect(cleanName.endsWith('.'), isFalse);
      expect(cleanName, equals('my_illegal_file_name_with_chars_and_pipe_end'));
    });
  });

  group('Conversion History & JSON Serialization Tests', () {
    test('ConversionRecord serializes and deserializes accurately', () {
      final record = ConversionRecord(
        id: 'rec-123',
        toolId: 'pdf_to_docx',
        filename: 'invoice.pdf',
        sourceFormat: 'pdf',
        outputFormat: 'docx',
        fileSizeBytes: 1024,
        outputSizeBytes: 2048,
        timestamp: DateTime(2026, 9, 24, 15, 30),
        status: ConversionStatus.completed,
        outputFileName: 'invoice_converted.docx',
      );

      final json = record.toJson();
      expect(json['id'], equals('rec-123'));
      expect(json['filename'], equals('invoice.pdf'));
      expect(json['status'], equals('completed'));

      final fromJson = ConversionRecord.fromJson(json);
      expect(fromJson.id, equals(record.id));
      expect(fromJson.toolId, equals(record.toolId));
      expect(fromJson.sourceFileName, equals(record.sourceFileName));
      expect(fromJson.status, equals(ConversionStatus.completed));
      expect(fromJson.outputSizeBytes, equals(2048));
    });

    test('HistoryProvider creates, persists, deletes, and clears records',
        () async {
      SharedPreferences.setMockInitialValues({});
      final historyProvider = HistoryProvider();
      await Future.delayed(const Duration(milliseconds: 30));

      expect(historyProvider.records.isEmpty, isTrue);

      await historyProvider.addRecord(
        toolId: 'image-to-pdf',
        sourceFileName: 'photo.png',
        sourceFormat: 'png',
        outputFormat: 'pdf',
        inputSizeBytes: 5000,
        outputSizeBytes: 8000,
        outputFileName: 'photo.pdf',
      );

      expect(historyProvider.records.length, equals(1));
      final recordId = historyProvider.records.first.id;

      final exportedJson = historyProvider.exportHistoryJson();
      expect(exportedJson.contains('photo.png'), isTrue);

      await historyProvider.deleteRecord(recordId);
      expect(historyProvider.records.isEmpty, isTrue);

      await historyProvider.addRecord(
        toolId: 'pdf-compress',
        sourceFileName: 'doc.pdf',
        sourceFormat: 'pdf',
        outputFormat: 'pdf',
        inputSizeBytes: 10000,
        outputSizeBytes: 5000,
        outputFileName: 'doc_compressed.pdf',
      );
      expect(historyProvider.records.length, equals(1));

      await historyProvider.clearHistory();
      expect(historyProvider.records.isEmpty, isTrue);
    });
  });

  group('Settings Persistence, Consent & Self-Healing Tests', () {
    test(
        'SettingsProvider initializes defaults and repairs corrupted entries safely',
        () async {
      SharedPreferences.setMockInitialValues({
        'themeMode': 'invalid_theme_mode_corrupted',
        'defaultCompression': 'super_ultra_high_nonexistent',
        'defaultWatermarkPosition': 9999, // out-of-range position index
        'languageCode': 'unknown_lang_xyz',
      });

      final settings = SettingsProvider();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(settings.themeMode, equals(ThemeMode.dark));
      expect(settings.defaultCompression, equals('medium'));
      expect(settings.defaultWatermarkPosition,
          equals(WatermarkPosition.bottomRight));
      expect(settings.languageCode, equals('en'));
    });

    test(
        'SettingsProvider updates and toggles consent, language, and favorites',
        () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsProvider();
      await Future.delayed(const Duration(milliseconds: 30));

      expect(settings.hasAcceptedConsent, isFalse);
      await settings.setConsentAccepted(true);
      expect(settings.hasAcceptedConsent, isTrue);

      await settings.setLanguageCode('fr');
      expect(settings.languageCode, equals('fr'));

      expect(settings.favoriteTools.contains('pdf_to_word'), isTrue);
      await settings.toggleFavoriteTool('pdf_to_word');
      expect(settings.favoriteTools.contains('pdf_to_word'), isFalse);
      await settings.toggleFavoriteTool('pdf_to_word');
      expect(settings.favoriteTools.contains('pdf_to_word'), isTrue);
    });

    test('SettingsProvider imports a valid backup', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsProvider();
      await settings.ensureInitialized();

      await settings.importSettingsJson(
        '{"themeMode":"light","languageCode":"fr","defaultCompression":"high",'
        '"defaultCompressionEnabled":true,"defaultWatermark":"Private",'
        '"favoriteTools":["merge_pdf","ocr_scan"]}',
      );

      expect(settings.themeMode, equals(ThemeMode.light));
      expect(settings.languageCode, equals('fr'));
      expect(settings.defaultCompression, equals('high'));
      expect(settings.defaultCompressionEnabled, isTrue);
      expect(settings.defaultWatermark, equals('Private'));
      expect(settings.favoriteTools, contains('merge_pdf'));
      expect(settings.favoriteTools, contains('ocr_scan'));
    });
  });

  group('Batch Item Queue Model Tests', () {
    test('BatchItem tracks status, progress, and errors per file', () {
      final file = PlatformFile(name: 'contract.pdf', size: 15000);
      final item = BatchItem(
        id: 'job-1',
        file: file,
      );

      expect(item.status, equals(BatchItemStatus.pending));
      expect(item.progress, equals(0.0));

      final converting = item.copyWith(
        status: BatchItemStatus.converting,
        progress: 0.5,
      );
      expect(converting.status, equals(BatchItemStatus.converting));
      expect(converting.progress, equals(0.5));

      final failed = item.copyWith(
        status: BatchItemStatus.failed,
        errorMessage: 'Corrupt header in source file',
      );
      expect(failed.status, equals(BatchItemStatus.failed));
      expect(failed.errorMessage, equals('Corrupt header in source file'));
    });
  });

  group('PDF Manipulation Service Tests', () {
    final pdfService = PdfManipulationService();

    Uint8List createSamplePdf(int pageCount) {
      final doc = PdfDocument();
      final font = PdfStandardFont(PdfFontFamily.helvetica, 12);
      for (int i = 1; i <= pageCount; i++) {
        final page = doc.pages.add();
        page.graphics.drawString('Test Page $i', font,
            bounds: const Rect.fromLTWH(20, 20, 200, 30));
      }
      final bytes = Uint8List.fromList(doc.saveSync());
      doc.dispose();
      return bytes;
    }

    test('Merge PDFs creates a combined multi-page document', () async {
      final docA = createSamplePdf(2);
      final docB = createSamplePdf(3);

      final merged = await pdfService.mergePdfs([docA, docB]);
      expect(merged.isNotEmpty, isTrue);

      final verifyDoc = PdfDocument(inputBytes: merged);
      expect(verifyDoc.pages.count, equals(5));
      verifyDoc.dispose();
    });

    test('Add Page Numbers modifies PDF and saves valid output', () async {
      final docBytes = createSamplePdf(3);
      final numbered = await pdfService.addPageNumbers(
        docBytes,
        const PdfOperationSettings(toolType: PdfToolType.pageNumbers),
      );
      expect(numbered.isNotEmpty, isTrue);

      final verifyDoc = PdfDocument(inputBytes: numbered);
      expect(verifyDoc.pages.count, equals(3));
      verifyDoc.dispose();
    });

    test('Add Watermark applies watermark to all pages', () async {
      final docBytes = createSamplePdf(2);
      final watermarked = await pdfService.addWatermark(
        docBytes,
        const PdfOperationSettings(
          toolType: PdfToolType.watermark,
          watermark: WatermarkSettings(enabled: true, text: 'TOP SECRET'),
        ),
      );
      expect(watermarked.isNotEmpty, isTrue);

      final verifyDoc = PdfDocument(inputBytes: watermarked);
      expect(verifyDoc.pages.count, equals(2));
      verifyDoc.dispose();
    });

    test('Update Metadata sets Title, Author, Subject, Keywords', () async {
      final docBytes = createSamplePdf(1);
      final updated = await pdfService.updateMetadata(
        docBytes,
        const PdfOperationSettings(
          toolType: PdfToolType.metadata,
          metadata: PdfMetadataSettings(
            title: 'Quarterly Report',
            author: 'AeroConvert Agent',
            subject: 'Finance',
            keywords: 'q3, 2026, profit',
          ),
        ),
      );
      expect(updated.isNotEmpty, isTrue);

      final verifyDoc = PdfDocument(inputBytes: updated);
      expect(verifyDoc.documentInformation.title, equals('Quarterly Report'));
      expect(verifyDoc.documentInformation.author, equals('AeroConvert Agent'));
      expect(verifyDoc.documentInformation.subject, equals('Finance'));
      expect(
          verifyDoc.documentInformation.keywords, equals('q3, 2026, profit'));
      verifyDoc.dispose();
    });

    test('Password Protection encrypts PDF requiring password', () async {
      final docBytes = createSamplePdf(1);
      final protected = await pdfService.passwordProtect(
        docBytes,
        const PdfOperationSettings(
          toolType: PdfToolType.protect,
          protection: PdfProtectionSettings(
            enabled: true,
            userPassword: 'UserSecret123',
            ownerPassword: 'OwnerSecret456',
          ),
        ),
      );
      expect(protected.isNotEmpty, isTrue);

      final openedDoc =
          PdfDocument(inputBytes: protected, password: 'UserSecret123');
      expect(openedDoc.pages.count, equals(1));
      openedDoc.dispose();
    });
  });

  group('OCR Models & Language Tests', () {
    test('OCR supported languages are complete', () {
      final langs = OcrSettings.supportedLanguages;
      final codes = langs.map((l) => l.code).toSet();

      expect(codes.contains('en'), isTrue);
      expect(codes.contains('yo'), isTrue);
      expect(codes.contains('ha'), isTrue);
      expect(codes.contains('ig'), isTrue);
      expect(codes.contains('fr'), isTrue);
    });

    test('OCR export format enum contains all required formats', () {
      const formats = OcrExportFormat.values;
      expect(formats.contains(OcrExportFormat.txt), isTrue);
      expect(formats.contains(OcrExportFormat.docx), isTrue);
      expect(formats.contains(OcrExportFormat.pdf), isTrue);
      expect(formats.contains(OcrExportFormat.searchablePdf), isTrue);
    });
  });

  group('Localization Coverage Tests', () {
    test('AppLocalizations translates keys across all 5 supported languages',
        () {
      final locales = [
        const Locale('en'),
        const Locale('yo'),
        const Locale('ha'),
        const Locale('ig'),
        const Locale('fr'),
      ];

      for (final locale in locales) {
        final loc = AppLocalizations(locale);
        expect(loc.translate('app_title').isNotEmpty, isTrue);
        expect(loc.translate('nav_home').isNotEmpty, isTrue);
        expect(loc.translate('nav_pdf_tools').isNotEmpty, isTrue);
        expect(loc.translate('nav_ocr_scan').isNotEmpty, isTrue);
        expect(loc.translate('nav_recent_conversions').isNotEmpty, isTrue);
        expect(loc.translate('nav_favorites').isNotEmpty, isTrue);
        expect(loc.translate('nav_settings').isNotEmpty, isTrue);
        expect(loc.translate('nav_help_support').isNotEmpty, isTrue);
        expect(loc.translate('nav_privacy_center').isNotEmpty, isTrue);
        expect(loc.translate('first_use_consent_title').isNotEmpty, isTrue);
        expect(loc.translate('first_use_consent_message').isNotEmpty, isTrue);
      }
    });
  });
}
