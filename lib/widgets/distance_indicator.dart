import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class DistanceIndicator extends StatelessWidget {
  final double? distance;
  final int? angle;

  const DistanceIndicator({super.key, this.distance, this.angle});

  Color get _distanceColor {
    if (distance == null) return AppTheme.textSecondary;
    if (distance! < 10) return AppTheme.danger;
    if (distance! < 30) return AppTheme.warning;
    return AppTheme.success;
  }

  String get _distanceText {
    if (distance == null) return '---';
    return distance!.toStringAsFixed(1);
  }

  String get _statusLabel {
    if (distance == null) return 'SIN SEÑAL';
    if (distance! < 10) return '⚠ PELIGRO';
    if (distance! < 30) return 'CERCA';
    return 'LIBRE';
  }

  @override
  Widget build(BuildContext context) {
    final color = _distanceColor;

    return Container(
      decoration: AppTheme.panelDecoration(
        borderColor: color.withAlpha(100),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Distance number
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'DISTANCIA',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: GoogleFonts.orbitron(
                        color: color,
                        fontSize: 38,
                        fontWeight: FontWeight.w700,
                        shadows: distance != null && distance! < 10
                            ? [
                                Shadow(
                                  color: color.withAlpha(180),
                                  blurRadius: 12,
                                )
                              ]
                            : null,
                      ),
                      child: Text(_distanceText),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 4),
                      child: Text(
                        'cm',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: color.withAlpha(30),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: color.withAlpha(80), width: 1),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Angle display
          if (angle != null) ...[
            const SizedBox(width: 16),
            Container(
              width: 1,
              height: 60,
              color: AppTheme.border,
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ÁNGULO',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 10,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$angle',
                        style: GoogleFonts.orbitron(
                          color: AppTheme.primary,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4, left: 2),
                        child: Text(
                          '°',
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  _AngleBar(angle: angle!),
                ],
              ),
            ),
          ],
          // Signal icon
          const SizedBox(width: 12),
          Icon(
            distance == null
                ? Icons.sensors_off
                : distance! < 10
                    ? Icons.warning_amber_rounded
                    : Icons.sensors,
            color: color,
            size: 32,
          ),
        ],
      ),
    );
  }
}

class _AngleBar extends StatelessWidget {
  final int angle;
  const _AngleBar({required this.angle});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: angle / 180,
        backgroundColor: AppTheme.border,
        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primary),
        minHeight: 4,
      ),
    );
  }
}
