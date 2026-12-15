import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/conversion_service.dart';
import '../services/saf_storage_service.dart';
import '../screens/recent_conversions_screen.dart';

class StorageLocationSheet {
  static Future<void> openFolder(
      BuildContext context, String folderPath) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Files are downloaded directly in your browser.')),
      );
      return;
    }

    try {
      final res = await OpenFilex.open(folderPath);
      if (res.type != ResultType.done && context.mounted) {
        // Fallback: Open in-app Recent Files browser which scans the active directory
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecentConversionsScreen()),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Viewing folder contents in Recent Files: $folderPath'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecentConversionsScreen()),
        );
      }
    }
  }

  static Future<void> show(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<SettingsProvider>(
          builder: (context, settings, _) {
            final hasCustom = settings.hasCustomStoragePath;

            return Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              decoration: BoxDecoration(
                color: isDark ? Colors.black : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                ),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 20,
                      offset: Offset(0, -4)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF0072FF).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.folder_special_rounded,
                            color: Color(0xFF0072FF), size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'File Storage Location',
                              style: GoogleFonts.inter(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Choose where your converted files are saved',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: isDark
                                    ? Colors.white60
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Active path banner with Open Folder link
                  FutureBuilder<String>(
                    future: ConversionService.getStorageLocationPath(),
                    builder: (context, snapshot) {
                      final currentPath = snapshot.data ?? 'Resolving path...';
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? Colors.white12
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Current Location:',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF475569),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (hasCustom
                                            ? Colors.purple
                                            : Colors.green)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    hasCustom
                                        ? 'CUSTOM FOLDER'
                                        : 'DEFAULT APP STORAGE',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: hasCustom
                                          ? Colors.purpleAccent
                                          : Colors.green,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              currentPath,
                              style: TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: isDark
                                    ? const Color(0xFF93C5FD)
                                    : const Color(0xFF1E40AF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                InkWell(
                                  onTap: () => openFolder(context, currentPath),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0072FF),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.folder_open_rounded,
                                            size: 14, color: Colors.white),
                                        SizedBox(width: 5),
                                        Text(
                                          'Open Folder',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    Clipboard.setData(
                                        ClipboardData(text: currentPath));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Folder path copied!'),
                                          duration: Duration(seconds: 1)),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 5),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: isDark
                                              ? Colors.white24
                                              : Colors.black26),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.copy_rounded,
                                            size: 13,
                                            color: isDark
                                                ? Colors.white70
                                                : Colors.black87),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Copy Link',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: isDark
                                                  ? Colors.white70
                                                  : Colors.black87),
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
                  ),
                  const SizedBox(height: 20),

                  // Option 1: Pick Custom Directory on phone
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0)),
                    ),
                    leading: const Icon(Icons.drive_folder_upload_rounded,
                        color: Color(0xFF7C3AED)),
                    title: const Text('Choose Custom Folder on Device'),
                    subtitle: Text(
                      SafStorageService.isSupported
                          ? 'Choose a shared phone folder. Access is remembered for future saves.'
                          : 'Pick any folder (Downloads, Documents, or SD Card).',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      Navigator.pop(ctx);
                      try {
                        final picked = await settings.pickCustomStoragePath();
                        if (picked != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Save location updated to: $picked'),
                              backgroundColor: const Color(0xFF059669),
                            ),
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Could not access that folder: $error'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 10),

                  // Option 2: Reset to default app storage
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                          color: isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0)),
                    ),
                    leading: const Icon(Icons.settings_backup_restore_rounded,
                        color: Color(0xFF0072FF)),
                    title: const Text('Reset to Default App Storage'),
                    subtitle: const Text(
                        'Store safely in app documents / converted folder.'),
                    trailing: !hasCustom
                        ? const Icon(Icons.check_circle_rounded,
                            color: Colors.green)
                        : null,
                    onTap: () async {
                      await settings.resetStoragePathToDefault();
                      if (context.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Reverted to default app storage directory.'),
                            backgroundColor: Color(0xFF059669),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
