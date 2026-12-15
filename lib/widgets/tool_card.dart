import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/convert_tool.dart';
import 'glass_card.dart';

class ToolCard extends StatefulWidget {
  final ConvertTool tool;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onTap;

  const ToolCard({
    super.key,
    required this.tool,
    required this.isSelected,
    this.isEnabled = true,
    required this.onTap,
  });

  @override
  State<ToolCard> createState() => _ToolCardState();
}

class _ToolCardState extends State<ToolCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _hoverCtrl;
  late Animation<double> _liftAnim;

  @override
  void initState() {
    super.initState();
    _hoverCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _liftAnim = Tween<double>(begin: 0, end: -7).animate(
      CurvedAnimation(parent: _hoverCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _hoverCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.tool.accentColor;
    return MouseRegion(
      onEnter: (_) => _hoverCtrl.forward(),
      onExit: (_) => _hoverCtrl.reverse(),
      cursor: widget.isEnabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      child: AnimatedBuilder(
        animation: _liftAnim,
        builder: (_, child) => Transform.translate(
          offset: Offset(
            0,
            widget.isEnabled ? (widget.isSelected ? -5 : _liftAnim.value) : 0,
          ),
          child: Opacity(
            opacity: widget.isEnabled ? 1 : 0.55,
            child: child,
          ),
        ),
        child: GestureDetector(
          onTap: widget.onTap,
          child: GlassCard(
            selected: widget.isSelected,
            interactive: widget.isEnabled,
            glowColor: color,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row: icon + check badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isDark ? color.withAlpha(50) : color.withAlpha(30),
                        border: Border.all(
                          color: isDark ? color.withAlpha(125) : color.withAlpha(80),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withAlpha(
                              widget.isSelected ? (isDark ? 115 : 60) : (isDark ? 51 : 25),
                            ),
                            blurRadius: widget.isSelected ? 28 : 16,
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.tool.icon,
                        color: isDark ? Color.lerp(color, Colors.white, 0.4) : color,
                        size: 26,
                      ),
                    ),
                    const Spacer(),
                    // Check badge (animated)
                    AnimatedScale(
                      scale: widget.isSelected || !widget.isEnabled ? 1 : 0.5,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.elasticOut,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: widget.isSelected || !widget.isEnabled ? 1 : 0,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: widget.isEnabled
                                  ? [color, const Color(0xFFDB2777)]
                                  : [
                                      isDark ? Colors.white24 : Colors.black26,
                                      isDark ? Colors.white10 : Colors.black12,
                                    ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: widget.isEnabled
                                ? [
                                    BoxShadow(
                                      color: color.withAlpha(153),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            widget.isEnabled ? Icons.check : Icons.lock_outline,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  widget.tool.title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.tool.description,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: isDark
                        ? (widget.isEnabled ? Colors.white70 : Colors.white54)
                        : (widget.isEnabled
                            ? const Color(0xFF475569)
                            : const Color(0xFF94A3B8)),
                    height: 1.55,
                  ),
                ),
                if (!widget.isEnabled &&
                    widget.tool.availabilityNote != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    widget.tool.availabilityNote!,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                // Format chips
                Wrap(
                  spacing: 6,
                  children: widget.tool.formats.map((f) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? color.withAlpha(45) : color.withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark ? color.withAlpha(90) : color.withAlpha(70),
                        ),
                      ),
                      child: Text(
                        f,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Color.lerp(color, Colors.white, 0.5) : color,
                          letterSpacing: 0.3,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
