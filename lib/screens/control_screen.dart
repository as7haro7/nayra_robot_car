import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/robot_state.dart';
import '../providers/robot_controller.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/joystick_widget.dart';
import '../widgets/radar_painter.dart';
import '../widgets/distance_indicator.dart';
import '../widgets/emergency_stop_button.dart';
import 'bluetooth_scan_screen.dart';
import 'terminal_screen.dart';

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    final btService = context.watch<BluetoothService>();

    // Auto-navigate back if disconnected
    if (btService.status == ConnectionStatus.disconnected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Bluetooth desconectado'),
              backgroundColor: AppTheme.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => MultiProvider(
                providers: [
                  ChangeNotifierProvider.value(value: btService),
                  ChangeNotifierProxyProvider<BluetoothService, RobotController>(
                    create: (ctx) => RobotController(
                        bluetoothService: ctx.read<BluetoothService>()),
                    update: (ctx, bt, prev) =>
                        prev ?? RobotController(bluetoothService: bt),
                  ),
                ],
                child: const BluetoothScanScreen(),
              ),
            ),
          );
        }
      });
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, btService),
            Expanded(
              child: IndexedStack(
                index: _currentTab,
                children: const [
                  _ControlTab(),
                  _RadarTab(),
                  TerminalScreen(),
                  _SettingsTab(),
                ],
              ),
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, BluetoothService btService) {
    final robot = context.watch<RobotController>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          bottom: BorderSide(color: AppTheme.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Status indicator
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.success,
              boxShadow: AppTheme.glowShadow(AppTheme.success, spread: 3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  btService.connectedDeviceName,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (robot.statusMessage.isNotEmpty)
                  Text(
                    robot.statusMessage,
                    style: TextStyle(
                      color: robot.isDangerous
                          ? AppTheme.danger
                          : AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          // Mode toggle
          _ModeToggle(
            mode: robot.mode,
            onChanged: (v) =>
                robot.setMode(v ? RobotMode.autonomous : RobotMode.manual),
          ),
          const SizedBox(width: 8),
          // Disconnect
          IconButton(
            icon: const Icon(Icons.bluetooth_disabled, size: 20),
            color: AppTheme.textSecondary,
            onPressed: () async {
              await btService.disconnect();
            },
            tooltip: 'Desconectar',
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      (Icons.gamepad_outlined, Icons.gamepad, 'Control'),
      (Icons.radar_outlined, Icons.radar, 'Radar'),
      (Icons.terminal_outlined, Icons.terminal, 'Terminal'),
      (Icons.tune_outlined, Icons.tune, 'Ajustes'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = i == _currentTab;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _currentTab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: selected ? AppTheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? tabs[i].$2 : tabs[i].$1,
                      color: selected ? AppTheme.primary : AppTheme.textSecondary,
                      size: 22,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tabs[i].$3,
                      style: TextStyle(
                        color: selected ? AppTheme.primary : AppTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 1: Control Manual
// ─────────────────────────────────────────────────────────────────────────────
class _ControlTab extends StatelessWidget {
  const _ControlTab();

  @override
  Widget build(BuildContext context) {
    final robot = context.watch<RobotController>();
    final isManual = robot.mode == RobotMode.manual;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Distance indicator at top
          DistanceIndicator(
            distance: robot.lastRadarPoint?.distance,
            angle: robot.lastRadarPoint?.angle,
          ),
          const SizedBox(height: 14),

          // Mode warning banner for autonomous
          if (!isManual)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppTheme.accent.withAlpha(15),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppTheme.accent.withAlpha(80), width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_mode, color: AppTheme.accent, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'MODO AUTÓNOMO ACTIVO — El joystick está deshabilitado',
                      style: TextStyle(
                        color: AppTheme.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Joystick - full width
          AbsorbPointer(
            absorbing: !isManual,
            child: Opacity(
              opacity: isManual ? 1.0 : 0.4,
              child: JoystickWidget(
                onCommand: robot.sendMovement,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Emergency stop - full width bar below joystick
          EmergencyStopButton(onStop: robot.emergencyStop),
          const SizedBox(height: 14),

          // Status log (last 5 entries)
          _RecentLogWidget(log: robot.terminalLog),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 4: Ajustes (Settings)
// ─────────────────────────────────────────────────────────────────────────────
class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    final robot = context.watch<RobotController>();
    final isManual = robot.mode == RobotMode.manual;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Speed control slider
          _SpeedControlWidget(
            speed: robot.speed,
            enabled: isManual,
            onChanged: robot.setSpeed,
          ),
          const SizedBox(height: 14),

          // Offset calibration sliders
          _OffsetControlWidget(
            offsetLeft: robot.offsetLeft,
            offsetRight: robot.offsetRight,
            enabled: isManual,
            onLeftChanged: robot.setOffsetLeft,
            onRightChanged: robot.setOffsetRight,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Offset Control Widget
// ─────────────────────────────────────────────────────────────────────────────
class _OffsetControlWidget extends StatelessWidget {
  final int offsetLeft;
  final int offsetRight;
  final bool enabled;
  final Function(int) onLeftChanged;
  final Function(int) onRightChanged;

  const _OffsetControlWidget({
    required this.offsetLeft,
    required this.offsetRight,
    required this.enabled,
    required this.onLeftChanged,
    required this.onRightChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.panelDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune, color: AppTheme.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'CALIBRACIÓN DE MOTORES (OFFSET)',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  fontFamily: 'Orbitron',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSlider(
            context: context,
            label: 'IZQUIERDO',
            value: offsetLeft,
            onChanged: onLeftChanged,
          ),
          const SizedBox(height: 12),
          _buildSlider(
            context: context,
            label: 'DERECHO',
            value: offsetRight,
            onChanged: onRightChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required BuildContext context,
    required String label,
    required int value,
    required Function(int) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            Text(
              value > 0 ? '+$value' : '$value',
              style: TextStyle(
                color: value == 0 ? AppTheme.textSecondary : AppTheme.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        AbsorbPointer(
          absorbing: !enabled,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.4,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppTheme.primary,
                inactiveTrackColor: AppTheme.border,
                thumbColor: AppTheme.primary,
                overlayColor: AppTheme.primary.withAlpha(30),
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Slider(
                value: value.toDouble(),
                min: -100,
                max: 100,
                divisions: 200,
                onChanged: (v) => onChanged(v.round()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Speed Control Widget
// ─────────────────────────────────────────────────────────────────────────────
class _SpeedControlWidget extends StatelessWidget {
  final int speed;
  final bool enabled;
  final Function(int) onChanged;

  const _SpeedControlWidget({
    required this.speed,
    required this.enabled,
    required this.onChanged,
  });

  String get _speedLabel {
    if (speed < 80) return 'LENTO';
    if (speed < 170) return 'MEDIO';
    return 'RÁPIDO';
  }

  Color get _speedColor {
    if (speed < 80) return AppTheme.success;
    if (speed < 170) return AppTheme.warning;
    return AppTheme.danger;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.panelDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.speed, color: AppTheme.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                'VELOCIDAD',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                  fontFamily: 'Orbitron',
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _speedColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _speedColor.withAlpha(80)),
                ),
                child: Text(
                  _speedLabel,
                  style: TextStyle(
                    color: _speedColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '$speed',
                style: GoogleFonts.orbitron(
                  color: _speedColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '/ 255',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AbsorbPointer(
            absorbing: !enabled,
            child: Opacity(
              opacity: enabled ? 1.0 : 0.4,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: _speedColor,
                  thumbColor: _speedColor,
                  overlayColor: _speedColor.withAlpha(30),
                  trackHeight: 6,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 10,
                  ),
                ),
                child: Slider(
                  value: speed.toDouble(),
                  min: 0,
                  max: 255,
                  divisions: 51,
                  label: '$speed',
                  onChanged: (v) => onChanged(v.round()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentLogWidget extends StatelessWidget {
  final List<String> log;
  const _RecentLogWidget({required this.log});

  @override
  Widget build(BuildContext context) {
    final recent = log.length > 5 ? log.sublist(log.length - 5) : log;

    return Container(
      decoration: AppTheme.panelDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTIVIDAD RECIENTE',
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 10,
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
              fontFamily: 'Orbitron',
            ),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Text(
              'Sin actividad aún...',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            )
          else
            ...recent.reversed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  entry,
                  style: TextStyle(
                    color: entry.contains('→')
                        ? AppTheme.primary.withAlpha(200)
                        : AppTheme.textSecondary,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 2: Radar / Sonar
// ─────────────────────────────────────────────────────────────────────────────
class _RadarTab extends StatelessWidget {
  const _RadarTab();

  @override
  Widget build(BuildContext context) {
    final robot = context.watch<RobotController>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          RadarWidget(
            currentPoint: robot.lastRadarPoint,
            history: robot.radarHistory,
          ),
          const SizedBox(height: 14),
          DistanceIndicator(
            distance: robot.lastRadarPoint?.distance,
            angle: robot.lastRadarPoint?.angle,
          ),
          const SizedBox(height: 14),
          // Stats grid
          _RadarStatsGrid(robot: robot),
          const SizedBox(height: 14),
          // Clear button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: robot.clearRadarHistory,
              icon: const Icon(Icons.clear_all),
              label: const Text('LIMPIAR HISTORIAL DE RADAR'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textSecondary,
                side: const BorderSide(color: AppTheme.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarStatsGrid extends StatelessWidget {
  final RobotController robot;
  const _RadarStatsGrid({required this.robot});

  @override
  Widget build(BuildContext context) {
    final history = robot.radarHistory;
    final minDist = history.isEmpty
        ? null
        : history.map((p) => p.distance).reduce((a, b) => a < b ? a : b);
    final maxDist = history.isEmpty
        ? null
        : history.map((p) => p.distance).reduce((a, b) => a > b ? a : b);
    final dangerousCount = history.where((p) => p.isClose).length;

    final stats = [
      ('PUNTOS', '${history.length}', AppTheme.primary),
      ('MÍNIMA', minDist != null ? '${minDist.toStringAsFixed(0)}cm' : '---', AppTheme.danger),
      ('MÁXIMA', maxDist != null ? '${maxDist.toStringAsFixed(0)}cm' : '---', AppTheme.success),
      ('ALERTAS', '$dangerousCount', AppTheme.warning),
    ];

    return Row(
      children: stats
          .map(
            (s) => Expanded(
              child: Container(
                margin: EdgeInsets.only(
                    right: stats.indexOf(s) < 3 ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: AppTheme.panelDecoration(
                    borderColor: s.$3.withAlpha(40)),
                child: Column(
                  children: [
                    Text(
                      s.$2,
                      style: GoogleFonts.orbitron(
                        color: s.$3,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.$1,
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 9,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mode Toggle widget
// ─────────────────────────────────────────────────────────────────────────────
class _ModeToggle extends StatelessWidget {
  final RobotMode mode;
  final Function(bool) onChanged;

  const _ModeToggle({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isAuto = mode == RobotMode.autonomous;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          isAuto ? 'AUTO' : 'MANUAL',
          style: TextStyle(
            color: isAuto ? AppTheme.accent : AppTheme.primary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 4),
        Switch(
          value: isAuto,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
