import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/bluetooth_service.dart';
import '../providers/robot_controller.dart';
import '../theme/app_theme.dart';
import 'control_screen.dart';

class BluetoothScanScreen extends StatefulWidget {
  const BluetoothScanScreen({super.key});

  @override
  State<BluetoothScanScreen> createState() => _BluetoothScanScreenState();
}

class _BluetoothScanScreenState extends State<BluetoothScanScreen>
    with SingleTickerProviderStateMixin {
  List<BluetoothDevice> _devices = [];
  bool _loading = false;
  String? _error;
  late AnimationController _scanAnimController;

  @override
  void initState() {
    super.initState();
    _scanAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _requestPermissionsAndScan();
  }

  @override
  void dispose() {
    _scanAnimController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissionsAndScan() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final statuses = await [
      Permission.bluetooth,
      Permission.bluetoothConnect,
      Permission.bluetoothScan,
      Permission.locationWhenInUse,
    ].request();

    final denied = statuses.values.any((s) =>
        s == PermissionStatus.denied || s == PermissionStatus.permanentlyDenied);

    if (denied) {
      setState(() {
        _error = 'Se requieren permisos de Bluetooth y Ubicación para continuar.';
        _loading = false;
      });
      return;
    }

    await _scanDevices();
  }

  Future<void> _scanDevices() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _scanAnimController.repeat();

    try {
      final btService = context.read<BluetoothService>();
      final devices = await btService.getPairedDevices();
      setState(() {
        _devices = devices;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error al obtener dispositivos: $e';
        _loading = false;
      });
    } finally {
      _scanAnimController.stop();
      _scanAnimController.reset();
    }
  }

  Future<void> _connectTo(BluetoothDevice device) async {
    final btService = context.read<BluetoothService>();
    final robotController = context.read<RobotController>();

    setState(() {
      _loading = true;
      _error = null;
    });

    final success = await btService.connect(device);

    if (!mounted) return;

    setState(() => _loading = false);

    if (success) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, anim, __) => ChangeNotifierProvider.value(
            value: robotController,
            child: const ControlScreen(),
          ),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: anim,
            child: child,
          ),
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    } else {
      setState(() => _error = 'No se pudo conectar a ${device.name ?? device.address}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Logo / Icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.primary.withAlpha(120), width: 2),
              boxShadow: AppTheme.glowShadow(AppTheme.primary, spread: 6),
            ),
            child: const Icon(Icons.smart_toy_outlined, color: AppTheme.primary, size: 40),
          ),
          const SizedBox(height: 16),
          Text(
            'NAYRA',
            style: GoogleFonts.orbitron(
              color: AppTheme.primary,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: 8,
              shadows: [
                Shadow(color: AppTheme.primary.withAlpha(150), blurRadius: 20),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ROBOT CONTROL SYSTEM',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 24),
          // Divider line
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                AppTheme.primary.withAlpha(120),
                Colors.transparent,
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) return _buildLoadingState();
    if (_error != null) return _buildErrorState();
    if (_devices.isEmpty) return _buildEmptyState();
    return _buildDeviceList();
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(
            turns: _scanAnimController,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primary.withAlpha(80),
                  width: 2,
                ),
              ),
              child: const Icon(Icons.bluetooth_searching, color: AppTheme.primary, size: 28),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'ESCANEANDO...',
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 14,
              letterSpacing: 3,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Buscando dispositivos Bluetooth HC-05',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bluetooth_disabled, color: AppTheme.danger, size: 48),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.panelDecoration(borderColor: AppTheme.danger.withAlpha(120)),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _requestPermissionsAndScan,
              icon: const Icon(Icons.refresh),
              label: const Text('REINTENTAR'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bluetooth_searching, color: AppTheme.textSecondary, size: 48),
            const SizedBox(height: 16),
            Text(
              'Sin dispositivos emparejados',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Empareja el HC-05 en la configuración Bluetooth de Android primero (PIN: 1234)',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _scanDevices,
              icon: const Icon(Icons.refresh),
              label: const Text('ACTUALIZAR LISTA'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_devices.length} DISPOSITIVO${_devices.length != 1 ? "S" : ""} ENCONTRADO${_devices.length != 1 ? "S" : ""}',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: AppTheme.primary, size: 20),
                onPressed: _scanDevices,
                tooltip: 'Actualizar',
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            itemCount: _devices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) => _DeviceCard(
              device: _devices[i],
              onTap: () => _connectTo(_devices[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceCard extends StatefulWidget {
  final BluetoothDevice device;
  final VoidCallback onTap;

  const _DeviceCard({required this.device, required this.onTap});

  @override
  State<_DeviceCard> createState() => _DeviceCardState();
}

class _DeviceCardState extends State<_DeviceCard> {
  bool _hovered = false;

  bool get _isHC05 =>
      (widget.device.name ?? '').toUpperCase().contains('HC-05') ||
      (widget.device.name ?? '').toUpperCase().contains('HC05');

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _hovered = true),
      onTapUp: (_) => setState(() => _hovered = false),
      onTapCancel: () => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _hovered
              ? AppTheme.primary.withAlpha(20)
              : AppTheme.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isHC05
                ? AppTheme.primary.withAlpha(150)
                : _hovered
                    ? AppTheme.primary.withAlpha(100)
                    : AppTheme.border,
            width: _isHC05 ? 1.5 : 1,
          ),
          boxShadow: _isHC05
              ? AppTheme.glowShadow(AppTheme.primary, spread: 3)
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isHC05
                    ? AppTheme.primary.withAlpha(30)
                    : AppTheme.surface,
                border: Border.all(
                  color: _isHC05 ? AppTheme.primary : AppTheme.border,
                  width: 1.5,
                ),
              ),
              child: Icon(
                _isHC05 ? Icons.settings_input_antenna : Icons.bluetooth,
                color: _isHC05 ? AppTheme.primary : AppTheme.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.device.name ?? 'Dispositivo desconocido',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_isHC05) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withAlpha(30),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                                color: AppTheme.primary.withAlpha(120), width: 1),
                          ),
                          child: Text(
                            'HC-05',
                            style: TextStyle(
                              color: AppTheme.primary,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.device.address,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: _isHC05 ? AppTheme.primary : AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
