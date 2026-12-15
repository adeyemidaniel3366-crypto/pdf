import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

enum AppPermissionType {
  camera,
  photos,
  storage,
}

class PermissionExplanationDialog extends StatelessWidget {
  final AppPermissionType permissionType;
  final VoidCallback onContinue;

  const PermissionExplanationDialog({
    super.key,
    required this.permissionType,
    required this.onContinue,
  });

  static Future<bool> requestWithExplanation(
    BuildContext context,
    AppPermissionType permissionType,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PermissionExplanationDialog(
        permissionType: permissionType,
        onContinue: () => Navigator.of(ctx).pop(true),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);

    IconData icon;
    String title;
    String description;

    switch (permissionType) {
      case AppPermissionType.camera:
        icon = Icons.camera_alt_outlined;
        title = loc.translate('camera_permission_title');
        description = loc.translate('camera_permission_desc');
        break;
      case AppPermissionType.photos:
        icon = Icons.photo_library_outlined;
        title = loc.translate('photos_permission_title');
        description = loc.translate('photos_permission_desc');
        break;
      case AppPermissionType.storage:
        icon = Icons.folder_open_outlined;
        title = loc.translate('storage_permission_title');
        description = loc.translate('storage_permission_desc');
        break;
    }

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF14141E) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0072FF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF0072FF), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        description,
        style: theme.textTheme.bodyMedium?.copyWith(
          height: 1.5,
          color: isDark ? Colors.white70 : Colors.black87,
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            loc.translate('cancel'),
            style: TextStyle(
              color: isDark ? Colors.white60 : Colors.black54,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0072FF),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: onContinue,
          child: Text(
            loc.translate('continue_btn'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
