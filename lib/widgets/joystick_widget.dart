import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/robot_state.dart';
import '../theme/app_theme.dart';

class JoystickWidget extends StatefulWidget {
  final Function(MovementCommand) onCommand;

  const JoystickWidget({super.key, required this.onCommand});

  @override
  State<JoystickWidget> createState() => _JoystickWidgetState();
}

class _JoystickWidgetState extends State<JoystickWidget> {
  Offset _knobOffset = Offset.zero;
  MovementCommand _lastCmd = MovementCommand.stop;
  static const double _deadZone = 0.20;

  MovementCommand _offsetToCommand(Offset offset, double maxRadius) {
    final distance = offset.distance;
    if (distance < maxRadius * _deadZone) return MovementCommand.stop;

    // 8 zones of 45° each, centered at 0°=right
    final angle = atan2(offset.dy, offset.dx) * 180 / pi;

    if (angle >= -22.5 && angle < 22.5) return MovementCommand.right;
    if (angle >= 22.5 && angle < 67.5) return MovementCommand.curveBackRight;
    if (angle >= 67.5 && angle < 112.5) return MovementCommand.backward;
    if (angle >= 112.5 && angle < 157.5) return MovementCommand.curveBackLeft;
    if (angle >= 157.5 || angle < -157.5) return MovementCommand.left;
    if (angle >= -157.5 && angle < -112.5) return MovementCommand.curveLeft;
    if (angle >= -112.5 && angle < -67.5) return MovementCommand.forward;
    if (angle >= -67.5 && angle < -22.5) return MovementCommand.curveRight;

    return MovementCommand.stop;
  }

  Offset _clampToCircle(Offset offset, double radius) {
    if (offset.distance <= radius) return offset;
    return offset / offset.distance * radius;
  }

  void _handlePanStart(DragStartDetails details, double maxR) {
    final center = Offset(maxR, maxR);
    final newOffset = _clampToCircle(details.localPosition - center, maxR);
    final cmd = _offsetToCommand(newOffset, maxR);
    setState(() => _knobOffset = newOffset);
    if (cmd != _lastCmd) {
      _lastCmd = cmd;
      HapticFeedback.selectionClick();
      widget.onCommand(cmd);
    }
  }

  void _handlePanUpdate(DragUpdateDetails details, double maxR) {
    final center = Offset(maxR, maxR);
    final newOffset = _clampToCircle(details.localPosition - center, maxR);
    final cmd = _offsetToCommand(newOffset, maxR);

    setState(() => _knobOffset = newOffset);

    if (cmd != _lastCmd) {
      _lastCmd = cmd;
      HapticFeedback.selectionClick();
      widget.onCommand(cmd);
    }
  }

