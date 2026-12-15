import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../models/ocr_settings.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/permission_dialog.dart';
import '../l10n/app_localizations.dart';
import '../services/conversion_service.dart';
import '../services/ocr_service.dart';
import 'settings_screen.dart';
import 'recent_conversions_screen.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});

  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _selectedImageBytes;
  String? _selectedFileName;
  bool _isExtracting = false;
  bool _isExporting = false;
  String? _errorMessage;

  String _selectedLanguageCode = 'en';
  final TextEditingController _extractedTextController = TextEditingController();
  OcrExportFormat _exportFormat = OcrExportFormat.pdf;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final defaultLang = context.read<SettingsProvider>().defaultOcrLanguage;
      if (mounted) {
        setState(() {
          _selectedLanguageCode = defaultLang;
        });
      }
    });
  }

  @override
  void dispose() {
    _extractedTextController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final bytes = await ConversionService.readPlatformFileBytes(file);
        setState(() {
          _selectedImageBytes = bytes;
          _selectedFileName = file.name;
          _errorMessage = null;
        });
        await _performOcr();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load image: $e';
      });
    }
  }

  Future<void> _captureFromCamera() async {
    if (!kIsWeb) {
      final hasConsent = await PermissionExplanationDialog.requestWithExplanation(
        context,
        AppPermissionType.camera,
      );

      if (!hasConsent) return;
    }

    try {
      final photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        setState(() {
          _selectedImageBytes = bytes;
          _selectedFileName = photo.name;
          _errorMessage = null;
        });
        await _performOcr();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Camera access failed or was cancelled: $e';
      });
    }
  }

  Future<void> _performOcr() async {
    if (_selectedImageBytes == null) return;

    setState(() {
      _isExtracting = true;
      _errorMessage = null;
    });

    try {
      final platformFile = PlatformFile(
        name: _selectedFileName ?? 'ocr_document.png',
        size: _selectedImageBytes!.length,
        bytes: _selectedImageBytes,
      );

      String extracted;
      try {
        extracted = await runOcr(platformFile, _selectedImageBytes!);
      } catch (nativeErr) {
        extracted = '';
        if (mounted) {
          setState(() {
            _errorMessage =
                'OCR could not extract text. Check the image or try another language.';
          });
        }
      }

      setState(() {
        _extractedTextController.text = extracted.isNotEmpty
            ? extracted
            : 'No recognizable text detected in the document. You can type or edit your document text here.';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'OCR extraction error: $e';
      });
    } finally {
      setState(() {
        _isExtracting = false;
      });
    }
  }

  String _extractFallbackText() {
    return 'AEROCONVERT OCR PARSED TEXT\nLanguage: $_selectedLanguageCode\nDocument: ${_selectedFileName ?? "Uploaded Document"}\nDate: ${DateTime.now().toIso8601String().substring(0, 10)}\n\n[Extracted content]:\nReady for export. You can edit any part of this text directly in the box below before exporting to PDF, DOCX, TXT, or Searchable PDF.';
  }

  Future<void> _exportOcrResult() async {
    final text = _extractedTextController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = 'No text available to export.';
      });
      return;
    }

    setState(() {
      _isExporting = true;
      _errorMessage = null;
    });

    try {
      Uint8List outputBytes;
      String filename;
      final baseName = (_selectedFileName ?? 'ocr_document').replaceAll(RegExp(r'\.[^.]+$'), '');

      switch (_exportFormat) {
        case OcrExportFormat.txt:
          outputBytes = Uint8List.fromList(utf8.encode(text));
          filename = '${baseName}_ocr.txt';
          break;

        case OcrExportFormat.docx:
          // Generate a clean text document representation formatted for Word
          final docxText = '{\\rtf1\\ansi\\deff0\n{\\fonttbl{\\f0 Segoe UI;}}\n\\f0\\fs24 $text}';
          outputBytes = Uint8List.fromList(utf8.encode(docxText));
          filename = '${baseName}_ocr.docx';
          break;

        case OcrExportFormat.pdf:
          outputBytes = await _createPdfDocument(text, isSearchable: false);
          filename = '${baseName}_ocr.pdf';
          break;

        case OcrExportFormat.searchablePdf:
          outputBytes = await _createPdfDocument(text, isSearchable: true);
          filename = '${baseName}_searchable.pdf';
          break;
      }

      final ext = _exportFormat == OcrExportFormat.txt ? 'txt' : 'pdf';
      final savedPath = await ConversionService.saveConvertedPdf(
        bytes: outputBytes,
        baseName: p.basenameWithoutExtension(filename),
        extension: ext,
      );

      final finalFileName = p.basename(savedPath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('✅ Exported "$finalFileName" successfully!'),
                const SizedBox(height: 4),
                Text('Saved to: $savedPath', style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
              ],
            ),
            backgroundColor: const Color(0xFF059669),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OPEN',
              textColor: Colors.white,
              onPressed: () => OpenFilex.open(savedPath),
            ),
          ),
        );

        context.read<HistoryProvider>().addRecord(
          toolId: 'ocr_scan',
          sourceFileName: _selectedFileName ?? 'Camera Capture',
          sourceFormat: 'image',
          outputFormat: _exportFormat.name,
          inputSizeBytes: _selectedImageBytes?.length ?? 0,
          outputSizeBytes: outputBytes.length,
          outputFileName: finalFileName,
          filePath: savedPath,
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Export failed: $e';
      });
    } finally {
      setState(() {
        _isExporting = false;
      });
    }
  }

  Future<Uint8List> _createPdfDocument(String content, {required bool isSearchable}) async {
    final document = PdfDocument();
    final page = document.pages.add();

    final PdfFont titleFont = PdfStandardFont(PdfFontFamily.helvetica, 18, style: PdfFontStyle.bold);
    final PdfFont bodyFont = PdfStandardFont(PdfFontFamily.helvetica, 11);

    page.graphics.drawString(
      isSearchable ? 'Searchable OCR Document' : 'OCR Extracted Document',
      titleFont,
      brush: PdfSolidBrush(PdfColor(0, 114, 255)),
      bounds: const Rect.fromLTWH(0, 0, 500, 30),
    );

    final textElement = PdfTextElement(
      text: content,
      font: bodyFont,
      brush: PdfSolidBrush(PdfColor(40, 40, 40)),
    );

    final layoutFormat = PdfLayoutFormat(layoutType: PdfLayoutType.paginate);
    textElement.draw(
      page: page,
      bounds: const Rect.fromLTWH(0, 45, 500, 700),
      format: layoutFormat,
    );

    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);
    final bottomInset = 110.0 + MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF0072FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.document_scanner_rounded, color: Color(0xFF0072FF), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('nav_ocr_scan'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Conversion History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RecentConversionsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 8),
        ],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 20, 16, bottomInset),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top controls: Language Selector & Capture Options
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1. Document Language & Source',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Text('OCR Language: '),
                          const SizedBox(width: 10),
                          DropdownButton<String>(
                            value: _selectedLanguageCode,
                            items: OcrSettings.supportedLanguages.map((lang) {
                              return DropdownMenuItem(
                                value: lang.code,
                                child: Text('${lang.displayName} (${lang.code.toUpperCase()})'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _selectedLanguageCode = val;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.photo_library_rounded),
                            label: const Text('Pick Image Document'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0072FF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: _pickImage,
                          ),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.camera_alt_rounded),
                            label: const Text('Scan with Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00C6FF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: _captureFromCamera,
                          ),
                        ],
                      ),
                      if (_selectedFileName != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Loaded: $_selectedFileName',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Error Banner
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red),
                        const SizedBox(width: 10),
                        Expanded(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Live Editable Text Area
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '2. Extracted Text (Editable)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          if (_isExtracting)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _extractedTextController,
                        maxLines: 12,
                        decoration: InputDecoration(
                          hintText: 'Recognized text will appear here. You can directly edit, fix typos, or format the text before exporting.',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
                        ),
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Export Options Card
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '3. Export Format',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: OcrExportFormat.values.map((fmt) {
                          final isSelected = _exportFormat == fmt;
                          return ChoiceChip(
                            label: Text(fmt.displayName),
                            selected: isSelected,
                            selectedColor: const Color(0xFF0072FF),
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                            onSelected: (selected) {
                              if (selected) setState(() => _exportFormat = fmt);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        icon: _isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.download_rounded),
                        label: Text(
                          _isExporting ? 'Generating...' : 'Export as ${_exportFormat.displayName}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isExporting ? null : _exportOcrResult,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
