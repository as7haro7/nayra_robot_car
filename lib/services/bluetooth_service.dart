import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import '../models/robot_state.dart';

class BluetoothService extends ChangeNotifier {
  final FlutterBluetoothSerial _bluetooth = FlutterBluetoothSerial.instance;

  BluetoothConnection? _connection;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String _connectedDeviceName = '';
  String _buffer = '';

  final StreamController<String> _dataController =
      StreamController<String>.broadcast();

  ConnectionStatus get status => _status;
  String get connectedDeviceName => _connectedDeviceName;
  Stream<String> get dataStream => _dataController.stream;
  bool get isConnected => _status == ConnectionStatus.connected;

  Future<List<BluetoothDevice>> getPairedDevices() async {
    try {
      final devices = await _bluetooth.getBondedDevices();
      return devices;
    } catch (e) {
      debugPrint('Error getting paired devices: $e');
      return [];
    }
  }

  Future<bool> connect(BluetoothDevice device) async {
    if (_status == ConnectionStatus.connecting) return false;

    _status = ConnectionStatus.connecting;
    _connectedDeviceName = device.name ?? device.address;
    notifyListeners();

    try {
      _connection = await BluetoothConnection.toAddress(device.address);
      _status = ConnectionStatus.connected;
      notifyListeners();

      _connection!.input!.listen(
        _onDataReceived,
        onDone: _onDisconnected,
        onError: (e) {
          debugPrint('BT stream error: $e');
          _onDisconnected();
        },
      );

      return true;
    } catch (e) {
      debugPrint('Connection failed: $e');
      _status = ConnectionStatus.disconnected;
      _connectedDeviceName = '';
      notifyListeners();
      return false;
    }
  }

  void _onDataReceived(Uint8List data) {
    _buffer += String.fromCharCodes(data);
    // Process complete lines separated by newline
    while (_buffer.contains('\n')) {
      final idx = _buffer.indexOf('\n');
      final line = _buffer.substring(0, idx).trim();
      _buffer = _buffer.substring(idx + 1);
      if (line.isNotEmpty) {
        _dataController.add(line);
      }
    }
  }

  void _onDisconnected() {
    _status = ConnectionStatus.disconnected;
    _connectedDeviceName = '';
    _buffer = '';
    notifyListeners();
  }

  Future<void> sendCommand(String cmd) async {
    if (!isConnected || _connection == null) return;
    try {
      _connection!.output.add(Uint8List.fromList(cmd.codeUnits));
      await _connection!.output.allSent;
    } catch (e) {
      debugPrint('Send error: $e');
      _onDisconnected();
    }
  }

  Future<void> disconnect() async {
    await _connection?.close();
    _onDisconnected();
  }

  @override
  void dispose() {
    _dataController.close();
    _connection?.dispose();
    super.dispose();
  }
}
