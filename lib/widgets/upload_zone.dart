import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:image_picker/image_picker.dart';
import '../models/convert_tool.dart';
import '../screens/camera_screen_stub.dart'
    if (dart.library.io) '../screens/camera_screen.dart';

class UploadZone extends StatefulWidget {
  final ConvertTool tool;
  final List<PlatformFile> files;
  final ValueChanged<List<PlatformFile>> onFilesSelected;
  final bool isDragging;
  final ValueChanged<bool> onDragUpdate;

  const UploadZone({
    super.key,
    required this.tool,
    required this.files,
    required this.onFilesSelected,
    this.isDragging = false,
    required this.onDragUpdate,
  });

  @override
  State<UploadZone> createState() => _UploadZoneState();
}

class _UploadZoneState extends State<UploadZone> {
  bool _hovering = false;

  Future<void> _pickFiles() async {
    try {
      final ext = widget.tool.accept
          .split(',')
          .map((e) => e.trim().replaceAll('.', ''))
          .where((e) => e.isNotEmpty)
          .toList();
      final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ext,
          allowMultiple: widget.tool.multi,
          withData: kIsWeb);
      if (result != null) {
        final hasLargeFile = result.files.any((f) => f.size > 50 * 1024 * 1024);
        if (hasLargeFile && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Large file detected (>50 MB). Processing may take longer.'),
            ),
          );
        }
        widget.onFilesSelected(result.files);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking files: ${e.toString()}')),
      );
    }
  }

  // ── Camera / Scan ─────────────────────────────────────────────────────────

  /// On mobile: push the full-featured [CameraScreen].
  /// On web: fall back to the simple ImagePicker (no native camera screen).
  Future<void> _openCamera() async {
    if (kIsWeb) {
      await _webCameraFallback();
      return; // _webCameraFallback handles its own mounted checks
    }
    if (!mounted) return;
    final result = await Navigator.push<List<PlatformFile>>(
      context,
      MaterialPageRoute(
        builder: (_) => CameraScreen(multiPage: widget.tool.multi),
        fullscreenDialog: true,
      ),
    );
    if (!mounted) return;
    if (result != null && result.isNotEmpty) {
      final current = List<PlatformFile>.from(widget.files);
      if (!widget.tool.multi) current.clear();
      current.addAll(result);
      widget.onFilesSelected(current);
    }
  }

  Future<void> _scanDocument() async {
    // This assumes CameraScreen is available, which is checked by the `if (!kIsWeb)` in the build method.
    final result = await Navigator.push<List<PlatformFile>>(
      context,
      MaterialPageRoute(
        builder: (_) => const CameraScreen(
            multiPage: true), // Always allow multi-page for scanning
        fullscreenDialog: true,
      ),
    );
    if (result != null && result.isNotEmpty) {
      final current = List<PlatformFile>.from(widget.files);
      // Scanning usually implies adding pages, so we don't clear even if tool.multi is false,
      // as scanning is an additive process.
      current.addAll(result);
      widget.onFilesSelected(current);
    }
  }

  /// Web fallback using ImagePicker (no live preview screen available).
  Future<void> _webCameraFallback() async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      try {
        final bytes = await photo.readAsBytes();
        final pFile = PlatformFile(
          name: photo.name,
          size: bytes.length,
          bytes: bytes,
        );
        final current = List<PlatformFile>.from(widget.files);
        if (!widget.tool.multi) current.clear();
        current.add(pFile);
        widget.onFilesSelected(current);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reading image: ${e.toString()}')),
        );
      }
    }
  }

  String _formatBytes(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(2)} MB';
  }

  IconData _fileIconFor(PlatformFile file) {
    final ext = (file.extension ?? '').toLowerCase();
    if (['jpg', 'jpeg', 'png', 'webp', 'heic'].contains(ext)) {
      return Icons.image_outlined;
    }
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDragging = widget.isDragging;

    return Column(
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _hovering = true),
          onExit: (_) => setState(() => _hovering = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: _pickFiles,
            child: DragTarget<List<PlatformFile>>(
              onWillAcceptWithDetails: (data) {
                widget.onDragUpdate(true);
                return true;
              },
              onAcceptWithDetails: (data) {
                widget.onDragUpdate(false);
                widget.onFilesSelected(data.data);
              },
              onLeave: (data) {
                widget.onDragUpdate(false);
              },
              builder: (context, candidateData, rejectedData) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  transform: Matrix4.translationValues(
                      0, (_hovering || isDragging) ? -3 : 0, 0),
                  child: DottedBorder(
                    options: RoundedRectDottedBorderOptions(
                      radius: const Radius.circular(22),
                      color: isDragging
                          ? const Color(0xFF10B981)
                          : _hovering
                              ? (isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED))
                              : (isDark
                                  ? const Color(0xFFA78BFA).withAlpha(102)
                                  : const Color(0xFF94A3B8)),
                      strokeWidth: isDragging ? 3 : 2,
                      dashPattern: const [8, 6],
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 44,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        color: isDragging
                            ? const Color(0xFF10B981).withAlpha(40)
                            : _hovering
                                ? (isDark
                                    ? const Color(0xFF7C3AED).withAlpha(30)
                                    : const Color(0xFF7C3AED).withAlpha(18))
                                : (isDark
                                    ? Colors.white.withAlpha(10)
                                    : const Color(0xFFF8FAFC)),
                        boxShadow: (_hovering || isDragging)
                            ? [
                                BoxShadow(
                                  color: isDragging
                                      ? const Color(0x4D10B981)
                                      : (isDark
                                          ? const Color(0x2E7C3AED)
                                          : const Color(0x1A7C3AED)),
                                  blurRadius: 40,
                                  spreadRadius: 4,
                                ),
                              ]
                            : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: isDragging
                                    ? [
                                        const Color(0xFF10B981).withAlpha(76),
                                        const Color(0xFF059669).withAlpha(51),
                                      ]
                                    : [
                                        const Color(0xFF7C3AED).withAlpha(76),
                                        const Color(0xFFDB2777).withAlpha(51),
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                color: isDragging
                                    ? const Color(0xFF10B981).withAlpha(89)
                                    : (isDark
                                        ? const Color(0xFFA78BFA).withAlpha(89)
                                        : const Color(0xFF7C3AED).withAlpha(100)),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDragging
                                      ? const Color(0xFF10B981).withAlpha(115)
                                      : const Color(0xFF7C3AED).withAlpha(
                                          (_hovering || isDragging) ? 115 : 56),
                                  blurRadius:
                                      (_hovering || isDragging) ? 36 : 20,
                                ),
                              ],
                            ),
                            child: Icon(
                              isDragging
                                  ? Icons.file_download_outlined
                                  : Icons.cloud_upload_outlined,
                              size: 34,
                              color: isDragging
                                  ? const Color(0xFF6EE7B7)
                                  : (_hovering || isDragging)
                                      ? (isDark
                                          ? const Color(0xFFC4B5FD)
                                          : const Color(0xFF6D28D9))
                                      : (isDark
                                          ? const Color(0xFFA78BFA)
                                          : const Color(0xFF7C3AED)),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            isDragging
                                ? 'Drop Files Here'
                                : 'Tap to Select File${widget.tool.multi ? "s" : ""}',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (!isDragging)
                            RichText(
                              text: TextSpan(
                                text: 'Accepted: ',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                                ),
                                children: [
                                  TextSpan(
                                    text: widget.tool.accept
                                        .toUpperCase()
                                        .replaceAll(',', '  ·  '),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? const Color(0xFFA78BFA)
                                          : const Color(0xFF7C3AED),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (!isDragging && widget.tool.supportsCamera) ...[
                            const SizedBox(height: 24),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _openCamera,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isDark
                                        ? const Color(0xFF7C3AED).withAlpha(50)
                                        : const Color(0xFF7C3AED).withAlpha(20),
                                    foregroundColor: isDark
                                        ? const Color(0xFFC4B5FD)
                                        : const Color(0xFF6D28D9),
                                    elevation: 0,
                                    side: BorderSide(
                                      color: isDark
                                          ? const Color(0xFF7C3AED).withAlpha(90)
                                          : const Color(0xFF7C3AED).withAlpha(60),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                                  label: Text(
                                    'Take Photo',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (!kIsWeb)
                                  ElevatedButton.icon(
                                    onPressed: _scanDocument,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark
                                          ? const Color(0xFF7C3AED).withAlpha(51)
                                          : const Color(0xFF7C3AED).withAlpha(20),
                                      foregroundColor: isDark
                                          ? const Color(0xFFC4B5FD)
                                          : const Color(0xFF6D28D9),
                                      elevation: 0,
                                      side: BorderSide(
                                        color: isDark
                                            ? const Color(0xFF7C3AED).withAlpha(89)
                                            : const Color(0xFF7C3AED).withAlpha(60),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.document_scanner_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Scan Document',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // ── Selected file chips ──
        if (widget.files.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...widget.files.asMap().entries.map((entry) {
            final f = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF7C3AED).withAlpha(25)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFA78BFA).withAlpha(76)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFFDB2777)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Icon(
                      _fileIconFor(f),
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          f.name,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatBytes(f.size),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark ? Colors.white54 : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      final updated = List<PlatformFile>.from(widget.files)
                        ..removeAt(entry.key);
                      widget.onFilesSelected(updated);
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? Colors.white.withAlpha(18) : Colors.black.withAlpha(10),
                        border: Border.all(
                          color: isDark ? Colors.white24 : Colors.black12,
                        ),
                      ),
                      child: Icon(
                        Icons.close,
                        size: 15,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }
}
