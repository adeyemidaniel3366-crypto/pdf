import 'dart:ui';

import 'package:flutter/material.dart';

/// Compact ultra-thin glass control for toolbar actions.
class VibrantIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;
  final Color accent;

  const VibrantIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.accent = const Color(0xFF7C3AED),
  });

  @override
  State<VibrantIconButton> createState() => _VibrantIconButtonState();
}

class _VibrantIconButtonState extends State<VibrantIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final engaged = _hovered || _pressed;
    final radius = BorderRadius.circular(14);

    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          cursor: SystemMouseCursors.click,
          child: Listener(
            onPointerDown: (_) => setState(() => _pressed = true),
            onPointerUp: (_) => setState(() => _pressed = false),
            onPointerCancel: (_) => setState(() => _pressed = false),
            child: AnimatedScale(
              scale: _pressed ? 0.94 : engaged ? 1.04 : 1,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: widget.onPressed,
                      borderRadius: radius,
                      splashColor: widget.accent.withValues(
                        alpha: isDark ? 0.24 : 0.16,
                      ),
                      highlightColor: widget.accent.withValues(
                        alpha: isDark ? 0.12 : 0.08,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          color: isDark
                              ? Colors.white.withValues(alpha: engaged ? 0.12 : 0.06)
                              : Colors.white.withValues(alpha: engaged ? 0.28 : 0.12),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: engaged ? 0.28 : 0.16)
                                : Colors.white.withValues(alpha: engaged ? 0.82 : 0.58),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: widget.accent.withValues(
                                alpha: engaged ? (isDark ? 0.30 : 0.20) : 0.06,
                              ),
                              blurRadius: engaged ? 18 : 8,
                              spreadRadius: engaged ? 1 : 0,
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.icon,
                          size: 20,
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.88)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
