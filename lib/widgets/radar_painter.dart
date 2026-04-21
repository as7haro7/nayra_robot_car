import 'dart:math';
import 'package:flutter/material.dart';
import '../models/radar_point.dart';
import '../theme/app_theme.dart';

class RadarPainter extends CustomPainter {
  final RadarPoint? currentPoint;
  final List<RadarPoint> history;
  final double sweepAngle; // 0-180 degrees

  RadarPainter({
    this.currentPoint,
    required this.history,
    required this.sweepAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final maxRadius = min(size.width / 2, size.height);
    const maxDistance = 100.0; // cm

    _drawGrid(canvas, center, maxRadius, maxDistance);
    _drawHistoryPoints(canvas, center, maxRadius, maxDistance);
    _drawSweepLine(canvas, center, maxRadius);
    _drawCurrentPoint(canvas, center, maxRadius, maxDistance);
    _drawLabels(canvas, center, maxRadius, maxDistance, size);
  }

  void _drawGrid(Canvas canvas, Offset center, double maxRadius, double maxDistance) {
    final gridPaint = Paint()
      ..color = AppTheme.border
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    final dimPaint = Paint()
      ..color = AppTheme.border.withAlpha(80)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    // Arcs at 25%, 50%, 75%, 100%
    for (int i = 1; i <= 4; i++) {
      final r = maxRadius * i / 4;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        pi,
        pi,
        false,
        i == 4 ? gridPaint : dimPaint,
      );
    }

    // Radial lines every 30 degrees
    for (int deg = 0; deg <= 180; deg += 30) {
      final rad = (deg * pi / 180) + pi;
      final end = Offset(
        center.dx + maxRadius * cos(rad),
        center.dy + maxRadius * sin(rad),
      );
      canvas.drawLine(center, end, deg % 90 == 0 ? gridPaint : dimPaint);
    }
  }

  void _drawHistoryPoints(
      Canvas canvas, Offset center, double maxRadius, double maxDistance) {
    for (int i = 0; i < history.length; i++) {
      final point = history[i];
      final age = history.length - i;
      final alpha = (1.0 - age / history.length).clamp(0.05, 0.6);

      final color = point.isClose
          ? AppTheme.danger.withAlpha((alpha * 200).toInt())
          : point.isNear
              ? AppTheme.warning.withAlpha((alpha * 160).toInt())
              : AppTheme.success.withAlpha((alpha * 160).toInt());

      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final pos = _polarToOffset(
          center, maxRadius, point.angle.toDouble(), point.distance, maxDistance);
      canvas.drawCircle(pos, 3.5, dotPaint);
    }
  }

  void _drawSweepLine(Canvas canvas, Offset center, double maxRadius) {
    final sweepRad = ((180 - sweepAngle) * pi / 180) + pi;

    // Fading sweep gradient
    final sweepPaint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..color = AppTheme.primary.withAlpha(150);

    final end = Offset(
      center.dx + maxRadius * cos(sweepRad),
      center.dy + maxRadius * sin(sweepRad),
    );
    canvas.drawLine(center, end, sweepPaint);

    // Glow dot at tip
    final glowPaint = Paint()
      ..color = AppTheme.primary.withAlpha(80)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(end, 5, glowPaint);
    canvas.drawCircle(end, 3, Paint()..color = AppTheme.primary);
  }

  void _drawCurrentPoint(
      Canvas canvas, Offset center, double maxRadius, double maxDistance) {
    if (currentPoint == null) return;

    final color =
        currentPoint!.isClose ? AppTheme.danger : AppTheme.primary;

    final pos = _polarToOffset(center, maxRadius, currentPoint!.angle.toDouble(),
        currentPoint!.distance, maxDistance);

    // Outer glow
    canvas.drawCircle(
      pos,
      10,
      Paint()
        ..color = color.withAlpha(60)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Mid ring
    canvas.drawCircle(
        pos, 6, Paint()..color = color.withAlpha(120)..style = PaintingStyle.stroke..strokeWidth = 1.5);
    // Core dot
    canvas.drawCircle(pos, 4, Paint()..color = color);
  }

  void _drawLabels(Canvas canvas, Offset center, double maxRadius,
      double maxDistance, Size size) {
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final style = TextStyle(
      color: AppTheme.textSecondary,
      fontSize: 9,
      fontFamily: 'Rajdhani',
    );

    // Distance labels
    final distances = [25, 50, 75, 100];
    for (final d in distances) {
      final r = maxRadius * d / maxDistance;
      textPainter.text = TextSpan(text: '${d}cm', style: style);
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(center.dx + r - textPainter.width - 4, center.dy - 14),
      );
    }

    // Angle labels
    final angles = [0, 45, 90, 135, 180];
    for (final a in angles) {
      final rad = ((180 - a) * pi / 180) + pi;
      final labelR = maxRadius + 14;
      final lx = center.dx + labelR * cos(rad);
      final ly = center.dy + labelR * sin(rad);
      textPainter.text = TextSpan(text: '$a°', style: style);
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(lx - textPainter.width / 2, ly - textPainter.height / 2),
      );
    }
  }

  Offset _polarToOffset(Offset center, double maxRadius, double angle,
      double distance, double maxDistance) {
    final clampedDist = distance.clamp(0, maxDistance).toDouble();
    final r = maxRadius * clampedDist / maxDistance;
    final rad = ((180 - angle) * pi / 180) + pi;
    return Offset(center.dx + r * cos(rad), center.dy + r * sin(rad));
  }

  @override
  bool shouldRepaint(RadarPainter oldDelegate) =>
      oldDelegate.currentPoint != currentPoint ||
      oldDelegate.sweepAngle != sweepAngle ||
      oldDelegate.history.length != history.length;
}

// ─────────────────────────────────────────────────────────────────────────────
// Radar Widget
// ─────────────────────────────────────────────────────────────────────────────
class RadarWidget extends StatefulWidget {
  final RadarPoint? currentPoint;
  final List<RadarPoint> history;

  const RadarWidget({
    super.key,
    this.currentPoint,
    required this.history,
  });

  @override
  State<RadarWidget> createState() => _RadarWidgetState();
}

class _RadarWidgetState extends State<RadarWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDangerous = widget.currentPoint?.isClose ?? false;

    return Container(
      decoration: AppTheme.panelDecoration(
        borderColor: isDangerous
            ? AppTheme.danger.withAlpha(180)
            : AppTheme.primary.withAlpha(60),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SONAR',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                  fontFamily: 'Orbitron',
                ),
              ),
              if (isDangerous)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withAlpha(40),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppTheme.danger, width: 1),
                  ),
                  child: Text(
                    '⚠ PELIGRO',
                    style: TextStyle(
                      color: AppTheme.danger,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: _controller,
            builder: (ctx, _) {
              final sweepAngle = widget.currentPoint?.angle.toDouble() ??
                  (_controller.value * 180);
              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  color: const Color(0xFF0F172A),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: CustomPaint(
                      painter: RadarPainter(
                        currentPoint: widget.currentPoint,
                        history: widget.history,
                        sweepAngle: sweepAngle,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
