import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'services/bluetooth_service.dart';
import 'providers/robot_controller.dart';
import 'screens/bluetooth_scan_screen.dart';

void main() {
  runApp(const NayraApp());
}

class NayraApp extends StatelessWidget {
  const NayraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BluetoothService()),
        ChangeNotifierProxyProvider<BluetoothService, RobotController>(
          create: (ctx) =>
              RobotController(bluetoothService: ctx.read<BluetoothService>()),
          update: (ctx, bt, prev) =>
              prev ?? RobotController(bluetoothService: bt),
        ),
      ],
      child: MaterialApp(
        title: 'Nayra Robot Control',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme.copyWith(
          textTheme: GoogleFonts.rajdhaniTextTheme(AppTheme.theme.textTheme),
        ),
        home: const BluetoothScanScreen(),
      ),
    );
  }
}
