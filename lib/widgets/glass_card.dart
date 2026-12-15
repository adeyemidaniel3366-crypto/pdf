import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable frosted-glass container with a responsive, high-contrast edge.
///
/// The light theme uses two separate strokes: a cool shadow edge for
/// separation from white surfaces and a white specular edge that catches the
/// light. The effect is intentionally kept in this shared widget so cards,
/// panels, and result states stay visually consistent.
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? glowColor;
  final bool selected;
  final bool interactive;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.glowColor,
    this.selected = false,
    this.interactive = false,
    this.width,
    this.height,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false;
  bool _pressed = false;

  void _setHovered(bool value) {
    if (widget.interactive && mounted) {
      setState(() => _hovered = value);
    }
  }

  void _setPressed(bool value) {
    if (widget.interactive && mounted) {
      if (value) HapticFeedback.selectionClick();
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final glow = widget.glowColor ?? const Color(0xFF7C3AED);
    final radius = widget.borderRadius ?? BorderRadius.circular(24);
    final engaged = widget.selected || _hovered || _pressed;

    final baseFill = isDark
        ? (widget.selected ? glow.withAlpha(42) : const Color(0xFF000000))
        : (widget.selected
            ? glow.withAlpha(30)
            : Colors.white.withAlpha(_hovered ? 188 : 164));

    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      cursor: widget.interactive
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: Listener(
        onPointerDown: widget.interactive ? (_) => _setPressed(true) : null,
        onPointerUp: widget.interactive ? (_) => _setPressed(false) : null,
        onPointerCancel: widget.interactive ? (_) => _setPressed(false) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: widget.width,
          height: widget.height,
          transform: Matrix4.translationValues(
            0,
            _pressed ? 1.5 : (_hovered && widget.interactive ? -1 : 0),
            0,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(190),
                      blurRadius: 36,
                      offset: const Offset(0, 12),
                      spreadRadius: -2,
                    ),
                    if (engaged)
                      BoxShadow(
                        color: glow.withAlpha(widget.selected ? 115 : 65),
                        blurRadius: 34,
                        spreadRadius: widget.selected ? 3 : 1,
                        offset: const Offset(0, 4),
                      ),
                  ]
                : [
                    // A darker lower edge prevents the card disappearing on
                    // white backgrounds while keeping the shadow soft.
                    BoxShadow(
                      color: const Color(0xFF64748B)
                          .withAlpha(widget.selected ? 38 : 28),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                      spreadRadius: -5,
                    ),
                    BoxShadow(
                      color: Colors.white.withAlpha(170),
                      blurRadius: 14,
                      offset: const Offset(0, -2),
                      spreadRadius: -7,
                    ),
                    if (engaged)
                      BoxShadow(
                        color: glow.withAlpha(widget.selected ? 72 : 42),
                        blurRadius: 28,
                        spreadRadius: widget.selected ? 2 : 0,
                        offset: const Offset(0, 4),
                      ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: CustomPaint(
                foregroundPainter: _GlassEdgePainter(
                  borderRadius: radius,
                  isDark: isDark,
                  active: widget.selected,
                  engaged: engaged,
                  glow: glow,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    color: baseFill,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              (widget.selected ? glow : Colors.black)
                                  .withAlpha(widget.selected ? 52 : 255),
                              (widget.selected ? glow : Colors.black)
                                  .withAlpha(widget.selected ? 20 : 255),
                            ]
                          : [
                              Colors.white.withAlpha(engaged ? 116 : 92),
                              (widget.selected ? glow : const Color(0xFFE2E8F0))
                                  .withAlpha(widget.selected ? 28 : 64),
                            ],
                    ),
                  ),
                  padding: widget.padding ?? const EdgeInsets.all(24),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassEdgePainter extends CustomPainter {
  final BorderRadius borderRadius;
  final bool isDark;
  final bool active;
  final bool engaged;
  final Color glow;

  const _GlassEdgePainter({
    required this.borderRadius,
    required this.isDark,
    required this.active,
    required this.engaged,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outer = borderRadius.toRRect(Offset.zero & size).deflate(0.7);
    final inner = outer.deflate(active ? 1.2 : 1.0);

    if (isDark) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.0 : 1.35
        ..color = active ? glow.withAlpha(230) : Colors.white.withAlpha(62);
      canvas.drawRRect(outer, paint);
      if (engaged) {
        final highlight = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = Colors.white.withAlpha(54);
        canvas.drawRRect(inner, highlight);
      }
      return;
    }

    // The light-mode edge is directional: bright on the upper/left rim and
    // cool/darker on the lower/right rim. This gives the translucent surface
    // a readable boundary without turning it into a flat outlined card.
    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active
          ? 1.9
          : engaged
              ? 1.7
              : 1.45
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withAlpha(245),
          Colors.white.withAlpha(190),
          active ? glow.withAlpha(205) : const Color(0xFFCBD5E1).withAlpha(220),
          const Color(0xFF94A3B8).withAlpha(165),
          Colors.white.withAlpha(220),
        ],
        stops: const [0.0, 0.22, 0.48, 0.78, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(outer, edgePaint);

    final innerHighlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withAlpha(active ? 245 : 220),
          Colors.white.withAlpha(95),
          Colors.transparent,
        ],
        stops: const [0.0, 0.16, 0.62],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(inner, innerHighlight);

    if (engaged) {
      final accent = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 0.9 : 0.65
        ..color = glow.withAlpha(active ? 135 : 78);
      canvas.drawRRect(outer.deflate(2.0), accent);
    }
  }

  @override
  bool shouldRepaint(_GlassEdgePainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.active != active ||
        oldDelegate.engaged != engaged ||
        oldDelegate.glow != glow;
  }
}
