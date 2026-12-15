import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/watermark_settings.dart';
import '../services/conversion_service.dart';
import '../services/ocr_service_web.dart'
    if (dart.library.io) '../services/ocr_service_native.dart';
import '../services/saf_storage_service.dart';

class SettingsProvider extends ChangeNotifier {
  SharedPreferences? _prefs;
  bool _initialized = false;

  bool _isDarkMode = true;
  ThemeMode _themeMode = ThemeMode.dark;
  String _languageCode = 'en';
  bool _hasAcceptedConsent = false;
  Set<String> _favoriteTools = {'pdf_to_word', 'image_to_pdf', 'merge_pdf'};
  String _defaultWatermark = 'AeroConvert';
  bool _defaultCompressionEnabled = false;
  String _defaultCompression = 'medium';
  WatermarkPosition _defaultWatermarkPosition = WatermarkPosition.bottomRight;
  String _defaultOutputFormat = 'PDF';
  String _defaultOcrLanguage = 'en';
  bool _autoDeleteTempFiles = true;
  String? _customStoragePath;
  String? _customOcrApiKey;
  late final Future<void> _initialization;

  SettingsProvider() {
    _initialization = _initPrefs();
  }

  Future<void> ensureInitialized() => _initialization;

  bool get isDarkMode => _themeMode == ThemeMode.system
      ? WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark
      : _isDarkMode;
  ThemeMode get themeMode => _themeMode;
  String get languageCode => _languageCode;
  Locale get currentLocale => Locale(_languageCode);
  bool get hasAcceptedConsent => _hasAcceptedConsent;
  Set<String> get favoriteTools => Set.unmodifiable(_favoriteTools);
  String get defaultWatermark => _defaultWatermark;
  bool get defaultCompressionEnabled => _defaultCompressionEnabled;
  String get defaultCompression => _defaultCompression;
  WatermarkPosition get defaultWatermarkPosition => _defaultWatermarkPosition;
  String get defaultOutputFormat => _defaultOutputFormat;
  String get defaultOcrLanguage => _defaultOcrLanguage;
  bool get autoDeleteTempFiles => _autoDeleteTempFiles;
  String? get customStoragePath => _customStoragePath;
  bool get hasCustomStoragePath =>
      _customStoragePath != null && _customStoragePath!.isNotEmpty;
  String? get customOcrApiKey => _customOcrApiKey;
  bool get hasCustomOcrApiKey =>
      _customOcrApiKey != null && _customOcrApiKey!.isNotEmpty;
  bool get isInitialized => _initialized;

  Future<void> _initPrefs() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final savedThemeMode = _prefs?.getString('themeMode');
      if (savedThemeMode == 'system') {
        _themeMode = ThemeMode.system;
        _isDarkMode =
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
      } else if (savedThemeMode == 'light') {
        _themeMode = ThemeMode.light;
        _isDarkMode = false;
      } else if (savedThemeMode == 'dark') {
        _themeMode = ThemeMode.dark;
        _isDarkMode = true;
      } else {
        _isDarkMode = _prefs?.getBool('isDarkMode') ?? true;
        _themeMode = _isDarkMode ? ThemeMode.dark : ThemeMode.light;
      }
      _languageCode = _prefs?.getString('languageCode') ?? 'en';
      if (!['en', 'yo', 'ha', 'ig', 'fr'].contains(_languageCode)) {
        _languageCode = 'en';
      }

      _hasAcceptedConsent = _prefs?.getBool('hasAcceptedConsent') ?? false;

      final favs = _prefs?.getStringList('favoriteTools');
      if (favs != null) {
        _favoriteTools = favs.toSet();
      }

      _defaultWatermark =
          _prefs?.getString('defaultWatermark') ?? 'AeroConvert';
      _defaultCompressionEnabled =
          _prefs?.getBool('defaultCompressionEnabled') ?? false;
      _defaultCompression = _prefs?.getString('defaultCompression') ?? 'medium';
      if (!['low', 'medium', 'high'].contains(_defaultCompression)) {
        _defaultCompression = 'medium';
      }

      // Safe recovery for out-of-range or corrupt watermark position
      final posIndex = _prefs?.getInt('defaultWatermarkPosition');
      if (posIndex != null &&
          posIndex >= 0 &&
          posIndex < WatermarkPosition.values.length) {
        _defaultWatermarkPosition = WatermarkPosition.values[posIndex];
      } else {
        _defaultWatermarkPosition = WatermarkPosition.bottomRight;
      }

      _defaultOutputFormat = _prefs?.getString('defaultOutputFormat') ?? 'PDF';
      _defaultOcrLanguage = _prefs?.getString('defaultOcrLanguage') ?? 'en';

