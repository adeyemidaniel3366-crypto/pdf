import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:aeroconvert/services/conversion_service.dart';
import 'package:path/path.dart' as p;

class FakePathProviderPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final Directory tempDir;
  FakePathProviderPlatform(this.tempDir);

  @override
  Future<String?> getApplicationDocumentsPath() async {
    return tempDir.path;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testDocsDir;

  setUp(() async {
    testDocsDir = await Directory.systemTemp.createTemp('aeroconvert_test_');
    PathProviderPlatform.instance = FakePathProviderPlatform(testDocsDir);
  });

  tearDown(() async {
    if (await testDocsDir.exists()) {
      await testDocsDir.delete(recursive: true);
    }
  });

  group('Persistent Storage & Path Validation Tests', () {
    test('saveConvertedPdf writes to persistent converted/ directory and existsSync is true', () async {
      final sampleBytes = Uint8List.fromList([1, 2, 3, 4, 5, 37, 80, 68, 70]); // %PDF
      final savedPath = await ConversionService.saveConvertedPdf(
        bytes: sampleBytes,
        baseName: 'invoice_march',
        extension: 'pdf',
      );

      // Verify absolute path without file://
      expect(savedPath.startsWith('file://'), isFalse);
      expect(p.isAbsolute(savedPath), isTrue);
      expect(savedPath.contains('converted'), isTrue);
      expect(savedPath.endsWith('invoice_march.pdf'), isTrue);

      // Verify File(path).existsSync() immediately after conversion
      final file = File(savedPath);
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync(), equals(sampleBytes.length));
    });

    test('Sanitizes illegal filename characters across mobile platforms', () async {
      final sampleBytes = Uint8List.fromList([10, 20, 30]);
      final savedPath = await ConversionService.saveConvertedPdf(
        bytes: sampleBytes,
        baseName: 'report:2026/10*11?final<draft>|"test"',
        extension: 'pdf',
      );

      final baseName = p.basename(savedPath);
      expect(baseName.contains(':'), isFalse);
      expect(baseName.contains('/'), isFalse);
      expect(baseName.contains('\\'), isFalse);
      expect(baseName.contains('*'), isFalse);
      expect(baseName.contains('?'), isFalse);
      expect(baseName.contains('<'), isFalse);
      expect(baseName.contains('>'), isFalse);
      expect(baseName.contains('|'), isFalse);
      expect(baseName.contains('"'), isFalse);
      expect(baseName.endsWith('.pdf'), isTrue);

      expect(File(savedPath).existsSync(), isTrue);
    });

    test('Converting twice with the same source name keeps both files (no silent overwrite)', () async {
      final bytes1 = Uint8List.fromList([1, 2, 3]);
      final bytes2 = Uint8List.fromList([4, 5, 6, 7]);

      final path1 = await ConversionService.saveConvertedPdf(
        bytes: bytes1,
        baseName: 'statement',
        extension: 'pdf',
      );

      final path2 = await ConversionService.saveConvertedPdf(
        bytes: bytes2,
        baseName: 'statement',
        extension: 'pdf',
      );

      final path3 = await ConversionService.saveConvertedPdf(
        bytes: bytes2,
        baseName: 'statement',
        extension: 'pdf',
      );

      expect(path1, isNot(equals(path2)));
      expect(path2, isNot(equals(path3)));
      expect(p.basename(path1), equals('statement.pdf'));
      expect(p.basename(path2), equals('statement (2).pdf'));
      expect(p.basename(path3), equals('statement (3).pdf'));

      // Both files exist concurrently on disk
      expect(File(path1).existsSync(), isTrue);
      expect(File(path2).existsSync(), isTrue);
      expect(File(path3).existsSync(), isTrue);

      expect(File(path1).lengthSync(), equals(3));
      expect(File(path2).lengthSync(), equals(4));
    });

    test('getRecentConvertedFiles scans output directory and returns persisted files', () async {
      final bytes = Uint8List.fromList([99, 100]);
      await ConversionService.saveConvertedPdf(
        bytes: bytes,
        baseName: 'first_doc',
        extension: 'pdf',
      );
      await Future.delayed(const Duration(milliseconds: 20));
      await ConversionService.saveConvertedPdf(
        bytes: bytes,
        baseName: 'second_doc',
        extension: 'pdf',
      );

      final files = await ConversionService.getRecentConvertedFiles();
      expect(files.length, equals(2));
      final names = files.map((f) => p.basename(f.path)).toList();
      expect(names.contains('first_doc.pdf'), isTrue);
      expect(names.contains('second_doc.pdf'), isTrue);
      expect(files.first.existsSync(), isTrue);
    });

    test('deleteConvertedFile removes file from persistent storage', () async {
      final bytes = Uint8List.fromList([42]);
      final savedPath = await ConversionService.saveConvertedPdf(
        bytes: bytes,
        baseName: 'to_delete',
        extension: 'pdf',
      );

      expect(File(savedPath).existsSync(), isTrue);
      final deleted = await ConversionService.deleteConvertedFile(savedPath);
      expect(deleted, isTrue);
      expect(File(savedPath).existsSync(), isFalse);
    });

    test('saveConvertedPdf writes to custom storage path when configured', () async {
      final customDir = await Directory.systemTemp.createTemp('aeroconvert_custom_');
      try {
        ConversionService.setConfiguredStoragePath(customDir.path);

        final bytes = Uint8List.fromList([50, 60, 70]);
        final savedPath = await ConversionService.saveConvertedPdf(
          bytes: bytes,
          baseName: 'custom_saved_file',
          extension: 'pdf',
        );

        expect(savedPath.startsWith(customDir.path), isTrue);
        expect(File(savedPath).existsSync(), isTrue);
        expect(File(savedPath).lengthSync(), equals(3));

        final storageLocation = await ConversionService.getStorageLocationPath();
        expect(storageLocation, equals(customDir.path));
      } finally {
        ConversionService.setConfiguredStoragePath(null);
        if (await customDir.exists()) {
          await customDir.delete(recursive: true);
        }
      }
    });
  });
}
