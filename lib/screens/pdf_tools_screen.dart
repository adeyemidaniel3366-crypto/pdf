import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../services/pdf_manipulation_service.dart';
import '../models/pdf_operation_settings.dart';
import '../models/watermark_settings.dart';
import '../models/pdf_protection_settings.dart';
import '../providers/history_provider.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';
import '../services/conversion_service.dart';
import 'settings_screen.dart';
import 'recent_conversions_screen.dart';

class PdfToolsScreen extends StatefulWidget {
  const PdfToolsScreen({super.key});

  @override
  State<PdfToolsScreen> createState() => _PdfToolsScreenState();
}

class _PdfToolsScreenState extends State<PdfToolsScreen> {
  final PdfManipulationService _pdfService = PdfManipulationService();
  final ConversionService _conversionService = ConversionService();

  PdfOperationType _selectedOp = PdfOperationType.merge;
  final List<PlatformFile> _selectedFiles = [];
  bool _isProcessing = false;
  String? _errorMessage;
  Uint8List? _lastOutputBytes;
  String? _lastOutputName;
  String? _lastSavedPath;

  // Form Controllers & State
  final _splitRangeController = TextEditingController(text: '1-2, 3-4');
  final _extractPagesController = TextEditingController(text: '1, 3');
  final _deletePagesController = TextEditingController(text: '2');
  final _reorderOrderController = TextEditingController(text: '3, 2, 1');
  int _rotationAngle = 90;
  String _compressionLevel = 'high';
  final _watermarkTextController = TextEditingController(text: 'CONFIDENTIAL');
  final _userPasswordController = TextEditingController();
  final _ownerPasswordController = TextEditingController();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _subjectController = TextEditingController();
  final _keywordsController = TextEditingController();
  final _annotationTextController = TextEditingController(text: 'Reviewed and Approved');

