import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';
import 'settings_screen.dart';
import 'recent_conversions_screen.dart';
import '../widgets/vibrant_icon_button.dart';

class FavoritesScreen extends StatelessWidget {
  final Function(String toolId)? onSelectTool;

  const FavoritesScreen({super.key, this.onSelectTool});

  static const List<Map<String, dynamic>> allTools = [
    {
      'id': 'pdf_to_word',
      'name': 'PDF to Word',
      'category': 'PDF Conversion',
      'icon': Icons.description_rounded,
      'color': Color(0xFF0072FF),
    },
    {
      'id': 'word_to_pdf',
      'name': 'Word to PDF',
      'category': 'PDF Conversion',
      'icon': Icons.picture_as_pdf_rounded,
      'color': Color(0xFF00C6FF),
    },
    {
      'id': 'pdf_to_excel',
      'name': 'PDF to Excel',
      'category': 'PDF Conversion',
      'icon': Icons.table_chart_rounded,
      'color': Color(0xFF107C41),
    },
    {
      'id': 'excel_to_pdf',
      'name': 'Excel to PDF',
      'category': 'PDF Conversion',
      'icon': Icons.table_view_rounded,
      'color': Color(0xFF1F8A70),
    },
    {
      'id': 'pdf_to_image',
      'name': 'PDF to Image',
      'category': 'Image Tools',
      'icon': Icons.image_rounded,
      'color': Color(0xFFFF5E62),
    },
    {
      'id': 'image_to_pdf',
      'name': 'Image to PDF',
      'category': 'PDF Conversion',
      'icon': Icons.photo_library_rounded,
      'color': Color(0xFFFF9966),
    },
    {
      'id': 'compress_pdf',
      'name': 'Compress PDF',
      'category': 'PDF Tools',
      'icon': Icons.compress_rounded,
      'color': Color(0xFF7F00FF),
    },
    {
      'id': 'compress_image',
      'name': 'Compress Image',
      'category': 'Image Tools',
      'icon': Icons.photo_size_select_small_rounded,
      'color': Color(0xFFE100FF),
    },
    {
      'id': 'merge_pdf',
      'name': 'Merge PDFs',
      'category': 'PDF Tools',
      'icon': Icons.call_merge_rounded,
      'color': Color(0xFF00C6FF),
    },
    {
      'id': 'split_pdf',
      'name': 'Split PDF',
      'category': 'PDF Tools',
      'icon': Icons.call_split_rounded,
      'color': Color(0xFFFF416C),
    },
    {
      'id': 'ocr_scan',
      'name': 'OCR & Text Scanner',
      'category': 'OCR & Scanning',
      'icon': Icons.document_scanner_rounded,
      'color': Color(0xFF0072FF),
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();
    final favoriteIds = settings.favoriteTools;
    final bottomInset = 110.0 + MediaQuery.of(context).padding.bottom;

    final favoriteToolsList = allTools.where((t) => favoriteIds.contains(t['id'])).toList();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.translate('nav_favorites'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          VibrantIconButton(
            icon: Icons.history_rounded,
            tooltip: 'Conversion History',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RecentConversionsScreen()),
            ),
          ),
          VibrantIconButton(
            icon: Icons.settings_outlined,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Pinned Quick-Tools',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Access your most frequently used converters and utilities instantly.',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),

                if (favoriteToolsList.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(
                            Icons.star_outline_rounded,
                            size: 64,
                            color: isDark ? Colors.white24 : Colors.black26,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            loc.translate('no_favorites_yet'),
                            style: TextStyle(
                              fontSize: 16,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap the star on any tool below to pin it to your favorites.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 280,
                      mainAxisExtent: 116,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: favoriteToolsList.length,
                    itemBuilder: (context, index) {
                      final tool = favoriteToolsList[index];
                      return _buildToolCard(context, tool, isDark, settings, isPinned: true);
                    },
                  ),

                const SizedBox(height: 36),
                const Divider(),
                const SizedBox(height: 20),
                Text(
                  'All Available Tools (Tap star to pin/unpin)',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 280,
                    mainAxisExtent: 110,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: allTools.length,
                  itemBuilder: (context, index) {
                    final tool = allTools[index];
                    final isFav = favoriteIds.contains(tool['id']);
                    return _buildToolCard(context, tool, isDark, settings, isPinned: isFav);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolCard(
    BuildContext context,
    Map<String, dynamic> tool,
    bool isDark,
    SettingsProvider settings, {
    required bool isPinned,
  }) {
    final toolId = tool['id'] as String;
    final name = tool['name'] as String;
    final category = tool['category'] as String;
    final icon = tool['icon'] as IconData;
    final color = tool['color'] as Color;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        if (onSelectTool != null) {
          onSelectTool!(toolId);
        }
      },
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    category,
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                isPinned ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isPinned ? Colors.amber : (isDark ? Colors.white30 : Colors.black26),
                size: 20,
              ),
              onPressed: () => settings.toggleFavoriteTool(toolId),
            ),
          ],
        ),
      ),
    );
  }
}
