import 'dart:ui';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/convert_tool.dart';
import '../providers/share_intent_provider.dart';
import '../providers/settings_provider.dart';
import '../services/share_intake_service.dart';
import '../widgets/consent_dialog.dart';
import '../widgets/first_run_onboarding.dart';
import 'home_screen.dart';
import 'pdf_tools_screen.dart';
import 'ocr_screen.dart';
import 'favorites_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  int _fromIndex = 0;
  int _toIndex = 0;
  late AnimationController _liquidAnimController;
  bool _isShowingShareOptions = false;

  @override
  void initState() {
    super.initState();
    _liquidAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..value = 1.0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeShareIntake();
    });
  }

  Future<void> _initializeShareIntake() async {
    await _runFirstLaunchPrompts();
    if (!mounted) return;
    ShareIntakeService.setOnFilesReceived(
      _handleShareIntake,
      onError: _showShareError,
    );
    try {
      final intake = await ShareIntakeService.takePendingShare();
      if (intake != null) await _handleShareIntake(intake);
    } catch (error) {
      if (mounted) _showShareError(error);
    }
  }

  Future<void> _runFirstLaunchPrompts() async {
    final settings = context.read<SettingsProvider>();
    await ConsentDialog.showIfNeeded(context);
    if (!mounted) return;
    await FirstRunOnboarding.showIfNeeded(context);
    if (!mounted) return;
    try {
      await settings.requestInitialSafAccess();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open folder access: $error')),
      );
    }
  }

  Future<void> _handleShareIntake(ShareIntake intake) async {
    ConvertTool? selectedTool;
    for (final tool in ConvertTool.all) {
      if (tool.id == intake.toolId) {
        selectedTool = tool;
        break;
      }
    }

    if (selectedTool != null) {
      if (!_supportsFiles(selectedTool, intake.files)) {
        _showShareError(
            'The selected conversion does not support these files.');
        return;
      }
      context.read<ShareIntentProvider>().selectConversion(
            files: intake.files,
            tool: selectedTool,
          );
      _navigateToTab(0);
      return;
    }
    await _showShareOptions(intake.files);
  }

  bool _supportsFiles(ConvertTool tool, List<PlatformFile> files) {
    if (files.isEmpty || (files.length > 1 && !tool.multi)) return false;
    if (tool.id == 'merge-pdf' && files.length < 2) return false;
    final accepted = tool.accept
        .split(',')
        .map((extension) => extension.trim().toLowerCase())
        .toSet();
    return files.every((file) {
      var extension = (file.extension ?? '').toLowerCase();
      if (extension.isEmpty && file.name.contains('.')) {
        extension = file.name.split('.').last.toLowerCase();
      }
      return extension.isNotEmpty && accepted.contains(extension);
    });
  }

  Future<void> _showShareOptions(List<PlatformFile> files) async {
    if (!mounted || files.isEmpty || _isShowingShareOptions) return;
    _isShowingShareOptions = true;
    try {
      final tools = ConvertTool.all.where((tool) {
        return tool.isAvailable && _supportsFiles(tool, files);
      }).toList();

      if (tools.isEmpty) {
        _showShareError(
          'No available conversion method supports '
          '${files.map((file) => file.name).join(', ')}.',
        );
        return;
      }

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final selection =
          await showModalBottomSheet<({ConvertTool tool, String? format})>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.82,
          ),
          decoration: BoxDecoration(
            color: isDark ? Colors.black : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFFA78BFA),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Convert Shared ${files.length == 1 ? 'File' : '${files.length} Files'}',
                              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Choose a conversion option below',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white54 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: files.take(5).map((file) {
                      final ext = (file.extension ??
                              (file.name.contains('.')
                                  ? file.name.split('.').last
                                  : 'FILE'))
                          .toUpperCase();
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark ? Colors.white12 : Colors.black12,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ext,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFA78BFA),
                              ),
                            ),
                            const SizedBox(width: 6),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  if (files.length > 5) ...[
                    const SizedBox(height: 6),
                    Text(
                      '+ ${files.length - 5} more file(s)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ...tools.map((tool) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.black.withValues(alpha: 0.03),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: tool.accentColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(ctx, (tool: tool, format: null));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: tool.accentColor
                                          .withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(tool.icon,
                                        color: tool.accentColor, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tool.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          tool.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isDark
                                                ? Colors.white60
                                                : Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14,
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.black38,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: tool.formats.map((fmt) {
                                  return ActionChip(
                                    label: Text('To $fmt'),
                                    labelStyle: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white
                                          : tool.accentColor,
                                    ),
                                    backgroundColor: tool.accentColor
                                        .withValues(alpha: 0.14),
                                    side: BorderSide(
                                      color: tool.accentColor
                                          .withValues(alpha: 0.4),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.pop(
                                          ctx, (tool: tool, format: fmt));
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      );

      if (selection != null && mounted) {
        context.read<ShareIntentProvider>().selectConversion(
              files: files,
              tool: selection.tool,
              preferredFormat: selection.format,
            );
        _navigateToTab(0);
      }
    } finally {
      _isShowingShareOptions = false;
    }
  }

  void _showShareError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open shared files: $error')),
    );
  }

  @override
  void dispose() {
    _liquidAnimController.dispose();
    super.dispose();
  }

  void _navigateToTab(int index) {
    if (index == _currentIndex || index < 0 || index > 3) return;
    HapticFeedback.selectionClick();
    setState(() {
      _fromIndex = _currentIndex;
      _toIndex = index;
      _currentIndex = index;
    });
    _liquidAnimController.forward(from: 0.0);
  }

  void _handleToolSelected(String toolId) {
    if (toolId == 'ocr_scan') {
      _navigateToTab(2); // OCR tab
    } else if (toolId.startsWith('merge_') ||
        toolId.startsWith('split_') ||
        toolId.contains('pdf')) {
      _navigateToTab(1); // PDF Tools tab
    } else {
      _navigateToTab(0); // Home tab
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final loc = AppLocalizations.of(context);
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 840;

    final pages = [
      const HomeScreen(),
      const PdfToolsScreen(),
      const OcrScreen(),
      FavoritesScreen(onSelectTool: _handleToolSelected),
    ];

    final navItems = [
      _NavItemData(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: loc.translate('nav_home'),
      ),
      _NavItemData(
        icon: Icons.picture_as_pdf_outlined,
        activeIcon: Icons.picture_as_pdf_rounded,
        label: loc.translate('nav_pdf_tools'),
      ),
      _NavItemData(
        icon: Icons.document_scanner_outlined,
        activeIcon: Icons.document_scanner_rounded,
        label: loc.translate('nav_ocr_scan'),
      ),
      _NavItemData(
        icon: Icons.star_outline_rounded,
        activeIcon: Icons.star_rounded,
        label: loc.translate('nav_favorites'),
      ),
    ];

    if (isWide) {
      // Desktop / Web Side Navigation Rail
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: isDark ? Colors.black : Colors.white,
              selectedIndex: _currentIndex,
              onDestinationSelected: _navigateToTab,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFFD4AF37).withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/icons/app_icon.png',
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: navItems.map((item) {
                return NavigationRailDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.activeIcon),
                  label: Text(item.label, style: const TextStyle(fontSize: 11)),
                );
              }).toList(),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: pages,
              ),
            ),
          ],
        ),
      );
    }

    // Mobile / Tablet Liquid Glass Bottom Navigation Bar with Stretching Animation
    return Scaffold(
      extendBody: true,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity < -350 && _currentIndex < pages.length - 1) {
            _navigateToTab(_currentIndex + 1);
          } else if (velocity > 350 && _currentIndex > 0) {
            _navigateToTab(_currentIndex - 1);
          }
        },
        child: AnimatedBuilder(
          animation: _liquidAnimController,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_liquidAnimController.value);
            return Opacity(
              opacity: 0.85 + 0.15 * t,
              child: Transform.scale(
                scale: 0.992 + 0.008 * t,
                child: child,
              ),
            );
          },
          child: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                height: 68,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.75),
                    width: 1.0,
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            Colors.white.withValues(alpha: 0.12),
                            const Color(0xFF7C3AED).withValues(alpha: 0.08),
                            Colors.black.withValues(alpha: 0.15),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.38),
                            const Color(0xFFB9A7FF).withValues(alpha: 0.10),
                            const Color(0xFFCBD5E1).withValues(alpha: 0.14),
                          ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.55)
                          : const Color(0xFF475569).withValues(alpha: 0.16),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.05 : 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                      spreadRadius: -6,
                    ),
                  ],
                ),
                child: AnimatedBuilder(
                  animation: _liquidAnimController,
                  builder: (context, child) {
                    return _LiquidGlassBarContent(
                      currentIndex: _currentIndex,
                      fromIndex: _fromIndex,
                      toIndex: _toIndex,
                      animationValue: _liquidAnimController.value,
                      navItems: navItems,
                      onTap: _navigateToTab,
                      isDark: isDark,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassBarContent extends StatelessWidget {
  final int currentIndex;
  final int fromIndex;
  final int toIndex;
  final double animationValue;
  final List<_NavItemData> navItems;
  final ValueChanged<int> onTap;
  final bool isDark;

  const _LiquidGlassBarContent({
    required this.currentIndex,
    required this.fromIndex,
    required this.toIndex,
    required this.animationValue,
    required this.navItems,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final itemCount = navItems.length;
        final slotWidth = totalWidth / itemCount;
        const pillMargin = 5.0;
        final basePillWidth = slotWidth - (pillMargin * 2);
        const barHeight = 68.0;

        double getLeft(int idx) => idx * slotWidth + pillMargin;
        double getRight(int idx) => (idx + 1) * slotWidth - pillMargin;

        final t = animationValue;
        double currentLeft;
        double currentRight;

        if (fromIndex == toIndex) {
          currentLeft = getLeft(toIndex);
          currentRight = getRight(toIndex);
        } else if (toIndex > fromIndex) {
          // Moving RIGHT: leading edge is Right, trailing edge is Left
          final tLead = const Interval(0.0, 0.65, curve: Curves.easeOutCubic)
              .transform(t);
          final tTrail = const Interval(0.20, 1.0, curve: Curves.easeInOutCubic)
              .transform(t);
          currentRight =
              lerpDouble(getRight(fromIndex), getRight(toIndex), tLead)!;
          currentLeft =
              lerpDouble(getLeft(fromIndex), getLeft(toIndex), tTrail)!;
        } else {
          // Moving LEFT: leading edge is Left, trailing edge is Right
          final tLead = const Interval(0.0, 0.65, curve: Curves.easeOutCubic)
              .transform(t);
          final tTrail = const Interval(0.20, 1.0, curve: Curves.easeInOutCubic)
              .transform(t);
          currentLeft =
              lerpDouble(getLeft(fromIndex), getLeft(toIndex), tLead)!;
          currentRight =
              lerpDouble(getRight(fromIndex), getRight(toIndex), tTrail)!;
        }

        final currentWidth =
            (currentRight - currentLeft).clamp(basePillWidth, totalWidth);
        final spanDistance =
            (toIndex - fromIndex).abs().clamp(1, 3) * slotWidth;
        final stretchProgress =
            ((currentWidth - basePillWidth) / spanDistance).clamp(0.0, 1.0);
        // Liquid volume conservation: as the pill stretches horizontally, slightly contract height
        final dynamicHeight =
            (52.0 - (stretchProgress * 6.0)).clamp(44.0, 52.0);
        final topOffset = (barHeight - dynamicHeight) / 2;

        return Stack(
          children: [
            // ── The Liquid Stretching Glass Pill ──
            Positioned(
              left: currentLeft,
              top: topOffset,
              width: currentWidth,
              height: dynamicHeight,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            const Color(0xFF7C3AED).withValues(alpha: 0.42),
                            const Color(0xFF0072FF).withValues(alpha: 0.38),
                          ]
                        : [
                            const Color(0xFF7C3AED).withValues(alpha: 0.18),
                            const Color(0xFF0072FF).withValues(alpha: 0.20),
                          ],
                  ),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFA78BFA).withValues(alpha: 0.55)
                        : const Color(0xFF0072FF).withValues(alpha: 0.40),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF0072FF))
                          .withValues(alpha: isDark ? 0.32 : 0.18),
                      blurRadius: 14,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                    BoxShadow(
                      color:
                          Colors.white.withValues(alpha: isDark ? 0.12 : 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, -1),
                    ),
                  ],
                ),
              ),
            ),

            // ── Interactive Tab Items ──
            Row(
              children: List.generate(itemCount, (index) {
                final item = navItems[index];
                final isSelected = currentIndex == index;

                return Expanded(
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(20),
                    hoverColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.32),
                    splashColor: const Color(0xFF7C3AED)
                        .withValues(alpha: isDark ? 0.24 : 0.16),
                    highlightColor: const Color(0xFF7C3AED)
                        .withValues(alpha: isDark ? 0.12 : 0.08),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedScale(
                            scale: isSelected ? 1.05 : 0.95,
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutBack,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(scale: anim, child: child),
                                  child: Icon(
                                    isSelected ? item.activeIcon : item.icon,
                                    key: ValueKey('${item.label}_$isSelected'),
                                    size: 22,
                                    color: isSelected
                                        ? (isDark
                                            ? const Color(0xFF67E8F9)
                                            : const Color(0xFF0072FF))
                                        : (isDark
                                            ? Colors.white60
                                            : const Color(0xFF64748B)),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? (isDark
                                            ? Colors.white
                                            : const Color(0xFF0072FF))
                                        : (isDark
                                            ? Colors.white60
                                            : const Color(0xFF64748B)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
