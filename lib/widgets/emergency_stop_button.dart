import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class EmergencyStopButton extends StatefulWidget {
  final VoidCallback onStop;

  const EmergencyStopButton({super.key, required this.onStop});

  @override
  State<EmergencyStopButton> createState() => _EmergencyStopButtonState();
}

class _EmergencyStopButtonState extends State<EmergencyStopButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.97, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _onTap() async {
    setState(() => _pressed = true);
    HapticFeedback.heavyImpact();
    widget.onStop();
    await Future.delayed(const Duration(milliseconds: 200));
    if (mounted) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (ctx, child) {
        return Transform.scale(
          scale: _pressed ? 0.96 : _pulseAnimation.value,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: _onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(
              colors: [
                AppTheme.danger,
                AppTheme.danger.withAlpha(200),
              ],
            ),
            border: Border.all(
              color: AppTheme.danger.withAlpha(180),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.danger.withAlpha(40),
                blurRadius: 12,
                spreadRadius: 1,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.stop_circle_outlined, color: Colors.white, size: 22),
              SizedBox(width: 10),
              Text(
                'PARADA DE EMERGENCIA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