  void _handlePanEnd() {
    setState(() => _knobOffset = Offset.zero);
    if (_lastCmd != MovementCommand.stop) {
      _lastCmd = MovementCommand.stop;
      widget.onCommand(MovementCommand.stop);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Use as much space as possible, with padding
        final availableWidth = constraints.maxWidth;
        final joystickSize = (availableWidth - 32).clamp(200.0, 400.0);
        final maxR = joystickSize / 2;
        final cmd = _offsetToCommand(_knobOffset, maxR);

        return Container(
          decoration: AppTheme.panelDecoration(),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            children: [
              // Header row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'CONTROL MANUAL',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 3,
                      fontFamily: 'Orbitron',
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Command badge
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Container(
                      key: ValueKey(cmd),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: cmd == MovementCommand.stop
                            ? AppTheme.surfaceAlt
                            : AppTheme.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: cmd == MovementCommand.stop
                              ? AppTheme.border
                              : AppTheme.primary.withAlpha(80),
                        ),
                      ),
                      child: Text(
                        cmd.label.toUpperCase(),
                        style: TextStyle(
                          color: cmd == MovementCommand.stop
                              ? AppTheme.textSecondary
                              : AppTheme.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Big joystick area with direction labels
              SizedBox(
                width: joystickSize + 48,
                height: joystickSize + 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Direction arrows at 8 positions
                    Positioned(
                      top: 0,
                      child: _DirArrow(
                        icon: Icons.north,
                        active: cmd == MovementCommand.forward,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: _DirArrow(
                        icon: Icons.north_east,
                        active: cmd == MovementCommand.curveRight,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: _DirArrow(
                        icon: Icons.east,
                        active: cmd == MovementCommand.right,
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: _DirArrow(
                        icon: Icons.south_east,
                        active: cmd == MovementCommand.curveBackRight,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      child: _DirArrow(
                        icon: Icons.south,
                        active: cmd == MovementCommand.backward,
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: _DirArrow(
                        icon: Icons.south_west,
                        active: cmd == MovementCommand.curveBackLeft,
                      ),
                    ),
                    Positioned(
                      left: 0,
                      child: _DirArrow(
                        icon: Icons.west,
                        active: cmd == MovementCommand.left,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _DirArrow(
                        icon: Icons.north_west,
                        active: cmd == MovementCommand.curveLeft,
                      ),
                    ),
                    // Main joystick pad — uses eager gesture to beat ScrollView
                    SizedBox(
                      width: joystickSize,
                      height: joystickSize,
                      child: RawGestureDetector(
                        gestures: {
                          _EagerPanGestureRecognizer:
                              GestureRecognizerFactoryWithHandlers<
                                  _EagerPanGestureRecognizer>(
                            () => _EagerPanGestureRecognizer(),
                            (_EagerPanGestureRecognizer instance) {
                              instance.onStart =
                                  (d) => _handlePanStart(d, maxR);
                              instance.onUpdate =
                                  (d) => _handlePanUpdate(d, maxR);
                              instance.onEnd = (_) => _handlePanEnd();
                              instance.onCancel = _handlePanEnd;
                            },
                          ),
                        },
                        child: CustomPaint(
                          painter: _JoystickPainter(_knobOffset, maxR),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DirArrow extends StatelessWidget {
  final IconData icon;
  final bool active;

  const _DirArrow({required this.icon, required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutCubic,
      width: active ? 38 : 32,
      height: active ? 38 : 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppTheme.primary : AppTheme.surface,
        boxShadow: [
          BoxShadow(
            color: active
                ? AppTheme.primary.withAlpha(100)
                : Colors.black.withAlpha(10),
            blurRadius: active ? 12 : 6,
            spreadRadius: active ? 2 : 0,
            offset: Offset(0, active ? 4 : 2),
          ),
        ],
        border: Border.all(
          color: active ? Colors.white.withAlpha(80) : AppTheme.border,
          width: active ? 2.0 : 1.0,
        ),
      ),
      child: Icon(
        icon,
        size: active ? 18 : 14,
        color: active ? Colors.white : AppTheme.textSecondary.withAlpha(150),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  final Offset knobOffset;
  final double maxRadius;

  _JoystickPainter(this.knobOffset, this.maxRadius);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final knobPos = center + knobOffset;
    final outerR = size.width / 2 - 12;

    // --- BASE ---
    // Outer shadow for base
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = Colors.black.withAlpha(10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    );

    // Base fill
    canvas.drawCircle(
      center,
      outerR,
      Paint()..color = AppTheme.surface,
    );

    // Subtle inner gradient simulating concavity
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppTheme.surface,
            AppTheme.border.withAlpha(50),
          ],
          stops: const [0.7, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: outerR)),
    );

    // Outer rim stroke
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = AppTheme.border.withAlpha(80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // --- GRID/GUIDES ---
    // Concentric guide rings
    final guidePaint = Paint()
      ..color = AppTheme.border.withAlpha(60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
      
    canvas.drawCircle(center, outerR * 0.33, guidePaint);
    canvas.drawCircle(center, outerR * 0.66, guidePaint);

    // Diagonal and orthogonal guide lines (faded)
    final linePaint = Paint()
      ..color = AppTheme.border.withAlpha(40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int deg = 0; deg < 360; deg += 45) {
      final rad = deg * pi / 180;
      final start = Offset(
        center.dx + outerR * 0.1 * cos(rad),
        center.dy + outerR * 0.1 * sin(rad),
      );
      final end = Offset(
        center.dx + outerR * 0.95 * cos(rad),
        center.dy + outerR * 0.95 * sin(rad),
      );
      canvas.drawLine(start, end, linePaint);
    }

    // Center anchor dot
    canvas.drawCircle(
      center,
      4,
      Paint()..color = AppTheme.primary.withAlpha(80),
    );

    // --- KNOB CONNECTION TETHER ---
    if (knobOffset != Offset.zero) {
      canvas.drawLine(
        center,
        knobPos,
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppTheme.primary.withAlpha(20),
              AppTheme.primary.withAlpha(120),
            ],
          ).createShader(Rect.fromPoints(center, knobPos))
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    final double knobRadius = 30.0;

    // --- KNOB SHADOWS ---
    final isDragging = knobOffset != Offset.zero;
    
    // Dynamic drop shadow
    canvas.drawCircle(
      knobPos + Offset(0, isDragging ? 12 : 6),
      knobRadius,
      Paint()
        ..color = isDragging 
            ? AppTheme.primary.withAlpha(40)
            : Colors.black.withAlpha(25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, isDragging ? 20 : 10),
    );

    // Primary ambient glow if dragging
    if (isDragging) {
      canvas.drawCircle(
        knobPos,
        knobRadius + 15,
        Paint()
          ..color = AppTheme.primary.withAlpha(30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      );
    }

    // --- KNOB BODY ---
    canvas.drawCircle(
      knobPos,
      knobRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.3),
          radius: 0.8,
          colors: [
            Colors.white,
            Color(0xFFE2E8F0), // Light slate
          ],
        ).createShader(Rect.fromCircle(center: knobPos, radius: knobRadius)),
    );

    // Knob Inner rim (metallic effect)
    canvas.drawCircle(
      knobPos,
      knobRadius - 1.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Knob accent ring (primary color)
    canvas.drawCircle(
      knobPos,
      knobRadius * 0.4,
      Paint()
        ..color = AppTheme.primary.withAlpha(isDragging ? 255 : 150)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    
    // Center glow inside the knob
    if (isDragging) {
      canvas.drawCircle(
        knobPos,
        knobRadius * 0.25,
        Paint()
          ..color = AppTheme.primary.withAlpha(100)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  @override
  bool shouldRepaint(_JoystickPainter old) =>
      old.knobOffset != knobOffset || old.maxRadius != maxRadius;
}

/// Eagerly claims the gesture so the parent ScrollView cannot steal it.
class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
