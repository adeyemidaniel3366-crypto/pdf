enum OcrExportFormat {
  txt('Plain Text (.txt)'),
  docx('Word Document (.docx)'),
  pdf('Standard PDF (.pdf)'),
  searchablePdf('Searchable PDF (.pdf)');

  final String displayName;
  const OcrExportFormat(this.displayName);
}

enum OcrLanguage {
  english('English', 'en'),
  french('French', 'fr'),
  spanish('Spanish', 'es'),
  german('German', 'de'),
  yoruba('Yorùbá', 'yo'),
  hausa('Hausa', 'ha'),
  igbo('Igbo', 'ig');

  final String displayName;
  final String code;
  const OcrLanguage(this.displayName, this.code);
}

class OcrSettings {
  static List<OcrLanguage> get supportedLanguages => OcrLanguage.values;

  final OcrLanguage language;
  final OcrExportFormat exportFormat;
  final String extractedText;
  final bool autoCopy;
  final bool enableSpellCheck;

  const OcrSettings({
    this.language = OcrLanguage.english,
    this.exportFormat = OcrExportFormat.txt,
    this.extractedText = '',
    this.autoCopy = false,
    this.enableSpellCheck = false,
  });

  OcrSettings copyWith({
    OcrLanguage? language,
    OcrExportFormat? exportFormat,
    String? extractedText,
    bool? autoCopy,
    bool? enableSpellCheck,
  }) {
    return OcrSettings(
      language: language ?? this.language,
      exportFormat: exportFormat ?? this.exportFormat,
      extractedText: extractedText ?? this.extractedText,
      autoCopy: autoCopy ?? this.autoCopy,
      enableSpellCheck: enableSpellCheck ?? this.enableSpellCheck,
    );
  }
}