      _autoDeleteTempFiles = _prefs?.getBool('autoDeleteTempFiles') ?? true;
      _customOcrApiKey = _prefs?.getString('customOcrApiKey');
      setCustomOcrApiKey(_customOcrApiKey);
      _customStoragePath = _prefs?.getString('customStoragePath');
      final selectedFolder = await SafStorageService.getSelectedFolder();
      if (selectedFolder != null) {
        _customStoragePath = selectedFolder['uri'];
        await _prefs?.setString('customStoragePath', _customStoragePath!);
      }
      ConversionService.setConfiguredStoragePath(_customStoragePath);
    } catch (e) {
      debugPrint('Error initializing SettingsProvider, resetting safely: $e');
      _isDarkMode = true;
      _languageCode = 'en';
      _defaultWatermarkPosition = WatermarkPosition.bottomRight;
      _defaultCompression = 'medium';
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    await _initialization;
    _isDarkMode = value;
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    await _prefs?.setBool('isDarkMode', value);
    await _prefs?.setString('themeMode', value ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _initialization;
    _themeMode = mode;
    _isDarkMode = mode == ThemeMode.dark;
    await _prefs?.setBool('isDarkMode', _isDarkMode);
    await _prefs?.setString(
      'themeMode',
      switch (mode) {
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
      },
    );
    notifyListeners();
  }

  Future<void> setLanguageCode(String code) async {
    await _initialization;
    if (['en', 'yo', 'ha', 'ig', 'fr'].contains(code)) {
      _languageCode = code;
      await _prefs?.setString('languageCode', code);
      notifyListeners();
    }
  }

  Future<void> setConsentAccepted(bool value) async {
    await _initialization;
    _hasAcceptedConsent = value;
    await _prefs?.setBool('hasAcceptedConsent', value);
    notifyListeners();
  }

  Future<void> toggleFavorite(String toolId) async {
    await _initialization;
    if (_favoriteTools.contains(toolId)) {
      _favoriteTools.remove(toolId);
    } else {
      _favoriteTools.add(toolId);
    }
    await _prefs?.setStringList('favoriteTools', _favoriteTools.toList());
    notifyListeners();
  }

  Future<void> toggleFavoriteTool(String toolId) => toggleFavorite(toolId);

  bool isFavorite(String toolId) => _favoriteTools.contains(toolId);

  Future<void> setDefaultWatermark(String value) async {
    _defaultWatermark = value;
    await _prefs?.setString('defaultWatermark', value);
    notifyListeners();
  }

  Future<void> setDefaultCompression(String level) async {
    _defaultCompression = level;
    await _prefs?.setString('defaultCompression', level);
    notifyListeners();
  }

  Future<void> setDefaultCompressionEnabled(bool value) async {
    _defaultCompressionEnabled = value;
    await _prefs?.setBool('defaultCompressionEnabled', value);
    notifyListeners();
  }

  Future<void> setDefaultWatermarkPosition(WatermarkPosition value) async {
    _defaultWatermarkPosition = value;
    await _prefs?.setInt('defaultWatermarkPosition', value.index);
    notifyListeners();
  }

  Future<void> setDefaultOutputFormat(String value) async {
    _defaultOutputFormat = value;
    await _prefs?.setString('defaultOutputFormat', value);
    notifyListeners();
  }

  Future<void> setDefaultOcrLanguage(String value) async {
    _defaultOcrLanguage = value;
    await _prefs?.setString('defaultOcrLanguage', value);
    notifyListeners();
  }

  Future<void> setAutoDeleteTempFiles(bool value) async {
    await _initialization;
    _autoDeleteTempFiles = value;
    await _prefs?.setBool('autoDeleteTempFiles', value);
    notifyListeners();
  }

  Future<void> setCustomOcrKey(String? key) async {
    await _initialization;
    final trimmed = key?.trim();
    _customOcrApiKey = (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
    setCustomOcrApiKey(_customOcrApiKey);
    if (_customOcrApiKey == null) {
      await _prefs?.remove('customOcrApiKey');
    } else {
      await _prefs?.setString('customOcrApiKey', _customOcrApiKey!);
    }
    notifyListeners();
  }

  Future<void> setCustomStoragePath(String? path) async {
    if ((path == null || path.isEmpty) && SafStorageService.isSupported) {
      await SafStorageService.clearSelectedFolder();
    }
    _customStoragePath = path;
    ConversionService.setConfiguredStoragePath(path);
    if (path == null || path.isEmpty) {
      await _prefs?.remove('customStoragePath');
    } else {
      await _prefs?.setString('customStoragePath', path);
    }
    notifyListeners();
  }

  Future<String?> pickCustomStoragePath() async {
    if (SafStorageService.isSupported) {
      final selectedFolder = await SafStorageService.pickFolder();
      final uri = selectedFolder?['uri'];
      if (uri == null || uri.isEmpty) return null;
      await setCustomStoragePath(uri);
      return selectedFolder?['name'] ?? uri;
    }

    try {
      final selectedDirectory = await FilePicker.platform.getDirectoryPath();
      if (selectedDirectory != null && selectedDirectory.isNotEmpty) {
        await setCustomStoragePath(selectedDirectory);
        return selectedDirectory;
      }
    } catch (e) {
      debugPrint('Error picking custom storage directory: $e');
    }
    return null;
  }

  Future<void> requestInitialSafAccess() async {
    await _initialization;
    if (!SafStorageService.isSupported ||
        (SafStorageService.isTreeUri(_customStoragePath))) {
      return;
    }

    const promptKey = 'initialSafAccessRequested';
    if (_prefs?.getBool(promptKey) ?? false) return;
    await _prefs?.setBool(promptKey, true);
    await pickCustomStoragePath();
  }

  Future<void> resetStoragePathToDefault() async {
    await setCustomStoragePath(null);
  }

  Future<void> resetAllSettings() async {
    if (SafStorageService.isSupported) {
      await SafStorageService.clearSelectedFolder();
    }
    await _prefs?.clear();
    await _initPrefs();
  }

  String exportSettingsJson() {
    return jsonEncode({
      'isDarkMode': _isDarkMode,
      'languageCode': _languageCode,
      'defaultWatermark': _defaultWatermark,
      'defaultCompression': _defaultCompression,
      'defaultCompressionEnabled': _defaultCompressionEnabled,
      'defaultWatermarkPosition': _defaultWatermarkPosition.name,
      'defaultOutputFormat': _defaultOutputFormat,
      'defaultOcrLanguage': _defaultOcrLanguage,
      'autoDeleteTempFiles': _autoDeleteTempFiles,
      'customStoragePath': _customStoragePath,
      'favoriteTools': _favoriteTools.toList(),
    });
  }
}
