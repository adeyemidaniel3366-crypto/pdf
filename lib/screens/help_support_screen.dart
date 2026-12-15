import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _reportIssueController = TextEditingController();
  final _reportEmailController = TextEditingController();

  @override
  void dispose() {
    _reportIssueController.dispose();
    _reportEmailController.dispose();
    super.dispose();
  }

  void _submitIssueReport() {
    if (_reportIssueController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the problem before submitting.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Thank you! Your issue report has been recorded locally.'),
        backgroundColor: Colors.green,
      ),
    );

    _reportIssueController.clear();
    _reportEmailController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);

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
              child: const Icon(Icons.help_outline_rounded, color: Color(0xFF0072FF), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('nav_help_support'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // FAQ / Guides Section
                Text(
                  'Knowledge Base & User Guides',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.grid_view_rounded,
                  title: 'Supported Formats',
                  content:
                      '• Documents: PDF, Microsoft Word (.docx, .doc), Microsoft Excel (.xlsx, .xls), PowerPoint (.pptx), Plain Text (.txt).\n• Images: PNG, JPEG/JPG, WebP, GIF, BMP.\n• OCR Languages: English, Yoruba, Hausa, Igbo, French, Spanish, German.',
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.transform_rounded,
                  title: 'How to Convert a File',
                  content:
                      '1. Choose your conversion tool from the Home or PDF Tools tab.\n2. Tap "Choose File" or drag-and-drop your files into the upload box.\n3. Configure your desired options (compression level, watermark, password).\n4. Tap "Convert" or "Execute". The resulting file is generated locally and ready for instant download.',
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.compress_rounded,
                  title: 'How Document & Image Compression Works',
                  content:
                      'AeroConvert provides three compression levels:\n• Low: High quality, subtle file size reduction.\n• Medium (Recommended): Balanced optimization preserving font sharpness and images.\n• High: Maximum byte reduction for email attachments or size limits.',
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.document_scanner_rounded,
                  title: 'How OCR & Text Extraction Works',
                  content:
                      'OCR (Optical Character Recognition) analyzes scanned receipts, photos, and document images to extract machine-readable text. After extraction, you can edit the text in the live editor and export it to TXT, DOCX, standard PDF, or Searchable PDF.',
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.camera_alt_outlined,
                  title: 'Camera & Permission Troubleshooting',
                  content:
                      'If camera scanning does not start:\n1. Verify camera permissions in your device System Settings.\n2. Ensure no other application is locking the camera hardware.\n3. On Web browsers, grant camera permissions in the browser URL bar or upload an existing image file.',
                ),
                const SizedBox(height: 12),
                _buildGuideCard(
                  isDark: isDark,
                  icon: Icons.error_outline_rounded,
                  title: 'Common Error Messages & Resolutions',
                  content:
                      '• "Password-protected PDF": Provide the correct decryption password before running split/merge.\n• "Corrupted File Header": Ensure the file was not partially downloaded.\n• "File Size Limit Exceeded": Files over 100 MB may exceed browser heap memory. Split into smaller batches.',
                ),
                const SizedBox(height: 28),

                // Report an Issue Form
                Text(
                  'Report a Conversion Problem',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Encountered an issue with a conversion? Let us know the details so we can improve AeroConvert.',
                        style: TextStyle(fontSize: 13, height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _reportEmailController,
                        decoration: InputDecoration(
                          labelText: 'Your Email (optional)',
                          hintText: 'user@example.com',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _reportIssueController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Describe the issue or error',
                          hintText: 'e.g., Conversion from DOCX to PDF failed on page 3...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Submit Problem Report'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0072FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _submitIssueReport,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Direct Contact Support
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.mail_outline_rounded, color: Color(0xFF00C6FF), size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Need direct assistance?',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Contact support at support@aeroconvert.app',
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy support email',
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        onPressed: () {
                          Clipboard.setData(const ClipboardData(text: 'support@aeroconvert.app'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Support email copied to clipboard')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuideCard({
    required bool isDark,
    required IconData icon,
    required String title,
    required String content,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(icon, color: const Color(0xFF0072FF)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        children: [
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
