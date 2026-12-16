import '../platform/platform_io.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';
import '../models/convert_tool.dart';
import '../services/conversion_service.dart';
import '../screens/recent_conversions_screen.dart';
import 'glass_card.dart';
import 'storage_location_sheet.dart';

class SuccessView extends StatelessWidget {
  final ConvertTool tool;
  final String format;
  final List<PlatformFile> files;
  final List<ConversionResult> results;
  final VoidCallback onReset;

  const SuccessView({
    super.key,
    required this.tool,
    required this.format,
    required this.files,
    required this.results,
    required this.onReset,
  });

  Future<void> _openFile(BuildContext context, ConversionResult result) async {
    if (kIsWeb) {
      await _downloadFileFallback(context, result);
      return;
    }
    final path = result.savedPath;
    final messenger = ScaffoldMessenger.of(context);
    if (path == null || path.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't open the PDF: File path is not available"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    final file = File(path);
    if (!await file.exists()) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("Couldn't open the PDF: File does not exist at $path"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      final openResult = await OpenFilex.open(path);
      if (openResult.type != ResultType.done) {
        messenger.showSnackBar(
          SnackBar(
            content: Text("Couldn't open the PDF: ${openResult.message}"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("Couldn't open the PDF: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _shareFile(BuildContext context, ConversionResult result) async {
    final path = result.savedPath;
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final originRect = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

    if (kIsWeb) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(result.bytes, name: result.filename)],
            text: 'Converted: ${result.filename}',
            sharePositionOrigin: originRect,
          ),
        );
      } catch (_) {
        if (context.mounted) {
          await _downloadFileFallback(context, result);
        }
      }
      return;
    }
    if (path == null || path.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't share the PDF: File path is not available"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    final file = File(path);
    if (!await file.exists()) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("Couldn't share the PDF: File does not exist at $path"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          text: 'Converted: ${result.filename}',
          sharePositionOrigin: originRect,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("Couldn't share the PDF: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _downloadFileFallback(BuildContext context, ConversionResult result) async {
    try {
      await FileSaver.instance.saveFile(
        name: result.filename,
        bytes: result.bytes,
        mimeType: MimeType.other,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Saved to Downloads folder: ${result.filename}',
              style: GoogleFonts.inter(fontSize: 13),
            ),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Couldn't save to Downloads: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fileLabel =
        files.length == 1 ? '"${files.first.name}"' : '${files.length} files';
    final outputMsg = tool.id == 'image-to-pdf'
        ? 'have been merged into a PDF'
        : tool.id == 'merge-pdf'
            ? 'have been merged into one PDF'
            : 'have been converted to .$format';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Success icon ──
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF059669), Color(0xFF10B981)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF059669).withAlpha(102),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFF059669).withAlpha(153),
                  ),
                ),
                child: const Icon(Icons.check_circle_outline,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(height: 18),

              Text(
                'Conversion Complete! 🎉',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$fileLabel $outputMsg.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),

              // ── Results file cards with Open and Share ──
              ...results.map((res) => _ResultFileCard(
                    result: res,
                    isDark: isDark,
                    onOpen: () => _openFile(context, res),
                    onShare: () => _shareFile(context, res),
                    onSaveToDownloads: () => _downloadFileFallback(context, res),
                  )),

              const SizedBox(height: 14),

              // ── Secondary location banner ──
              const StorageDirectoryBanner(),
              const SizedBox(height: 20),

              // ── Actions Footer ──
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.folder_shared_rounded, size: 16),
                    label: const Text('Recent Files'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0072FF),
                      side: _borderSide(isDark),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RecentConversionsScreen(),
                        ),
                      );
                    },
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Convert Another'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                      foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: onReset,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  BorderSide _borderSide(bool isDark) {
    return BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1));
  }
}

// ════════════════════════════════════════════════════════════
// Result File Card: Prominent Name, Open & Share, Secondary Path
// ════════════════════════════════════════════════════════════
class _ResultFileCard extends StatelessWidget {
  final ConversionResult result;
  final bool isDark;
  final VoidCallback onOpen;
  final VoidCallback onShare;
  final VoidCallback onSaveToDownloads;

