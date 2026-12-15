import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../services/conversion_service.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';
import 'legal_document_screen.dart';

class PrivacyCenterScreen extends StatefulWidget {
  const PrivacyCenterScreen({super.key});

  @override
  State<PrivacyCenterScreen> createState() => _PrivacyCenterScreenState();
}

class _PrivacyCenterScreenState extends State<PrivacyCenterScreen> {
  final ConversionService _conversionService = ConversionService();
  bool _isExporting = false;

  Future<void> _exportPrivacyData() async {
    setState(() => _isExporting = true);
    try {
      final historyJson = context.read<HistoryProvider>().exportHistoryJson();
      final settings = context.read<SettingsProvider>();

      final exportBundle = '''{
  "application": "AeroConvert",
  "export_date": "${DateTime.now().toIso8601String()}",
  "user_settings": {
    "theme_mode": "${settings.themeMode.name}",
    "language": "${settings.languageCode}",
    "default_compression": "${settings.defaultCompression}",
    "default_ocr_language": "${settings.defaultOcrLanguage}",
    "favorites": ${jsonEncode(settings.favoriteTools.toList())}
  },
  "conversion_history_metadata": $historyJson
}''';

      await _conversionService.downloadFile(
        Uint8List.fromList(exportBundle.codeUnits),
        'aeroconvert_privacy_data_export.json',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Privacy data bundle exported successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export data: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  Future<void> _clearTemporaryFiles() async {
    try {
      final cleared = await _conversionService.clearTempCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cleared ? 'Temporary cache cleared.' : 'No temporary files to clear on this platform.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error clearing cache: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _resetAllData() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
        title: const Text('Reset All Local Data?'),
        content: const Text(
          'This will delete your conversion history and reset all preferences to default. Your original device files will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset Everything', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final history = context.read<HistoryProvider>();
      final settings = context.read<SettingsProvider>();
      await history.clearHistory();
      await settings.resetAllSettings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Application data and preferences have been reset.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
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
                color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.shield_rounded, color: Color(0xFF00C6FF), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('nav_privacy_center'),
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
                // Privacy Promise Guarantee Card
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.lock_rounded, color: Colors.greenAccent, size: 28),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '100% Client-Side Local Processing',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Your files and document contents are never uploaded to any cloud server. All PDF conversions, OCR parsing, and manipulations are processed locally in your device memory.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: isDark ? Colors.white70 : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Local Data & Privacy Controls
                Text(
                  'Local Data Controls',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.download_for_offline_rounded, color: Color(0xFF0072FF)),
                        title: const Text('Export My Privacy & History Data'),
                        subtitle: const Text('Download a JSON bundle of all metadata saved on this device.'),
                        trailing: _isExporting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: _isExporting ? null : _exportPrivacyData,
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.cleaning_services_rounded, color: Colors.orangeAccent),
                        title: const Text('Clear Temporary Files & Cache'),
                        subtitle: const Text('Purge local sandboxed rendering cache and intermediate files.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _clearTemporaryFiles,
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.history_toggle_off_rounded, color: Colors.redAccent),
                        title: const Text('Clear Conversion History'),
                        subtitle: const Text('Delete all local logs of past conversions.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await context.read<HistoryProvider>().clearHistory();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Conversion history cleared.')),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.restart_alt_rounded, color: Colors.red),
                        title: const Text('Reset All Application Data'),
                        subtitle: const Text('Reset theme, preferences, and delete history.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: _resetAllData,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Legal Documents Section
                Text(
                  'Legal Agreements & Policies',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      _buildLegalLink(
                        context,
                        icon: Icons.privacy_tip_rounded,
                        title: loc.translate('privacy_policy'),
                        docType: LegalDocType.privacyPolicy,
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildLegalLink(
                        context,
                        icon: Icons.description_rounded,
                        title: loc.translate('terms_of_use'),
                        docType: LegalDocType.termsOfUse,
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildLegalLink(
                        context,
                        icon: Icons.cookie_rounded,
                        title: loc.translate('cookie_policy'),
                        docType: LegalDocType.cookiePolicy,
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildLegalLink(
                        context,
                        icon: Icons.verified_user_rounded,
                        title: loc.translate('acceptable_use'),
                        docType: LegalDocType.acceptableUse,
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildLegalLink(
                        context,
                        icon: Icons.copyright_rounded,
                        title: loc.translate('copyright_policy'),
                        docType: LegalDocType.copyrightTakedown,
                      ),
                      const Divider(height: 1, indent: 56),
                      _buildLegalLink(
                        context,
                        icon: Icons.delete_forever_rounded,
                        title: loc.translate('data_deletion_instructions'),
                        docType: LegalDocType.dataDeletion,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Cloud Storage Honest Disclosure
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, color: isDark ? Colors.white38 : Colors.black38, size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cloud Sync & Cloud Storage',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Cloud integration is not active in this release. We do not provide fake upload buttons. Cloud backup will arrive in a future update with end-to-end encryption.',
                              style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54),
                            ),
                          ],
                        ),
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

  Widget _buildLegalLink(
    BuildContext context, {
    required IconData icon,
    required String title,
    required LegalDocType docType,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF00C6FF), size: 22),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => LegalDocumentScreen(docType: docType)),
        );
      },
    );
  }
}
