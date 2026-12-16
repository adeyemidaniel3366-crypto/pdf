import '../platform/platform_io.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/history_provider.dart';
import '../models/conversion_record.dart';
import '../widgets/glass_card.dart';
import '../l10n/app_localizations.dart';
import '../services/conversion_service.dart';
import '../widgets/storage_location_sheet.dart';

class RecentConversionsScreen extends StatefulWidget {
  final Function(String toolId)? onRepeatConversion;

  const RecentConversionsScreen({super.key, this.onRepeatConversion});

  @override
  State<RecentConversionsScreen> createState() => _RecentConversionsScreenState();
}

class _RecentConversionsScreenState extends State<RecentConversionsScreen>
    with SingleTickerProviderStateMixin {
  final ConversionService _conversionService = ConversionService();
  late TabController _tabController;
  String _searchQuery = '';

  List<File> _scannedFiles = [];
  bool _isLoadingFiles = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scanOutputDirectory();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _scanOutputDirectory() async {
    setState(() => _isLoadingFiles = true);
    final files = await ConversionService.getRecentConvertedFiles();
    if (mounted) {
      setState(() {
        _scannedFiles = files;
        _isLoadingFiles = false;
      });
    }
  }

  Future<void> _openFile(String filePath, String fileName) async {
    final file = File(filePath);
    if (!await file.exists()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Couldn't open the PDF: File does not exist at $filePath"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    try {
      final res = await OpenFilex.open(filePath);
      if (res.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Couldn't open the PDF: ${res.message}"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Couldn't open the PDF: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _shareFile(String filePath, String fileName) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final originRect = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

    final file = File(filePath);
    if (!await file.exists()) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text("Couldn't share the PDF: File does not exist at $filePath"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          text: 'Sharing converted file: $fileName',
          sharePositionOrigin: originRect,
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
  }

  Future<void> _confirmDeleteFile(String filePath, String fileName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete File'),
        content: Text('Are you sure you want to permanently delete "$fileName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ConversionService.deleteConvertedFile(filePath);
      await _scanOutputDirectory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted "$fileName"')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);
    final historyProvider = context.watch<HistoryProvider>();

    final filteredFiles = _scannedFiles.where((f) {
      if (_searchQuery.isEmpty) return true;
      final name = p.basename(f.path).toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    final filteredRecords = historyProvider.records.where((rec) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      return rec.sourceFileName.toLowerCase().contains(query) ||
          rec.outputFormat.toLowerCase().contains(query) ||
          rec.toolId.toLowerCase().contains(query);
    }).toList();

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
              child: const Icon(Icons.folder_open_rounded, color: Color(0xFF0072FF), size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Recent Converted Files',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFF0072FF),
          labelColor: const Color(0xFF0072FF),
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          tabs: [
            Tab(
              icon: const Icon(Icons.save_as_rounded, size: 18),
              text: 'Saved Files (${_scannedFiles.length})',
            ),
            Tab(
              icon: const Icon(Icons.history_rounded, size: 18),
              text: 'Activity Log (${historyProvider.records.length})',
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_special_rounded),
            tooltip: 'Storage Folder Location',
            onPressed: () async {
              await StorageLocationSheet.show(context);
              _scanOutputDirectory();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Rescan Storage',
            onPressed: _scanOutputDirectory,
          ),
          if (_tabController.index == 1 && historyProvider.records.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: loc.translate('clear_history'),
              onPressed: () => _confirmClearHistory(context, loc),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search / Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search converted files...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
                filled: true,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val);
              },
            ),
          ),

          // Tab Bar Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // ── Tab 1: Recent Files scanned directly from output directory ──
                _buildScannedFilesTab(filteredFiles, isDark),

                // ── Tab 2: Activity Log records from SharedPreferences ──
                _buildActivityLogTab(filteredRecords, isDark, loc),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannedFilesTab(List<File> files, bool isDark) {
    if (_isLoadingFiles) {
      return const Center(child: CircularProgressIndicator());
    }

    final locationBanner = Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: FutureBuilder<String>(
        future: ConversionService.getStorageLocationPath(),
        builder: (context, snapshot) {
          final path = snapshot.data ?? 'Resolving location...';
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.folder_open_rounded, size: 16, color: Color(0xFF0072FF)),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => StorageLocationSheet.openFolder(context, path),
                    child: Text(
                      path,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                        decoration: TextDecoration.underline,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () async {
                    await StorageLocationSheet.show(context);
                    _scanOutputDirectory();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0072FF).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Change',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF0072FF)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (files.isEmpty) {
      return Column(
        children: [
          locationBanner,
          Expanded(
            child: RefreshIndicator(
              onRefresh: _scanOutputDirectory,
              child: ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.folder_off_rounded,
                          size: 64,
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No converted files found on device',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Pull down to refresh or convert a file to save it here.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white38 : Colors.black38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        locationBanner,
        Expanded(
          child: RefreshIndicator(
            onRefresh: _scanOutputDirectory,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: files.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
          final file = files[index];
          final fileName = p.basename(file.path);
          final extension = p.extension(file.path).replaceAll('.', '').toUpperCase();
          int fileSize = 0;
          DateTime lastModified = DateTime.now();
          try {
            fileSize = file.lengthSync();
            lastModified = file.lastModifiedSync();
          } catch (_) {}

          final formattedDate =
              '${lastModified.year}-${lastModified.month.toString().padLeft(2, '0')}-${lastModified.day.toString().padLeft(2, '0')} ${lastModified.hour.toString().padLeft(2, '0')}:${lastModified.minute.toString().padLeft(2, '0')}';

          return Dismissible(
            key: ValueKey(file.path),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) async {
              await _confirmDeleteFile(file.path, fileName);
              return false;
            },
            background: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 26),
            ),
            child: GlassCard(
              padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          extension.isNotEmpty ? extension : 'PDF',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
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
                            fileName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                _conversionService.formatFileSize(fileSize),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '•  $formattedDate',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? Colors.white38 : Colors.black38,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                      tooltip: 'Delete File',
                      onPressed: () => _confirmDeleteFile(file.path, fileName),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.launch_rounded, size: 16),
                        label: const Text('Open'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0072FF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () => _openFile(file.path, fileName),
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () => _shareFile(file.path, fileName),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ),
          );
        },
      ),
    ),
  ),
],
);
}

  Widget _buildActivityLogTab(List<ConversionRecord> records, bool isDark, AppLocalizations loc) {
    if (records.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_toggle_off_rounded,
              size: 64,
              color: isDark ? Colors.white24 : Colors.black26,
            ),
            const SizedBox(height: 16),
            Text(
              loc.translate('no_history_yet'),
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: records.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final record = records[index];
        final isSuccess = record.status == ConversionStatus.completed;

        return GlassCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSuccess
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isSuccess ? Icons.check_circle_outline : Icons.error_outline,
                  color: isSuccess ? Colors.green : Colors.redAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.sourceFileName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0072FF).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${record.sourceFormat.toUpperCase()} → ${record.outputFormat.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0072FF),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _conversionService.formatFileSize(record.outputSizeBytes ?? 0),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      record.formattedDate,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.replay_rounded, size: 20),
                    tooltip: loc.translate('repeat_conversion'),
                    onPressed: () {
                      if (widget.onRepeatConversion != null) {
                        widget.onRepeatConversion!(record.toolId);
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Switched to ${record.toolId.toUpperCase()} tool'),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    tooltip: loc.translate('delete_record'),
                    onPressed: () {
                      context.read<HistoryProvider>().deleteRecord(record.id);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmClearHistory(BuildContext context, AppLocalizations loc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.translate('clear_history')),
        content: const Text('Are you sure you want to delete all conversion history records from this device?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.translate('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<HistoryProvider>().clearHistory();
    }
  }
}
