import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/radar_point.dart';
import '../models/robot_state.dart';
import '../services/bluetooth_service.dart';

class RobotController extends ChangeNotifier {
  final BluetoothService bluetoothService;

  RobotMode _mode = RobotMode.manual;
  RadarPoint? _lastRadarPoint;
  final List<RadarPoint> _radarHistory = [];
  final List<String> _terminalLog = [];
  MovementCommand _currentCommand = MovementCommand.stop;
  String _statusMessage = '';
  int _speed = 150;
  int _offsetLeft = 0;
  int _offsetRight = 0;

  StreamSubscription<String>? _dataSubscription;
  DateTime? _lastCommandTime;
  static const _commandDebounce = Duration(milliseconds: 80);

  RobotController({required this.bluetoothService}) {
    _subscribeToData();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _speed = prefs.getInt('speed') ?? 150;
    _offsetLeft = prefs.getInt('offset_left') ?? 0;
    _offsetRight = prefs.getInt('offset_right') ?? 0;
    notifyListeners();
  }

  // --- Getters ---
  RobotMode get mode => _mode;
  RadarPoint? get lastRadarPoint => _lastRadarPoint;
  List<RadarPoint> get radarHistory => List.unmodifiable(_radarHistory);
  List<String> get terminalLog => List.unmodifiable(_terminalLog);
  MovementCommand get currentCommand => _currentCommand;
  String get statusMessage => _statusMessage;
  int get speed => _speed;
  int get offsetLeft => _offsetLeft;
  int get offsetRight => _offsetRight;

  bool get isDangerous =>
      _lastRadarPoint != null && _lastRadarPoint!.isClose;

  void _subscribeToData() {
    _dataSubscription?.cancel();
    _dataSubscription = bluetoothService.dataStream.listen(_parseIncomingData);
  }

  void _parseIncomingData(String raw) {
    _addToLog('← $raw');

    // Format: "A:180,D:45"
    if (raw.startsWith('A:') && raw.contains(',D:')) {
      try {
        final parts = raw.split(',');
        final angle = int.parse(parts[0].substring(2));
        final dist = double.parse(parts[1].substring(2));
        final point = RadarPoint(
          angle: angle,
          distance: dist,
          timestamp: DateTime.now(),
        );
        _lastRadarPoint = point;
        _radarHistory.add(point);
        if (_radarHistory.length > 200) {
          _radarHistory.removeAt(0);
        }
        if (dist < 10) {
          _statusMessage = '⚠ OBSTÁCULO DETECTADO (${dist.toStringAsFixed(0)} cm)';
        } else {
          _statusMessage = 'Distancia: ${dist.toStringAsFixed(1)} cm | Ángulo: $angle°';
        }
        notifyListeners();
      } catch (e) {
        debugPrint('Parse radar error: $e');
      }
      return;
    }

    // Format: "ST:OBSTACULO" or similar status
    if (raw.startsWith('ST:')) {
      _statusMessage = raw.substring(3);
      notifyListeners();
      return;
    }

    // Speed acknowledgment from Arduino: "V:200"
    if (raw.startsWith('V:')) {
      try {
        final val = int.parse(raw.substring(2));
        _speed = val;
        _statusMessage = 'Velocidad confirmada: $val';
        notifyListeners();
      } catch (_) {}
      return;
    }

    // Offset acknowledgments
    if (raw.contains('Offset Izquierdo:')) {
      _statusMessage = raw;
      notifyListeners();
      return;
    }
    if (raw.contains('Offset Derecho:')) {
      _statusMessage = raw;
      notifyListeners();
      return;
    }

    notifyListeners();
  }

  void _addToLog(String msg) {
    final time = DateTime.now();
    final formatted =
        '[${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}] $msg';
    _terminalLog.add(formatted);
    if (_terminalLog.length > 300) {
      _terminalLog.removeAt(0);
    }
  }

  Future<void> sendMovement(MovementCommand cmd) async {
    if (_mode != RobotMode.manual) return;

    final now = DateTime.now();
    if (_lastCommandTime != null &&
        now.difference(_lastCommandTime!) < _commandDebounce) {
      return;
    }
    _lastCommandTime = now;

    if (_currentCommand == cmd) return;
    _currentCommand = cmd;
    notifyListeners();

    _addToLog('→ ${cmd.code} [${cmd.label}]');
    await bluetoothService.sendCommand(cmd.code);
  }

  Future<void> setSpeed(int value) async {
    final clamped = value.clamp(0, 255);
    _speed = clamped;
    notifyListeners();
    _addToLog('→ V$clamped [VELOCIDAD]');
    await bluetoothService.sendCommand('V$clamped');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('speed', clamped);
  }

  Future<void> setOffsetLeft(int value) async {
    final clamped = value.clamp(-100, 100);
    _offsetLeft = clamped;
    notifyListeners();
    _addToLog('→ I$clamped [OFFSET IZQ]');
    await bluetoothService.sendCommand('I$clamped');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('offset_left', clamped);
  }

  Future<void> setOffsetRight(int value) async {
    final clamped = value.clamp(-100, 100);
    _offsetRight = clamped;
    notifyListeners();
    _addToLog('→ D$clamped [OFFSET DER]');
    await bluetoothService.sendCommand('D$clamped');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('offset_right', clamped);
  }

  Future<void> emergencyStop() async {
    _currentCommand = MovementCommand.stop;
    _statusMessage = '🛑 PARADA DE EMERGENCIA';
    notifyListeners();
    _addToLog('→ S [EMERGENCIA]');
    await bluetoothService.sendCommand('S');
  }

  Future<void> setMode(RobotMode mode) async {
    _mode = mode;
    final cmd = mode == RobotMode.autonomous ? 'A' : 'M';
    _addToLog('→ $cmd [MODO: ${mode == RobotMode.autonomous ? "AUTÓNOMO" : "MANUAL"}]');
    await bluetoothService.sendCommand(cmd);
    notifyListeners();
  }

  void addManualLog(String msg) {
    _addToLog(msg);
    notifyListeners();
  }

  void clearLog() {
    _terminalLog.clear();
    notifyListeners();
  }

  void clearRadarHistory() {
    _radarHistory.clear();
    _lastRadarPoint = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _dataSubscription?.cancel();
    super.dispose();
  }
}