  @override
  void dispose() {
    _splitRangeController.dispose();
    _extractPagesController.dispose();
    _deletePagesController.dispose();
    _reorderOrderController.dispose();
    _watermarkTextController.dispose();
    _userPasswordController.dispose();
    _ownerPasswordController.dispose();
    _titleController.dispose();
    _authorController.dispose();
    _subjectController.dispose();
    _keywordsController.dispose();
    _annotationTextController.dispose();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: _selectedOp == PdfOperationType.merge,
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          if (_selectedOp == PdfOperationType.merge) {
            _selectedFiles.addAll(result.files);
          } else {
            _selectedFiles.clear();
            _selectedFiles.addAll(result.files);
          }
          _errorMessage = null;
          _lastOutputBytes = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error selecting file: $e';
      });
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  Future<void> _processOperation() async {
    if (_selectedFiles.isEmpty) {
      setState(() {
        _errorMessage = 'Please select at least one PDF file.';
      });
      return;
    }

    if (_selectedOp == PdfOperationType.merge && _selectedFiles.length < 2) {
      setState(() {
        _errorMessage = 'Please select at least 2 PDF files to merge.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    final stopwatch = Stopwatch()..start();
    try {
      Uint8List? resultBytes;
      String outputFilename = 'aeroconvert_output.pdf';

      final primaryFile = _selectedFiles.first;
      final fileBytes = await ConversionService.readPlatformFileBytes(primaryFile);
      final baseName = primaryFile.name.replaceAll('.pdf', '');

      switch (_selectedOp) {
        case PdfOperationType.merge:
          final inputList = <Uint8List>[];
          for (final f in _selectedFiles) {
            inputList.add(await ConversionService.readPlatformFileBytes(f));
          }
          resultBytes = await _pdfService.mergePdfs(inputList);
          outputFilename = 'merged_document_${DateTime.now().millisecondsSinceEpoch}.pdf';
          break;

        case PdfOperationType.split:
          if (_splitRangeController.text.trim().isNotEmpty) {
            final err = PdfManipulationService.validatePageRangeExpression(_splitRangeController.text);
            if (err != null) throw Exception(err);
          }
          resultBytes = await _pdfService.splitPdf(
            fileBytes,
            PdfOperationSettings(toolType: PdfToolType.split, pageRanges: _splitRangeController.text),
          );
          outputFilename = '${baseName}_split.pdf';
          break;

        case PdfOperationType.extractPages:
          final err = PdfManipulationService.validatePageRangeExpression(_extractPagesController.text);
          if (err != null) throw Exception(err);
          resultBytes = await _pdfService.extractPages(
            fileBytes,
            PdfOperationSettings(toolType: PdfToolType.extract, pageRanges: _extractPagesController.text),
          );
          outputFilename = '${baseName}_extracted.pdf';
          break;

        case PdfOperationType.rotate:
          resultBytes = await _pdfService.rotatePages(
            fileBytes,
            PdfOperationSettings(toolType: PdfToolType.rotate, rotationAngle: _rotationAngle),
          );
          outputFilename = '${baseName}_rotated.pdf';
          break;

        case PdfOperationType.deletePages:
          final err = PdfManipulationService.validatePageRangeExpression(_deletePagesController.text);
          if (err != null) throw Exception(err);
          resultBytes = await _pdfService.deletePages(
            fileBytes,
            PdfOperationSettings(toolType: PdfToolType.deletePages, pageRanges: _deletePagesController.text),
          );
          outputFilename = '${baseName}_pages_removed.pdf';
          break;

        case PdfOperationType.reorderPages:
          final err = PdfManipulationService.validatePageRangeExpression(_reorderOrderController.text);
          if (err != null) throw Exception(err);
          resultBytes = await _pdfService.reorderPages(
            fileBytes,
            PdfOperationSettings(toolType: PdfToolType.reorder, pageRanges: _reorderOrderController.text),
          );
          outputFilename = '${baseName}_reordered.pdf';
          break;

        case PdfOperationType.addPageNumbers:
          resultBytes = await _pdfService.addPageNumbers(
            fileBytes,
            const PdfOperationSettings(toolType: PdfToolType.pageNumbers),
          );
          outputFilename = '${baseName}_numbered.pdf';
          break;

        case PdfOperationType.addWatermark:
          if (_watermarkTextController.text.trim().isEmpty) {
            throw Exception('Please enter watermark text.');
          }
          resultBytes = await _pdfService.addWatermark(
            fileBytes,
            PdfOperationSettings(
              toolType: PdfToolType.watermark,
              watermark: WatermarkSettings(enabled: true, text: _watermarkTextController.text.trim()),
            ),
          );
          outputFilename = '${baseName}_watermarked.pdf';
          break;

        case PdfOperationType.passwordProtect:
          if (_userPasswordController.text.trim().isEmpty &&
              _ownerPasswordController.text.trim().isEmpty) {
            throw Exception('Please enter a user or owner password.');
          }
          resultBytes = await _pdfService.passwordProtect(
            fileBytes,
            PdfOperationSettings(
              toolType: PdfToolType.protect,
              protection: PdfProtectionSettings(
                enabled: true,
                userPassword: _userPasswordController.text,
                ownerPassword: _ownerPasswordController.text.isNotEmpty
                    ? _ownerPasswordController.text
                    : _userPasswordController.text,
              ),
            ),
          );
          outputFilename = '${baseName}_protected.pdf';
          break;

        case PdfOperationType.metadata:
          resultBytes = await _pdfService.updateMetadata(
            fileBytes,
            PdfOperationSettings(
              toolType: PdfToolType.metadata,
              metadata: PdfMetadataSettings(
                title: _titleController.text,
                author: _authorController.text,
                subject: _subjectController.text,
                keywords: _keywordsController.text,
              ),
            ),
          );
          outputFilename = '${baseName}_metadata_updated.pdf';
          break;

        case PdfOperationType.annotations:
          if (_annotationTextController.text.trim().isEmpty) {
            throw Exception('Please enter annotation text.');
          }
          resultBytes = await _pdfService.addAnnotations(
            fileBytes,
            PdfOperationSettings(
              toolType: PdfToolType.annotations,
              annotationText: _annotationTextController.text.trim(),
            ),
          );
          outputFilename = '${baseName}_annotated.pdf';
          break;

        case PdfOperationType.compress:
          resultBytes = await _pdfService.compressPdf(
            fileBytes,
            level: _compressionLevel,
          );
          outputFilename = '${baseName}_compressed.pdf';
          break;
      }

      stopwatch.stop();

      final savedPath = await ConversionService.saveConvertedPdf(
        bytes: resultBytes,
        baseName: p.basenameWithoutExtension(outputFilename),
        extension: 'pdf',
      );

      setState(() {
        _lastOutputBytes = resultBytes;
        _lastOutputName = p.basename(savedPath);
        _lastSavedPath = savedPath;
      });

      // Record to history
      if (mounted) {
        context.read<HistoryProvider>().addRecord(
          toolId: _selectedOp.name,
          sourceFileName: primaryFile.name,
          sourceFormat: 'pdf',
          outputFormat: 'pdf',
          inputSizeBytes: primaryFile.size,
          outputSizeBytes: resultBytes.length,
          outputFileName: p.basename(savedPath),
          filePath: savedPath,
        );
      }
    } catch (e) {
      stopwatch.stop();
      setState(() {
        _errorMessage = 'Operation failed: $e';
      });
    } finally {
      if (_selectedOp == PdfOperationType.passwordProtect) {
        _userPasswordController.clear();
        _ownerPasswordController.clear();
      }
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _downloadOutput() async {
    if (_lastOutputBytes != null && _lastOutputName != null) {
      await _conversionService.downloadFile(_lastOutputBytes!, _lastOutputName!);
    }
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
                color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFF00C6FF), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('nav_pdf_tools'),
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
                // Operation selector chips
                _buildOperationSelector(isDark),
                const SizedBox(height: 20),

                // File Picker & File List Card
                _buildFileSection(isDark, loc),
                const SizedBox(height: 20),

                // Tool-Specific Options Card
                _buildOptionsCard(isDark),
                const SizedBox(height: 20),

                // Error Display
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
                        Expanded(
                          child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Action Button
                ElevatedButton.icon(
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.bolt_rounded, size: 22),
                  label: Text(
                    _isProcessing ? 'Processing PDF...' : 'Execute ${_selectedOp.displayName}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0072FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 5,
                  ),
                  onPressed: _isProcessing ? null : _processOperation,
                ),

                // Output Result Card
                if (_lastOutputBytes != null) ...[
                  const SizedBox(height: 24),
                  _buildResultCard(isDark, loc),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOperationSelector(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select PDF Tool',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PdfOperationType.values.map((op) {
              final isSelected = _selectedOp == op;
              return ChoiceChip(
                label: Text(op.displayName),
                selected: isSelected,
                selectedColor: const Color(0xFF0072FF),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedOp = op;
                      _errorMessage = null;
                      _lastOutputBytes = null;
                      if (op != PdfOperationType.merge && _selectedFiles.length > 1) {
                        final first = _selectedFiles.first;
                        _selectedFiles.clear();
                        _selectedFiles.add(first);
                      }
                    });
                  }
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFileSection(bool isDark, AppLocalizations loc) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _selectedOp == PdfOperationType.merge ? 'Selected Files (${_selectedFiles.length})' : 'Selected PDF',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(_selectedOp == PdfOperationType.merge ? 'Add PDFs' : 'Choose PDF'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00C6FF).withValues(alpha: 0.2),
                  foregroundColor: const Color(0xFF00C6FF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _pickFiles,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_selectedFiles.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isDark ? Colors.white12 : Colors.black12,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Icon(Icons.upload_file_rounded, size: 36, color: isDark ? Colors.white38 : Colors.black38),
                  const SizedBox(height: 8),
                  Text(
                    'No PDF selected. Tap above to pick file(s).',
                    style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
                  ),
                ],
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              buildDefaultDragHandles: false,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _selectedFiles.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = _selectedFiles.removeAt(oldIndex);
                  _selectedFiles.insert(newIndex, item);
                });
              },
              itemBuilder: (context, index) {
                final file = _selectedFiles[index];
                return Dismissible(
                  key: ValueKey('${file.name}_$index'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _removeFile(index),
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                  ),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Row(
                      children: [
                        if (_selectedFiles.length > 1)
                          ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Icon(
                                Icons.drag_indicator_rounded,
                                size: 20,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),
                          ),
                        const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.name,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _conversionService.formatFileSize(file.size),
                                style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => _removeFile(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildOptionsCard(bool isDark) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_selectedOp.displayName} Settings',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildToolSpecificInputs(isDark),
        ],
      ),
    );
  }

  Widget _buildToolSpecificInputs(bool isDark) {
    switch (_selectedOp) {
      case PdfOperationType.merge:
        return const Text(
          'Reorder your files in the list above. They will be merged into a single multi-page PDF document in order.',
          style: TextStyle(fontSize: 13, height: 1.4),
        );

      case PdfOperationType.split:
        return TextField(
          controller: _splitRangeController,
          decoration: InputDecoration(
            labelText: 'Page Ranges to split (e.g. 1-2, 3-5, 6)',
            hintText: '1-2, 3-5',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.extractPages:
        return TextField(
          controller: _extractPagesController,
          decoration: InputDecoration(
            labelText: 'Pages to extract (comma separated, e.g. 1, 3, 5)',
            hintText: '1, 3, 5',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.rotate:
        return Row(
          children: [
            const Text('Rotation Angle: '),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<int>(
                isExpanded: true,
                value: _rotationAngle,
                items: const [
                  DropdownMenuItem(value: 90, child: Text('90° Clockwise', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 180, child: Text('180° Flip', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 270, child: Text('270° Counter-Clockwise', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _rotationAngle = val);
                },
              ),
            ),
          ],
        );

      case PdfOperationType.deletePages:
        return TextField(
          controller: _deletePagesController,
          decoration: InputDecoration(
            labelText: 'Page numbers to remove (e.g. 2, 4)',
            hintText: '2, 4',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.reorderPages:
        return TextField(
          controller: _reorderOrderController,
          decoration: InputDecoration(
            labelText: 'New Page Order (e.g. 3, 1, 2)',
            hintText: '3, 1, 2',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.addPageNumbers:
        return const Text(
          'Page numbers (e.g. "Page 1 of 5") will be automatically rendered at the bottom center of each page.',
          style: TextStyle(fontSize: 13, height: 1.4),
        );

      case PdfOperationType.addWatermark:
        return TextField(
          controller: _watermarkTextController,
          decoration: InputDecoration(
            labelText: 'Watermark Text',
            hintText: 'CONFIDENTIAL',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.passwordProtect:
        return Column(
          children: [
            TextField(
              controller: _userPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'User Password (required to open)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ownerPasswordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Owner / Permission Password (optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        );

      case PdfOperationType.metadata:
        return Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Document Title',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _authorController,
              decoration: InputDecoration(
                labelText: 'Author',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subjectController,
              decoration: InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keywordsController,
              decoration: InputDecoration(
                labelText: 'Keywords (comma separated)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        );

      case PdfOperationType.annotations:
        return TextField(
          controller: _annotationTextController,
          decoration: InputDecoration(
            labelText: 'Annotation Header Text',
            hintText: 'Reviewed and Approved',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

      case PdfOperationType.compress:
        return Row(
          children: [
            const Text('Compression Level: '),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _compressionLevel,
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low (Fastest)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'medium', child: Text('Medium (Balanced)', overflow: TextOverflow.ellipsis)),
                  DropdownMenuItem(value: 'high', child: Text('High (Smallest Size)', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _compressionLevel = val);
                },
              ),
            ),
          ],
        );
    }
  }

  Widget _buildResultCard(bool isDark, AppLocalizations loc) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 24),
              const SizedBox(width: 10),
              Text(
                'Operation Completed!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Output File: $_lastOutputName',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Text(
            'Output Size: ${_conversionService.formatFileSize(_lastOutputBytes?.length ?? 0)}',
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (_lastSavedPath != null) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.launch_rounded, size: 16),
                    label: const Text('Open'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0072FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        final res = await OpenFilex.open(_lastSavedPath!);
                        if (res.type != ResultType.done && mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Couldn't open the PDF: ${res.message}"),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Couldn't open the PDF: $e"),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.share_rounded, size: 16),
                    label: const Text('Share'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF7C3AED),
                      side: const BorderSide(color: Color(0xFF7C3AED)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await SharePlus.instance.share(
                          ShareParams(
                            files: [XFile(_lastSavedPath!)],
                            text: 'Processed PDF: $_lastOutputName',
                          ),
                        );
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text("Couldn't share the PDF: $e"),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
              ],
              IconButton(
                icon: const Icon(Icons.download_rounded),
                tooltip: loc.translate('download_file'),
                onPressed: _downloadOutput,
              ),
            ],
          ),
          if (_lastSavedPath != null) ...[
            const SizedBox(height: 10),
            Text(
              'Location: $_lastSavedPath',
              style: TextStyle(
                fontSize: 10.5,
                fontFamily: 'monospace',
                color: isDark ? Colors.white38 : Colors.black45,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
