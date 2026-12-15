import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';

class FirstRunOnboarding extends StatefulWidget {
  const FirstRunOnboarding({super.key});

  static Future<void> showIfNeeded(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    await settings.ensureInitialized();
    if (settings.hasSeenOnboarding || !context.mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FirstRunOnboarding(),
    );
  }

  @override
  State<FirstRunOnboarding> createState() => _FirstRunOnboardingState();
}

class _FirstRunOnboardingState extends State<FirstRunOnboarding> {
  int _index = 0;

  static const _pages = [
    (
      icon: Icons.grid_view_rounded,
      color: Color(0xFF7C3AED),
      title: 'Choose a converter',
      text:
          'Start with a conversion tool, then add one or more files from storage or the camera.',
    ),
    (
      icon: Icons.picture_as_pdf_rounded,
      color: Color(0xFF2563EB),
      title: 'Work with PDFs',
      text:
          'Merge, split, rotate, reorder, protect, watermark, and annotate PDFs in one place.',
    ),
    (
      icon: Icons.document_scanner_rounded,
      color: Color(0xFF14B8A6),
      title: 'Scan and extract text',
      text:
          'Capture documents or images, review the extracted text, and export it in useful formats.',
    ),
  ];

  Future<void> _finish() async {
    await context.read<SettingsProvider>().setOnboardingSeen(true);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final page = _pages[_index];
    final isLast = _index == _pages.length - 1;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0B0B0F) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: Column(
                key: ValueKey(_index),
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: page.color.withValues(alpha: isDark ? 0.18 : 0.12),
                      border: Border.all(
                        color: page.color.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Icon(page.icon, color: page.color, size: 38),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    page.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    page.text,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.55,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: active ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: active
                        ? page.color
                        : (isDark ? Colors.white24 : Colors.black12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                TextButton(
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: isLast
                      ? _finish
                      : () => setState(() => _index++),
                  style: FilledButton.styleFrom(
                    backgroundColor: page.color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  child: Text(isLast ? 'Start converting' : 'Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
