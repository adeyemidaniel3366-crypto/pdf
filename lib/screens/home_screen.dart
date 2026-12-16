import '../platform/platform_image.dart';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import '../widgets/tool_card.dart';
import '../widgets/upload_zone.dart';
import '../widgets/convert_button.dart';
import '../widgets/loading_view.dart';
import '../widgets/success_view.dart';
import '../widgets/storage_location_sheet.dart';
import '../models/compression_settings.dart';
import '../models/convert_tool.dart';
import '../models/watermark_settings.dart';
import '../models/pdf_protection_settings.dart';
import '../services/conversion_service.dart';
import '../providers/settings_provider.dart';
import '../providers/history_provider.dart';
import '../providers/share_intent_provider.dart';
import '../widgets/vibrant_icon_button.dart';
import '../widgets/app_motion.dart';
import 'settings_screen.dart';
import 'recent_conversions_screen.dart';
import 'package:provider/provider.dart';

enum ConvertPhase { idle, converting, done }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _uploadSectionKey = GlobalKey();
  ShareIntentProvider? _shareIntentProvider;

  ConvertTool? _selectedTool;
  List<PlatformFile> _files = [];
  List<ConversionResult> _results = [];
  String? _selectedFormat;
  ConvertPhase _phase = ConvertPhase.idle;
  late AnimationController _bgController;
  ConversionProgress? _progress;
  CancellationToken? _cancelToken;
  String _outputFileName = '';
  bool _isDragging = false;
  CompressionSettings _compression = CompressionSettings.disabled;
  WatermarkSettings _watermark = WatermarkSettings.disabled;
  PdfProtectionSettings _protection = PdfProtectionSettings.disabled;
  final Map<PlatformFile, int> _rotations = {};

  @override
  void initState() {
    super.initState();
    _shareIntentProvider = context.read<ShareIntentProvider>();
    _shareIntentProvider!.addListener(_consumeShareSelection);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _consumeShareSelection();
    });
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _shareIntentProvider?.removeListener(_consumeShareSelection);
    _scrollController.dispose();
    _bgController.dispose();
    super.dispose();
  }

  void _consumeShareSelection() {
    final selection = context.read<ShareIntentProvider>().takeSelection();
    if (selection == null || !mounted) return;

    final settings = context.read<SettingsProvider>();
    setState(() {
      _selectedTool = selection.tool;
      _files = selection.files;
      _results = [];
      _selectedFormat = selection.preferredFormat ??
          _suggestFormatForFiles(selection.tool, selection.files) ??
          selection.tool.formats.first;
      _phase = ConvertPhase.idle;
      _outputFileName = '';
      _compression = settings.defaultCompressionEnabled
          ? const CompressionSettings(enabled: true, targetKilobytes: 2048)
          : CompressionSettings.disabled;
      _watermark = WatermarkSettings(
        enabled: settings.defaultWatermark.isNotEmpty,
        text: settings.defaultWatermark.isEmpty
            ? 'AeroConvert'
            : settings.defaultWatermark,
        position: settings.defaultWatermarkPosition,
      );
      _protection = PdfProtectionSettings.disabled;
      _rotations.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _uploadSectionKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  void _onToolSelected(ConvertTool tool) {
    if (!tool.isAvailable) {
      _showInfo(
          tool.availabilityNote ?? 'This converter is not available yet.');
      return;
    }

    final settings = context.read<SettingsProvider>();
    setState(() {
      _selectedTool = tool;
      _files = [];
      _results = [];
      _selectedFormat = tool.formats.first;
      _phase = ConvertPhase.idle;
      _outputFileName = '';
      _compression = settings.defaultCompressionEnabled
          ? const CompressionSettings(enabled: true, targetKilobytes: 2048)
          : CompressionSettings.disabled;
      _watermark = WatermarkSettings(
        enabled: settings.defaultWatermark.isNotEmpty,
        text: settings.defaultWatermark.isNotEmpty
            ? settings.defaultWatermark
            : 'AeroConvert',
        position: settings.defaultWatermarkPosition,
      );
      _protection = PdfProtectionSettings.disabled;
      _rotations.clear();
    });

    // Automatically scroll to the document upload / input section
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_uploadSectionKey.currentContext != null) {
        Scrollable.ensureVisible(
          _uploadSectionKey.currentContext!,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
          alignment: 0.05,
        );
      } else if (_scrollController.hasClients) {
        _scrollController.animateTo(
          420.0,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _onFilesSelected(List<PlatformFile> files) {
    final tool = _selectedTool;
    if (tool == null) return;

    final unique = <PlatformFile>[];
    var duplicateCount = 0;
    for (final file in files) {
      final isDuplicate = unique.any((existing) {
        if (existing.path != null &&
            file.path != null &&
            existing.path!.isNotEmpty &&
            file.path!.isNotEmpty) {
          return existing.path == file.path;
        }
        return existing.name == file.name && existing.size == file.size;
      });
      if (isDuplicate) {
        duplicateCount++;
      } else {
        unique.add(file);
      }
    }
    files = unique;

    if (duplicateCount > 0) {
      _showInfo(
        '$duplicateCount duplicate ${duplicateCount == 1 ? 'file was' : 'files were'} skipped.',
      );
    }

    final allowed = tool.accept
        .split(',')
        .map(
            (extension) => extension.trim().toLowerCase().replaceFirst('.', ''))
        .where((extension) => extension.isNotEmpty)
        .toSet();
    final invalid = files
        .where(
            (file) => !allowed.contains((file.extension ?? '').toLowerCase()))
        .toList();
    if (invalid.isNotEmpty) {
      _showInfo(
        'Unsupported file type: ${invalid.map((file) => file.name).join(', ')}',
      );
      files = files
          .where(
              (file) => allowed.contains((file.extension ?? '').toLowerCase()))
          .toList();
    }

    // Keep large-file handling visible without rejecting files at an arbitrary limit.
    final oversized = files
        .where((f) => f.size > 50 * 1024 * 1024)
        .toList();

    if (oversized.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Large files detected (>50 MB): ${oversized.map((f) => f.name).join(", ")}. Processing may take longer.',
          style: GoogleFonts.inter(fontSize: 13),
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 5),
      ));
    }

    setState(() {
      _files = files;
      _selectedFormat =
          _suggestFormatForFiles(_selectedTool, files) ?? _selectedFormat;
    });
  }

  void _onFormatSelected(String fmt) {
    setState(() => _selectedFormat = fmt);
  }

  Future<void> _onConvert() async {
    if (_selectedTool == null ||
        _files.isEmpty ||
        _phase == ConvertPhase.converting) {
      return;
    }
    _cancelToken = CancellationToken();
    setState(() {
      _phase = ConvertPhase.converting;
      _progress = null;
    });

    try {
      final toolId = _selectedTool!.id;
      void onProgress(ConversionProgress progress) {
        _cancelToken?.throwIfCancelled();
        if (mounted) setState(() => _progress = progress);
      }

      switch (toolId) {
        case 'image-to-pdf':
          _results = await ConversionService.convertImageToPdf(
            _files,
            compression: _activeCompression,
            watermark: _watermark,
            protection: _protection,
            rotations: _rotations,
            onProgress: onProgress,
          );
          break;
        case 'ocr-extract':
          _results = await ConversionService.extractText(
            _files,
            onProgress: onProgress,
            cancelToken: _cancelToken,
          );
          break;
        case 'merge-pdf':
          _results = await ConversionService.mergePdfs(
            _files,
            watermark: _watermark,
            protection: _protection,
            onProgress: onProgress,
          );
          break;
        case 'heic-jpg':
          _results = await ConversionService.convertHeicToJpg(
            _files,
            compression: _activeCompression,
            rotations: _rotations,
            onProgress: onProgress,
          );
          break;
        case 'pdf-to-image':
          _results = await ConversionService.convertPdfToImage(
            _files.first,
            _selectedFormat ?? 'PNG',
            compression: _activeCompression,
            onProgress: onProgress,
          );
          break;
        case 'pdf-docx':
          _results = await ConversionService.convertPdfDocx(
            _files.first,
            _selectedFormat ?? 'DOCX',
            onProgress: onProgress,
          );
          break;
        case 'epub-pdf':
          _results = await ConversionService.convertEpubPdf(
            _files.first,
            _selectedFormat ?? 'PDF',
            onProgress: onProgress,
          );
          break;
        default:
          throw Exception('Unsupported conversion tool: $toolId');
      }

      // Apply custom filename if provided
      if (_outputFileName.isNotEmpty && _results.isNotEmpty) {
        final safeName = _outputFileName
            .trim()
            .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
            .replaceAll(RegExp(r'\.+$'), '');
        if (safeName.isEmpty) {
          throw Exception('Enter a valid output filename.');
        }
        _results = _results.asMap().entries.map((entry) {
          final index = entry.key;
          final result = entry.value;
          final suffix = _results.length == 1 ? '' : '_${index + 1}';
          return ConversionResult(
            result.bytes,
            result.extension,
            '$safeName$suffix.${result.extension}',
          );
        }).toList();
      }

      _cancelToken?.throwIfCancelled();

      // Save every converted PDF to persistent app-specific storage
      final savedResults = <ConversionResult>[];
      for (final result in _results) {
        _cancelToken?.throwIfCancelled();
        final savedPath = await ConversionService.saveConvertedPdf(
          bytes: result.bytes,
          baseName: p.basenameWithoutExtension(result.filename),
          extension: result.extension,
        );
        savedResults.add(result.copyWith(
          filename: p.basename(savedPath),
          savedPath: savedPath,
        ));
      }
      _results = savedResults;

      if (mounted) {
        final history = context.read<HistoryProvider>();
        for (int i = 0; i < _results.length; i++) {
          final res = _results[i];
          final sourceFile = i < _files.length ? _files[i] : _files.first;
          history.addRecord(
            toolId: _selectedTool?.id ?? 'conversion',
            sourceFileName: sourceFile.name,
            sourceFormat: sourceFile.extension ?? 'unknown',
            outputFormat: res.extension,
            inputSizeBytes: sourceFile.size,
            outputSizeBytes: res.bytes.length,
            outputFileName: res.filename,
            filePath: res.savedPath,
          );
        }
        setState(() => _phase = ConvertPhase.done);
      }
    } on ConversionCancelledException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversion cancelled.')),
        );
        setState(() {
          _phase = ConvertPhase.idle;
          _progress = null;
        });
      }
    } catch (e) {
      if (mounted) {
        final msg = e
            .toString()
            .replaceFirst(RegExp(r'^(Exception|FileSystemException):\s*'), '');
        _showErrorWithRetry(msg);
        setState(() => _phase = ConvertPhase.idle);
      }
    }
  }

  void _showErrorWithRetry(String error) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Conversion error: $error'),
      backgroundColor: Colors.redAccent,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'RETRY',
        textColor: Colors.white,
        onPressed: _onConvert,
      ),
    ));
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF2563EB),
      ),
    );
  }

  void _onReset() {
    setState(() {
      _selectedTool = null;
      _files = [];
      _results = [];
      _selectedFormat = null;
      _phase = ConvertPhase.idle;
      _outputFileName = '';
      _compression = CompressionSettings.disabled;
      _watermark = WatermarkSettings.disabled;
      _protection = PdfProtectionSettings.disabled;
      _rotations.clear();
    });
  }

  CompressionSettings? get _activeCompression =>
      _selectedTool?.supportsCompression == true ? _compression : null;

  String? _suggestFormatForFiles(ConvertTool? tool, List<PlatformFile> files) {
    if (tool == null || files.isEmpty) return null;
    if (files.length == 1) {
      final ext = files.first.extension?.toLowerCase();
      switch (tool.id) {
        case 'pdf-docx':
          return ext == 'pdf'
              ? 'DOCX'
              : ext == 'docx'
                  ? 'PDF'
                  : null;
        case 'epub-pdf':
          return ext == 'pdf'
              ? 'EPUB'
              : ext == 'epub'
                  ? 'PDF'
                  : null;
      }
    }
    return null;
  }

  int _currentStep() {
    if (_selectedTool == null) return 0;
    if (_files.isEmpty) return 1;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      body: Stack(
        children: [
          // ── Animated Mesh Gradient Background ──
          _MeshBackground(controller: _bgController, isDark: isDark),

          // ── Scrollable Content ──
          SafeArea(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      _Header(isDark: isDark),
                      const SizedBox(height: 32),
                      _HeroText(isDark: isDark),
                      const SizedBox(height: 36),
                      AppEntrance(
                        delay: const Duration(milliseconds: 80),
                        child: _StepDots(
                          step: _currentStep(),
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppEntrance(
                        delay: const Duration(milliseconds: 140),
                        child: _SectionLabel(
                          '① Select Conversion Tool',
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppEntrance(
                        delay: const Duration(milliseconds: 200),
                        child: _ToolGrid(
                          selected: _selectedTool,
                          onSelect: _onToolSelected,
                        ),
                      ),
                      if (_selectedTool != null &&
                          _phase == ConvertPhase.idle) ...[
                        const SizedBox(height: 32),
                        _Divider(isDark: isDark),
                        const SizedBox(height: 20),
                        KeyedSubtree(
                          key: _uploadSectionKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _SectionLabel(
                                '② Upload Your File${_selectedTool!.multi ? "s" : ""}',
                                isDark: isDark,
                              ),
                              const SizedBox(height: 14),
                              UploadZone(
                                tool: _selectedTool!,
                                files: _files,
                                onFilesSelected: _onFilesSelected,
                                isDragging: _isDragging,
                                onDragUpdate: (dragging) {
                                  setState(() => _isDragging = dragging);
                                },
                              ),
                              if (_files.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _FilePreviewGrid(
                                  files: _files,
                                  rotations: _rotations,
                                  isDark: isDark,
                                  onRemoveAll: () {
                                    setState(() {
                                      _files.clear();
                                      _rotations.clear();
                                      _selectedFormat =
                                          _selectedTool?.formats.first;
                                    });
                                  },
                                  onRemove: (file) {
                                    setState(() {
                                      _files.remove(file);
                                      _rotations.remove(file);
                                    });
                                  },
                                  onRotate: (file) {
                                    setState(() {
                                      _rotations[file] =
                                          ((_rotations[file] ?? 0) + 90) % 360;
                                    });
                                  },
                                  onReorder: (oldIndex, newIndex) {
                                    setState(() {
                                      final item = _files.removeAt(oldIndex);
                                      _files.insert(newIndex, item);
                                    });
                                  },
                                ),
                              ],
                              if (_files.isNotEmpty &&
                                  _selectedTool!.formats.length > 1) ...[
                                const SizedBox(height: 20),
                                _FormatPicker(
                                  formats: _selectedTool!.formats,
                                  selected: _selectedFormat ?? '',
                                  isDark: isDark,
                                  onSelect: _onFormatSelected,
                                ),
                              ],
                              if (_files.isNotEmpty &&
                                  _selectedTool!.supportsCompression) ...[
                                const SizedBox(height: 20),
                                _CompressionPanel(
                                  settings: _compression,
                                  isDark: isDark,
                                  onChanged: (settings) {
                                    setState(() => _compression = settings);
                                  },
                                ),
                              ],
                              if (_files.isNotEmpty &&
                                  (_selectedTool!.id == 'image-to-pdf' ||
                                      _selectedTool!.id == 'merge-pdf')) ...[
                                const SizedBox(height: 20),
                                _WatermarkPanel(
                                  settings: _watermark,
                                  isDark: isDark,
                                  onChanged: (settings) {
                                    setState(() => _watermark = settings);
                                  },
                                ),
                                const SizedBox(height: 20),
                                _ProtectionPanel(
                                  settings: _protection,
                                  isDark: isDark,
                                  onChanged: (settings) {
                                    setState(() => _protection = settings);
                                  },
                                ),
                              ],
                              if (_files.isNotEmpty) ...[
                                const SizedBox(height: 20),
                                _FileNameInput(
                                  value: _outputFileName,
                                  isDark: isDark,
                                  onChanged: (val) {
                                    setState(() => _outputFileName = val);
                                  },
                                ),
                              ],
                              if (_files.isNotEmpty) ...[
                                const SizedBox(height: 24),
                                _SectionLabel('③ Convert', isDark: isDark),
                                const SizedBox(height: 12),
                                _SaveDestinationBar(isDark: isDark),
                                const SizedBox(height: 16),
                                Center(
                                  child: ConvertButton(
                                    format: _selectedFormat ?? '',
                                    onTap: _onConvert,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (_phase == ConvertPhase.converting) ...[
                        const SizedBox(height: 32),
                        LoadingView(
                          toolTitle: _selectedTool!.title,
                          format: _selectedFormat ?? '',
                          progress: _progress,
                          onCancel: () {
                            _cancelToken?.cancel();
                            setState(() {
                              _phase = ConvertPhase.idle;
                              _progress = null;
                            });
                          },
                        ),
                      ],
                      if (_phase == ConvertPhase.done) ...[
                        const SizedBox(height: 32),
                        SuccessView(
                          tool: _selectedTool!,
                          format: _selectedFormat ?? '',
                          files: _files,
                          results: _results,
                          onReset: _onReset,
                        ),
                      ],
                      SizedBox(
                          height:
                              110.0 + MediaQuery.of(context).padding.bottom),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Save Destination Selector Bar
// ═══════════════════════════════════════════
class _SaveDestinationBar extends StatelessWidget {
  final bool isDark;
  const _SaveDestinationBar({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final hasCustom = settings.hasCustomStoragePath;

    return FutureBuilder<String>(
      future: ConversionService.getStorageLocationPath(),
      builder: (context, snapshot) {
        final currentPath = snapshot.data ?? 'Resolving location...';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
            ),
          ),
          child: Row(
            children: [
              Icon(
                hasCustom
                    ? Icons.folder_special_rounded
                    : Icons.save_alt_rounded,
                color:
                    hasCustom ? Colors.purpleAccent : const Color(0xFF0072FF),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Save Destination:',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: (hasCustom ? Colors.purple : Colors.green)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            hasCustom ? 'CUSTOM' : 'DEFAULT',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: hasCustom
                                  ? Colors.purpleAccent
                                  : Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentPath,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        color:
                            isDark ? Colors.white60 : const Color(0xFF334155),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => StorageLocationSheet.show(context),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(
                    color: hasCustom
                        ? Colors.purpleAccent
                        : const Color(0xFF0072FF),
                  ),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  hasCustom ? 'Change' : 'Choose Folder',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: hasCustom
                        ? Colors.purpleAccent
                        : const Color(0xFF0072FF),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════
// Mesh Background
// ═══════════════════════════════════════════
class _MeshBackground extends StatelessWidget {
  final AnimationController controller;
  final bool isDark;
  const _MeshBackground({required this.controller, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (isDark) {
      return const ColoredBox(color: Color(0xFF000000));
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) => CustomPaint(
        painter: _MeshPainter(t: controller.value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  final double t;
  const _MeshPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    void blob(
        double cx, double cy, double r, Color color, double ox, double oy) {
      final dx = cx * size.width + ox * sin(t * pi * 2) * size.width * 0.06;
      final dy = cy * size.height + oy * cos(t * pi * 2) * size.height * 0.06;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset(dx, dy), radius: r));
      canvas.drawCircle(Offset(dx, dy), r, paint);
    }

    blob(0.05, 0.0, size.width * 0.55, const Color(0x288B5CF6), 1, -1);
    blob(0.95, 0.3, size.width * 0.50, const Color(0x22EC4899), -1, 1);
    blob(0.45, 0.88, size.width * 0.52, const Color(0x203B82F6), 1, 1);
    blob(0.75, 0.55, size.width * 0.38, const Color(0x1CE0E7FF), -1, -1);
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}

// ═══════════════════════════════════════════
// Header
// ═══════════════════════════════════════════
class _Header extends StatelessWidget {
  final bool isDark;
  const _Header({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD4AF37).withAlpha(isDark ? 110 : 55),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Image.asset(
            'assets/icons/app_icon.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [
                  Color(0xFFD4AF37),
                  Color(0xFFFFE7A3),
                  Color(0xFFB8860B),
                ],
              ).createShader(bounds),
              child: Text(
                'AeroConvert',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Text(
              'DOCUMENT CONVERSION SUITE',
              style: GoogleFonts.inter(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white38 : const Color(0xFF64748B),
                letterSpacing: 2,
              ),
            ),
          ],
        ),
        const Spacer(),
        VibrantIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const RecentConversionsScreen(),
            ),
          ),
          tooltip: 'Conversion History',
          icon: Icons.history_rounded,
          accent: const Color(0xFF0072FF),
        ),
        VibrantIconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
          tooltip: 'Settings',
          icon: Icons.settings_outlined,
          accent: const Color(0xFF7C3AED),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// Hero Text
// ═══════════════════════════════════════════
class _HeroText extends StatelessWidget {
  final bool isDark;
  const _HeroText({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (b) => LinearGradient(
            colors: isDark
                ? [Colors.white, const Color(0xFFC4B5FD)]
                : [const Color(0xFF0F172A), const Color(0xFF6D28D9)],
            stops: const [0.4, 1.0],
          ).createShader(b),
          child: Text(
            'Convert Any Document,\nInstantly.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Pick a conversion tool, upload your file,\nand get your output in seconds.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF475569),
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// Step Dots
// ═══════════════════════════════════════════
class _StepDots extends StatelessWidget {
  final int step;
  final bool isDark;
  const _StepDots({required this.step, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final isDone = i < step;
        final isActive = i == step;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: isDone
                ? const Color(0xFF7C3AED)
                : isActive
                    ? (isDark
                        ? const Color(0xFFA78BFA)
                        : const Color(0xFF7C3AED))
                    : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color:
                          const Color(0xFF7C3AED).withAlpha(isDark ? 180 : 100),
                      blurRadius: 8,
                    )
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════
// Section Label
// ═══════════════════════════════════════════
class _SectionLabel extends StatelessWidget {
  final String text;
  final bool isDark;
  const _SectionLabel(this.text, {required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9),
        letterSpacing: 1.5,
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Divider
// ═══════════════════════════════════════════
class _Divider extends StatelessWidget {
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [
                  Colors.transparent,
                  Color(0x22FFFFFF),
                  Colors.transparent,
                ]
              : const [
                  Colors.transparent,
                  Color(0x1F000000),
                  Colors.transparent,
                ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════
// Tool Grid
// ═══════════════════════════════════════════
class _ToolGrid extends StatelessWidget {
  final ConvertTool? selected;
  final ValueChanged<ConvertTool> onSelect;
  const _ToolGrid({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final tools = ConvertTool.all;
    return LayoutBuilder(builder: (ctx, constraints) {
      final cols = constraints.maxWidth > 600 ? 3 : 1;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: tools.map((t) {
          final w = cols == 3
              ? (constraints.maxWidth - 32) / 3
              : constraints.maxWidth;
          return SizedBox(
            width: w,
            child: ToolCard(
              tool: t,
              isSelected: selected?.id == t.id,
              isEnabled: t.isAvailable,
              onTap: () => onSelect(t),
            ),
          );
        }).toList(),
      );
    });
  }
}

// ═══════════════════════════════════════════
// Format Picker
// ═══════════════════════════════════════════
class _FormatPicker extends StatelessWidget {
  final List<String> formats;
  final String selected;
  final bool isDark;
  final ValueChanged<String> onSelect;
  const _FormatPicker({
    required this.formats,
    required this.selected,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Output Format', isDark: isDark),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          children: formats.map((f) {
            final active = f == selected;
            return GestureDetector(
              onTap: () => onSelect(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  color: active
                      ? const Color(0xFF7C3AED)
                      : (isDark
                          ? Colors.white.withAlpha(15)
                          : const Color(0xFFF1F5F9)),
                  border: Border.all(
                    color: active
                        ? (isDark
                            ? const Color(0xFFA78BFA)
                            : const Color(0xFF7C3AED))
                        : (isDark
                            ? Colors.white.withAlpha(35)
                            : const Color(0xFFCBD5E1)),
                  ),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: const Color(0xFF7C3AED)
                                .withAlpha(isDark ? 120 : 80),
                            blurRadius: 14,
                          )
                        ]
                      : null,
                ),
                child: Text(
                  '.${f.toLowerCase()}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? Colors.white
                        : (isDark ? Colors.white70 : const Color(0xFF334155)),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// Compression Panel
// ═══════════════════════════════════════════
class _CompressionPanel extends StatelessWidget {
  final CompressionSettings settings;
  final bool isDark;
  final ValueChanged<CompressionSettings> onChanged;

  const _CompressionPanel({
    required this.settings,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final sliderValue = settings.targetKilobytes.clamp(512, 6144).toDouble();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? Colors.white.withAlpha(8) : const Color(0xFFF8FAFC),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(18) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SectionLabel('Compression Controls', isDark: isDark),
              ),
              Switch.adaptive(
                value: settings.enabled,
                onChanged: (value) {
                  onChanged(settings.copyWith(enabled: value));
                },
                activeTrackColor: const Color(0xFFA78BFA).withAlpha(128),
                activeThumbColor: const Color(0xFF7C3AED),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            settings.enabled
                ? 'Target output size: under ${settings.targetMegabytes.toStringAsFixed(1)} MB'
                : 'Keep original quality until you turn on target-size compression.',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white70 : const Color(0xFF334155),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'When enabled, AeroConvert lowers quality and resolution automatically to chase the target.',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: isDark ? Colors.white38 : const Color(0xFF64748B),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF7C3AED),
              inactiveTrackColor:
                  isDark ? Colors.white12 : const Color(0xFFCBD5E1),
              thumbColor: const Color(0xFF7C3AED),
              overlayColor: const Color(0x337C3AED),
            ),
            child: Slider(
              value: sliderValue,
              min: 512,
              max: 6144,
              divisions: 22,
              label: '${(sliderValue / 1024).toStringAsFixed(1)} MB',
              onChanged: settings.enabled
                  ? (value) {
                      onChanged(
                        settings.copyWith(
                          targetKilobytes: value.round(),
                        ),
                      );
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// File Preview Grid
// ═══════════════════════════════════════════
class _FilePreviewGrid extends StatelessWidget {
  final List<PlatformFile> files;
  final Map<PlatformFile, int> rotations;
  final bool isDark;
  final ValueChanged<PlatformFile> onRemove;
  final ValueChanged<PlatformFile> onRotate;
  final VoidCallback onRemoveAll;
  final void Function(int oldIndex, int newIndex)? onReorder;

  const _FilePreviewGrid({
    required this.files,
    required this.rotations,
    required this.isDark,
    required this.onRemove,
    required this.onRotate,
    required this.onRemoveAll,
    this.onReorder,
  });

  IconData _iconFor(PlatformFile file) {
    final ext = (file.extension ?? '').toLowerCase();
    if (ext == 'pdf') return Icons.picture_as_pdf;
    if (ext == 'docx') return Icons.description_outlined;
    if (ext == 'epub') return Icons.menu_book_outlined;
    if (['mp3', 'wav'].contains(ext)) return Icons.audiotrack_outlined;
    if (['gif', 'mp4'].contains(ext)) return Icons.movie_outlined;
    if (ext == 'svg') return Icons.draw_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _SectionLabel('Selected Files', isDark: isDark)),
            if (files.length > 1)
              TextButton(
                onPressed: onRemoveAll,
                child: const Text('Remove all'),
              )
            else
              Text(
                '1 file',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white38 : const Color(0xFF64748B),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 14,
          children: List.generate(files.length, (index) {
            final file = files[index];
            final isImage = ['jpg', 'jpeg', 'png', 'webp', 'heic']
                .contains(file.extension?.toLowerCase());
            final rotation = rotations[file] ?? 0;

            final tile = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withAlpha(25)
                              : const Color(0xFFCBD5E1),
                        ),
                        color: isDark
                            ? Colors.white.withAlpha(8)
                            : const Color(0xFFF8FAFC),
                      ),
                      child: isImage &&
                              (file.bytes != null ||
                                  (!kIsWeb &&
                                      file.path != null &&
                                      file.path!.isNotEmpty))
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Transform.rotate(
                                angle: rotation * pi / 180,
                                child: file.bytes != null
                                    ? Image.memory(
                                        file.bytes!,
                                        cacheWidth: 160,
                                        fit: BoxFit.cover,
                                      )
                                    : platformFileImage(
                                        file.path!,
                                        cacheWidth: 160,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            )
                          : Icon(
                              _iconFor(file),
                              color: const Color(0xFF7C3AED),
                              size: 28,
                            ),
                    ),
                    if (files.length > 1)
                      Positioned(
                        top: -6,
                        left: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    // Remove Button
                    Positioned(
                      top: -6,
                      right: -6,
                      child: GestureDetector(
                        onTap: () => onRemove(file),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.black : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(isDark ? 80 : 30),
                                blurRadius: 4,
                              )
                            ],
                            border: Border.all(
                              color: isDark
                                  ? Colors.white24
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Icon(
                            Icons.close,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF0F172A),
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                    // Rotate Button (Only for images)
                    if (isImage)
                      Positioned(
                        bottom: -6,
                        right: -6,
                        child: GestureDetector(
                          onTap: () => onRotate(file),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.black : Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      Colors.black.withAlpha(isDark ? 80 : 30),
                                  blurRadius: 4,
                                )
                              ],
                              border: Border.all(
                                color: isDark
                                    ? Colors.white24
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Icon(
                              Icons.rotate_right_rounded,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF0F172A),
                              size: 14,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: 80,
                  child: Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : const Color(0xFF334155),
                    ),
                  ),
                ),
              ],
            );

            if (onReorder == null || files.length <= 1) return tile;

            return DragTarget<int>(
              onAcceptWithDetails: (details) {
                if (details.data != index) {
                  onReorder!(details.data, index);
                }
              },
              builder: (context, candidateData, rejectedData) {
                final isTarget = candidateData.isNotEmpty;
                return AnimatedScale(
                  scale: isTarget ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 180),
                  child: LongPressDraggable<int>(
                    data: index,
                    feedback: Material(
                      color: Colors.transparent,
                      child: Opacity(opacity: 0.85, child: tile),
                    ),
                    childWhenDragging: Opacity(opacity: 0.35, child: tile),
                    child: tile,
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// Custom Filename Input
// ═══════════════════════════════════════════
class _FileNameInput extends StatelessWidget {
  final String value;
  final bool isDark;
  final ValueChanged<String> onChanged;
  const _FileNameInput({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Output Filename (Optional)', isDark: isDark),
        const SizedBox(height: 10),
        TextField(
          onChanged: onChanged,
          style: GoogleFonts.inter(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: 'Enter custom filename...',
            hintStyle: GoogleFonts.inter(
              color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            ),
            filled: true,
            fillColor:
                isDark ? Colors.white.withAlpha(15) : const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withAlpha(33)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark
                    ? Colors.white.withAlpha(33)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF7C3AED), width: 1.5),
            ),
            prefixIcon:
                const Icon(Icons.edit_outlined, color: Color(0xFF7C3AED)),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════
// PDF Watermark Panel (High Readability & Custom Chips)
// ═══════════════════════════════════════════
class _WatermarkPanel extends StatelessWidget {
  final WatermarkSettings settings;
  final bool isDark;
  final ValueChanged<WatermarkSettings> onChanged;

  const _WatermarkPanel({
    required this.settings,
    required this.isDark,
    required this.onChanged,
  });

  String _formatPositionLabel(WatermarkPosition pos) {
    switch (pos) {
      case WatermarkPosition.center:
        return 'Center';
      case WatermarkPosition.topLeft:
        return 'Top Left';
      case WatermarkPosition.topRight:
        return 'Top Right';
      case WatermarkPosition.bottomLeft:
        return 'Bottom Left';
      case WatermarkPosition.bottomRight:
        return 'Bottom Right';
      case WatermarkPosition.diagonal:
        return 'Diagonal';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? Colors.white.withAlpha(8) : const Color(0xFFF8FAFC),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'PDF WATERMARK',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFF472B6)
                        : const Color(0xFFDB2777),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Switch.adaptive(
                value: settings.enabled,
                onChanged: (value) {
                  onChanged(settings.copyWith(enabled: value));
                },
                activeTrackColor: const Color(0xFFF9A8D4).withAlpha(150),
                activeThumbColor: const Color(0xFFDB2777),
              ),
            ],
          ),
          if (settings.enabled) ...[
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) => onChanged(settings.copyWith(text: val)),
              style: GoogleFonts.inter(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Watermark Text',
                hintStyle: GoogleFonts.inter(
                  color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                ),
                prefixIcon: Icon(
                  Icons.text_fields_rounded,
                  color: isDark
                      ? const Color(0xFFF472B6)
                      : const Color(0xFFDB2777),
                  size: 20,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? Colors.white.withAlpha(30)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFFDB2777), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Position',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: WatermarkPosition.values.map((pos) {
                final active = settings.position == pos;
                return GestureDetector(
                  onTap: () => onChanged(settings.copyWith(position: pos)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: active
                          ? const LinearGradient(
                              colors: [Color(0xFFDB2777), Color(0xFFBE185D)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: active
                          ? null
                          : (isDark
                              ? Colors.white.withAlpha(14)
                              : const Color(0xFFF1F5F9)),
                      border: Border.all(
                        color: active
                            ? const Color(0xFFF472B6)
                            : (isDark
                                ? Colors.white.withAlpha(35)
                                : const Color(0xFFCBD5E1)),
                        width: active ? 1.5 : 1.0,
                      ),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: const Color(0xFFDB2777).withAlpha(100),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (active) ...[
                          const Icon(Icons.check_rounded,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          _formatPositionLabel(pos),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                            color: active
                                ? Colors.white
                                : (isDark
                                    ? Colors.white
                                    : const Color(0xFF1E293B)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Add a subtle text watermark to each page of your output document.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
// PDF Protection Panel
// ═══════════════════════════════════════════
class _ProtectionPanel extends StatelessWidget {
  final PdfProtectionSettings settings;
  final bool isDark;
  final ValueChanged<PdfProtectionSettings> onChanged;

  const _ProtectionPanel({
    required this.settings,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: isDark ? Colors.white.withAlpha(8) : const Color(0xFFF8FAFC),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'PDF PROTECTION',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFC4B5FD)
                        : const Color(0xFF7C3AED),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              Switch.adaptive(
                value: settings.enabled,
                onChanged: (value) =>
                    onChanged(settings.copyWith(enabled: value)),
                activeTrackColor: const Color(0xFF7C3AED).withAlpha(128),
                activeThumbColor: const Color(0xFF7C3AED),
              ),
            ],
          ),
          if (settings.enabled) ...[
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) =>
                  onChanged(settings.copyWith(userPassword: val)),
              obscureText: true,
              style: GoogleFonts.inter(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'User Password (to Open)',
                hintStyle: GoogleFonts.inter(
                  color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                ),
                prefixIcon: Icon(
                  Icons.lock_outline,
                  color: isDark
                      ? const Color(0xFFA78BFA)
                      : const Color(0xFF7C3AED),
                  size: 20,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? Colors.white.withAlpha(30)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF7C3AED), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (val) =>
                  onChanged(settings.copyWith(ownerPassword: val)),
              obscureText: true,
              style: GoogleFonts.inter(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Owner Password (to Edit)',
                hintStyle: GoogleFonts.inter(
                  color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                ),
                prefixIcon: Icon(
                  Icons.admin_panel_settings_outlined,
                  color: isDark
                      ? const Color(0xFFA78BFA)
                      : const Color(0xFF7C3AED),
                  size: 20,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: isDark
                        ? Colors.white.withAlpha(30)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                focusedBorder: const UnderlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF7C3AED), width: 1.5),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Add password protection to your PDF files to restrict viewing or editing.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
