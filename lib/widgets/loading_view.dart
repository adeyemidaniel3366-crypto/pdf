import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/conversion_service.dart';
import 'glass_card.dart';

class LoadingView extends StatefulWidget {
  final String toolTitle;
  final String format;
  final ConversionProgress? progress;
  final VoidCallback? onCancel;

  const LoadingView({
    super.key,
    required this.toolTitle,
    required this.format,
    this.progress,
    this.onCancel,
  });

  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  int _msgIndex = 0;
  final _messages = [
    'Initialising engine…',
    'Parsing document…',
    'Processing pages…',
    'Optimising output…',
    'Finalising…',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    // Cycle status messages
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) {
        setState(() => _msgIndex = (_msgIndex + 1) % _messages.length);
      }
      return mounted;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progressPercent = widget.progress?.percentage ?? 0.0;
    final progressMessage = widget.progress?.message ?? _messages[_msgIndex];
    
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: GlassCard(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Spinning Ring
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _ctrl,
                      builder: (_, __) =>
                          CustomPaint(painter: _RingPainter(_ctrl.value)),
                    ),
                    // Feature 26: Show percentage
                    if (widget.progress != null)
                      Text(
                        '${(progressPercent * 100).toInt()}%',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFA78BFA),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  progressMessage,
                  key: ValueKey(progressMessage),
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.toolTitle}  →  ${widget.format}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: isDark ? Colors.white54 : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 24),
              // Feature 21: Progressive loading bar
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 4,
                  child: widget.progress != null
                      ? _ProgressBar(progress: progressPercent)
                      : const _ShimmerBar(),
                ),
              ),
              if (widget.onCancel != null) ...[
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: widget.onCancel,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: Text(
                    'Cancel',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: isDark ? Colors.white70 : const Color(0xFF475569),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double t;
  const _RingPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFA78BFA).withAlpha(38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Gradient arc
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: const [Color(0xFF7C3AED), Color(0xFFF9A8D4), Color(0xFF7C3AED)],
        startAngle: 0,
        endAngle: 2 * 3.14159,
        transform: GradientRotation(t * 2 * 3.14159),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      t * 2 * 3.14159,
      3.14159 * 1.3,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t;
}

class _ShimmerBar extends StatefulWidget {
  const _ShimmerBar();

  @override
  State<_ShimmerBar> createState() => _ShimmerBarState();
}

class _ShimmerBarState extends State<_ShimmerBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _width;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
    _width = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        return Stack(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white.withAlpha(18),
            ),
            AnimatedBuilder(
              animation: _width,
              builder: (_, __) => Container(
                width: constraints.maxWidth * _width.value,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF7C3AED),
                      Color(0xFFDB2777),
                      Color(0xFFA78BFA),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// Feature 21: Actual progress bar
class _ProgressBar extends StatelessWidget {
  final double progress;
  const _ProgressBar({required this.progress});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        return Stack(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white.withAlpha(18),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: constraints.maxWidth * progress,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF7C3AED),
                    Color(0xFFDB2777),
                    Color(0xFFA78BFA),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