  const _ResultFileCard({
    required this.result,
    required this.isDark,
    required this.onOpen,
    required this.onShare,
    required this.onSaveToDownloads,
  });

  @override
  Widget build(BuildContext context) {
    final sizeStr = ConversionService().formatFileSize(result.bytes.length);
    final extUpper = result.extension.toUpperCase();
    final hasPath = result.savedPath != null && result.savedPath!.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: File Icon + File Name + Size ──
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.redAccent.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    extUpper,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.filename,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$sizeStr • Ready to open or share',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ── Two Primary Working Buttons: Open & Share ──
          Row(
            children: [
              Expanded(
                child: _VibrantActionButton(
                  icon: Icons.launch_rounded,
                  label: 'Open',
                  gradientColors: const [Color(0xFF0072FF), Color(0xFF00C6FF)],
                  onTap: onOpen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _VibrantActionButton(
                  icon: Icons.share_rounded,
                  label: 'Share',
                  gradientColors: const [Color(0xFF7C3AED), Color(0xFFDB2777)],
                  onTap: onShare,
                ),
              ),
            ],
          ),

          // ── Secondary Location Info: Clickable Link to Containing Folder ──
          if (hasPath && !kIsWeb) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.black26 : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark ? Colors.white10 : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.folder_open_rounded,
                    size: 15,
                    color: Color(0xFF0072FF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () {
                        final parentPath = File(result.savedPath!).parent.path;
                        StorageLocationSheet.openFolder(context, parentPath);
                      },
                      child: Tooltip(
                        message: 'Tap to open containing folder',
                        child: Text(
                          result.savedPath!,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10.5,
                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                            decoration: TextDecoration.underline,
                            decorationColor: const Color(0xFF0072FF).withValues(alpha: 0.5),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: () {
                      final parentPath = File(result.savedPath!).parent.path;
                      StorageLocationSheet.openFolder(context, parentPath);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0072FF).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.launch_rounded, size: 11, color: Color(0xFF0072FF)),
                          SizedBox(width: 3),
                          Text(
                            'Folder',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0072FF)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: result.savedPath!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('File path copied to clipboard'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: isDark ? Colors.white60 : const Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Modern Vibrant Button
// ════════════════════════════════════════════════════════════
class _VibrantActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _VibrantActionButton({
    required this.icon,
    required this.label,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  State<_VibrantActionButton> createState() => _VibrantActionButtonState();
}

class _VibrantActionButtonState extends State<_VibrantActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        transform: Matrix4.translationValues(0, _pressed ? 2 : 0, 0),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: widget.gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: _pressed
              ? []
              : [
                  BoxShadow(
                    color: widget.gradientColors.first.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Storage Directory Banner (Displays canonical output directory)
// ════════════════════════════════════════════════════════════
class StorageDirectoryBanner extends StatelessWidget {
  const StorageDirectoryBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<String>(
      future: ConversionService.getStorageLocationPath(),
      builder: (context, snapshot) {
        final path = snapshot.data ?? 'App Documents / converted';
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF0072FF).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF0072FF).withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.folder_special_rounded, color: Color(0xFF0072FF), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Storage Location on Device:',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Clickable link directly to open folder
              InkWell(
                onTap: () => StorageLocationSheet.openFolder(context, path),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          path,
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Color(0xFF0072FF)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  InkWell(
                    onTap: () => StorageLocationSheet.openFolder(context, path),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0072FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.folder_open_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            'Open Folder',
                            style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => StorageLocationSheet.show(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                        border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.drive_file_move_rounded, size: 14, color: Color(0xFF7C3AED)),
                          SizedBox(width: 5),
                          Text(
                            'Change Folder',
                            style: TextStyle(fontSize: 11, color: Color(0xFF7C3AED), fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: path));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Folder path copied!'), duration: Duration(seconds: 1)),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: isDark ? Colors.white24 : Colors.black26),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy_rounded, size: 13, color: isDark ? Colors.white70 : Colors.black87),
                          const SizedBox(width: 4),
                          Text(
                            'Copy Link',
                            style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black87),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
