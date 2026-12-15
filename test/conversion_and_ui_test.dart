import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aeroconvert/models/convert_tool.dart';
import 'package:aeroconvert/models/watermark_settings.dart';
import 'package:aeroconvert/models/compression_settings.dart';
import 'package:aeroconvert/models/pdf_protection_settings.dart';
import 'package:aeroconvert/providers/settings_provider.dart';
import 'package:aeroconvert/providers/share_intent_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConvertTool Tests', () {
    test('All tools are defined and have valid configuration', () {
      final tools = ConvertTool.all;
      expect(tools.isNotEmpty, isTrue);

      final ids = tools.map((t) => t.id).toSet();
      expect(ids.contains('pdf-to-image'), isTrue);
      expect(ids.contains('image-to-pdf'), isTrue);
      expect(ids.contains('pdf-docx'), isTrue);
      expect(ids.contains('epub-pdf'), isTrue);
      expect(ids.contains('merge-pdf'), isTrue);
      expect(ids.contains('heic-jpg'), isTrue);

      for (final tool in tools) {
        expect(tool.title.isNotEmpty, isTrue);
        expect(tool.description.isNotEmpty, isTrue);
        expect(tool.formats.isNotEmpty, isTrue);
        expect(tool.accept.isNotEmpty, isTrue);
      }
    });
  });

  group('Settings Models Tests', () {
    test('WatermarkSettings copies and handles positions correctly', () {
      const defaultWm = WatermarkSettings.disabled;
      expect(defaultWm.enabled, isFalse);

      final activeWm = defaultWm.copyWith(
        enabled: true,
        text: 'Confidential',
        position: WatermarkPosition.diagonal,
      );

      expect(activeWm.enabled, isTrue);
      expect(activeWm.text, equals('Confidential'));
      expect(activeWm.position, equals(WatermarkPosition.diagonal));
    });

    test('CompressionSettings calculates target bytes correctly', () {
      const comp = CompressionSettings(enabled: true, targetKilobytes: 2048);
      expect(comp.enabled, isTrue);
      expect(comp.targetBytes, equals(2048 * 1024));
      expect(comp.targetMegabytes, equals(2.0));
    });

    test('PdfProtectionSettings defaults and copyWith', () {
      const prot = PdfProtectionSettings.disabled;
      expect(prot.enabled, isFalse);

      final activeProt = prot.copyWith(
        enabled: true,
        userPassword: 'secretUser',
        ownerPassword: 'secretOwner',
      );
      expect(activeProt.enabled, isTrue);
      expect(activeProt.userPassword, equals('secretUser'));
      expect(activeProt.ownerPassword, equals('secretOwner'));
    });
  });

  group('SettingsProvider Tests', () {
    test('SettingsProvider toggles dark mode correctly', () async {
      SharedPreferences.setMockInitialValues({'isDarkMode': true});
      final provider = SettingsProvider();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(provider.isDarkMode, isTrue);

      await provider.setDarkMode(false);
      expect(provider.isDarkMode, isFalse);

      await provider.setDarkMode(true);
      expect(provider.isDarkMode, isTrue);
    });
  });

  group('ShareIntentProvider Tests', () {
    test('stores a shared conversion selection for one-time consumption', () {
      final provider = ShareIntentProvider();
      final files = [
        PlatformFile(
            name: 'photo.jpg', size: 3, bytes: Uint8List.fromList([1, 2, 3])),
      ];

      provider.selectConversion(
        files: files,
        tool: ConvertTool.all.firstWhere((tool) => tool.id == 'image-to-pdf'),
      );

      final selection = provider.takeSelection();
      expect(selection?.files, same(files));
      expect(selection?.tool.id, 'image-to-pdf');
      expect(provider.takeSelection(), isNull);
    });
  });
}
