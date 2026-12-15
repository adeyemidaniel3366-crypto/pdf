import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/history_provider.dart';
import '../services/conversion_service.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';
import 'legal_document_screen.dart';
import 'help_support_screen.dart';
import 'privacy_center_screen.dart';
import 'recent_conversions_screen.dart';
import '../widgets/storage_location_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();
    final conversionService = ConversionService();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.settings_rounded, color: Color(0xFFA78BFA), size: 20),
            ),
            const SizedBox(width: 10),
            Text(loc.translate('nav_settings')),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Quick Access Features (Moved from bottom bar)
                Text(
                  'Quick Access & Tools',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.history_rounded, color: Color(0xFFA78BFA), size: 20),
                        ),
                        title: Text(loc.translate('nav_recent_conversions')),
                        subtitle: const Text('View and manage past conversion jobs.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RecentConversionsScreen()),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.shield_outlined, color: Color(0xFF00C6FF), size: 20),
                        ),
                        title: Text(loc.translate('nav_privacy_center')),
                        subtitle: const Text('Local security, sandboxing & data isolation.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PrivacyCenterScreen()),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.help_outline_rounded, color: Color(0xFF10B981), size: 20),
                        ),
                        title: Text(loc.translate('nav_help_support')),
                        subtitle: const Text('Guides, supported formats & troubleshooting.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Appearance & Language
                Text(
                  'Appearance & Language',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.palette_outlined, color: Color(0xFF7C3AED)),
                        title: Text(loc.translate('theme_mode')),
                        subtitle: Text(
                          settings.themeMode == ThemeMode.system
                              ? 'System Default'
                              : (settings.themeMode == ThemeMode.dark ? 'Dark Mode (OLED Black)' : 'Light Mode (Pure White)'),
                        ),
                        trailing: DropdownButton<ThemeMode>(
                          value: settings.themeMode,
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
                            DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                            DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                          ],
                          onChanged: (mode) {
                            if (mode != null) settings.setThemeMode(mode);
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.language_rounded, color: Color(0xFF00C6FF)),
                        title: Text(loc.translate('language')),
                        subtitle: Text(
                          AppLocalizations.supportedLanguages[settings.languageCode] ?? 'English',
                        ),
                        trailing: DropdownButton<String>(
                          value: AppLocalizations.supportedLanguages.containsKey(settings.languageCode)
                              ? settings.languageCode
                              : 'en',
                          underline: const SizedBox(),
                          items: AppLocalizations.supportedLanguages.entries.map((e) {
                            return DropdownMenuItem(
                              value: e.key,
                              child: Text(e.value),
                            );
                          }).toList(),
                          onChanged: (code) {
                            if (code != null) settings.setLanguageCode(code);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Conversion Defaults
                Text(
                  'Conversion & Output Defaults',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.compress_rounded, color: Colors.purpleAccent),
                        title: Text(loc.translate('default_compression')),
                        subtitle: Text(settings.defaultCompression.toUpperCase()),
                        trailing: DropdownButton<String>(
                          isDense: true,
                          value: ['low', 'medium', 'high'].contains(settings.defaultCompression)
                              ? settings.defaultCompression
                              : 'medium',
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: 'low', child: Text('Low')),
                            DropdownMenuItem(value: 'medium', child: Text('Medium')),
                            DropdownMenuItem(value: 'high', child: Text('High')),
                          ],
                          onChanged: (val) {
                            if (val != null) settings.setDefaultCompression(val);
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.translate_rounded, color: Colors.blueAccent),
                        title: Text(loc.translate('default_ocr_language')),
                        subtitle: Text(settings.defaultOcrLanguage.toUpperCase()),
                        trailing: DropdownButton<String>(
                          value: ['en', 'fr', 'yo', 'ha', 'ig', 'es', 'de'].contains(settings.defaultOcrLanguage)
                              ? settings.defaultOcrLanguage
                              : 'en',
                          underline: const SizedBox(),
                          items: const [
                            DropdownMenuItem(value: 'en', child: Text('English')),
                            DropdownMenuItem(value: 'fr', child: Text('French')),
                            DropdownMenuItem(value: 'yo', child: Text('Yoruba')),
                            DropdownMenuItem(value: 'ha', child: Text('Hausa')),
                            DropdownMenuItem(value: 'ig', child: Text('Igbo')),
                            DropdownMenuItem(value: 'es', child: Text('Spanish')),
                            DropdownMenuItem(value: 'de', child: Text('German')),
                          ],
                          onChanged: (val) {
                            if (val != null) settings.setDefaultOcrLanguage(val);
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.key_rounded, color: Colors.tealAccent),
                        title: const Text('Cloud OCR API Key'),
                        subtitle: Text(
                          settings.hasCustomOcrApiKey
                              ? 'Custom key configured'
                              : 'Using default fallback key (rate-limited)',
                        ),
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () async {
                          final controller = TextEditingController(
                            text: settings.customOcrApiKey ?? '',
                          );
                          final saved = await showDialog<String?>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: isDark ? Colors.black : Colors.white,
                              title: const Text('Cloud OCR.space API Key'),
                              content: TextField(
                                controller: controller,
                                obscureText: true,
                                decoration: const InputDecoration(
                                  hintText: 'Leave empty to use default',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, controller.text),
                                  child: const Text('Save'),
                                ),
                              ],
                            ),
                          );
                          controller.dispose();
                          if (saved != null) {
                            await settings.setCustomOcrKey(saved);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    saved.trim().isEmpty
                                        ? 'Reverted to default OCR API key.'
                                        : 'Custom OCR API key saved.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      SwitchListTile(
                        secondary: const Icon(Icons.auto_delete_outlined, color: Colors.orangeAccent),
                        title: const Text('Auto-Delete Temporary Files'),
                        subtitle: const Text('Purge intermediate rendering caches when conversions finish.'),
                        value: settings.autoDeleteTempFiles,
                        onChanged: (val) => settings.setAutoDeleteTempFiles(val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Data & Storage
                Text(
                  'Data & Storage',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.folder_open_rounded, color: Color(0xFF00C6FF)),
                        title: Row(
                          children: [
                            const Flexible(
                              child: Text(
                                'Saved File Directory on Phone',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (settings.hasCustomStoragePath ? Colors.purple : Colors.green).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                settings.hasCustomStoragePath ? 'CUSTOM' : 'DEFAULT',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: settings.hasCustomStoragePath ? Colors.purpleAccent : Colors.green,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: FutureBuilder<String>(
                          future: ConversionService.getStorageLocationPath(),
                          builder: (context, snapshot) {
                            return Text(
                              snapshot.data ?? 'Resolving path...',
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                            );
                          },
                        ),
                        trailing: OutlinedButton.icon(
                          icon: const Icon(Icons.tune_rounded, size: 14),
                          label: const Text('Manage', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => StorageLocationSheet.show(context),
                        ),
                        onTap: () => StorageLocationSheet.show(context),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.cleaning_services_rounded, color: Colors.amber),
                        title: const Text('Clear Temporary Cache'),
                        subtitle: const Text('Purge local sandboxed files.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          await conversionService.clearTempCache();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Temporary cache cleared.')),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.history_toggle_off_rounded, color: Colors.redAccent),
                        title: Text(loc.translate('clear_history')),
                        subtitle: const Text('Permanently remove all local conversion records.'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Clear conversion history?'),
                              content: const Text(
                                'This removes all local conversion records. Saved output files are not deleted.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                  ),
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(true),
                                  child: const Text('Clear'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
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
                        leading: const Icon(Icons.download_rounded, color: Color(0xFF10B981)),
                        title: const Text('Export Settings & History'),
                        subtitle: const Text('Copy backup JSON to clipboard.'),
                        trailing: const Icon(Icons.copy_rounded, size: 18),
                        onTap: () async {
                          final history = context.read<HistoryProvider>();
                          final payload = jsonEncode({
                            'settings': jsonDecode(settings.exportSettingsJson()),
                            'history': jsonDecode(history.exportHistoryJson()),
                          });
                          await Clipboard.setData(ClipboardData(text: payload));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Settings & history JSON copied to clipboard.')),
                            );
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.upload_rounded, color: Color(0xFF2563EB)),
                        title: const Text('Import Settings & History'),
                        subtitle: const Text('Paste an exported AeroConvert backup.'),
                        trailing: const Icon(Icons.paste_rounded, size: 18),
                        onTap: () async {
                          final clipboard = await Clipboard.getData(
                            Clipboard.kTextPlain,
                          );
                          final payload = clipboard?.text?.trim();
                          if (payload == null || payload.isEmpty) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Clipboard does not contain a backup.'),
                                ),
                              );
                            }
                            return;
                          }

                          try {
                            final decoded = jsonDecode(payload);
                            if (decoded is! Map) {
                              throw const FormatException(
                                'Invalid AeroConvert backup.',
                              );
                            }
                            final backup =
                                decoded.cast<String, dynamic>();
                            if (backup['settings'] is Map) {
                              await settings.importSettingsJson(
                                jsonEncode(backup['settings']),
                              );
                            }
                            if (backup['history'] is List) {
                              await context
                                  .read<HistoryProvider>()
                                  .importHistoryJson(
                                    jsonEncode(backup['history']),
                                  );
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Settings and history imported successfully.',
                                  ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not import backup: $error'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Legal & Compliance
                Text(
                  'Legal & Compliance',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined, color: Color(0xFF00C6FF)),
                        title: Text(loc.translate('privacy_policy')),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LegalDocumentScreen(docType: LegalDocType.privacyPolicy),
                            ),
                          );
                        },
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.description_outlined, color: Color(0xFF0072FF)),
                        title: Text(loc.translate('terms_of_use')),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LegalDocumentScreen(docType: LegalDocType.termsOfUse),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // App Version & Credits
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        margin: const EdgeInsets.only(bottom: 10),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C3AED).withValues(alpha: 0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icons/app_icon.png',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Text(
                        'AeroConvert v1.2.0 (Build 2026.09)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Fast, Secure & 100% Client-Side Local Conversions',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white24 : Colors.black26,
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
}
