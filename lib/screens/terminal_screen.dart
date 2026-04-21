import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/robot_controller.dart';
import '../services/bluetooth_service.dart';
import '../theme/app_theme.dart';

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _scrollController.dispose();
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendCommand() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final btService = context.read<BluetoothService>();
    btService.sendCommand(text);

    final robot = context.read<RobotController>();
    robot.addManualLog('→ $text [MANUAL]');

    _inputController.clear();
    _focusNode.requestFocus();
  }

  Color _lineColor(String line) {
    if (line.contains('→')) return AppTheme.primary;
    if (line.contains('←')) return AppTheme.success;
    if (line.contains('EMERGENCIA')) return AppTheme.danger;
    if (line.contains('MODO')) return AppTheme.accent;
    if (line.contains('VELOCIDAD')) return AppTheme.warning;
    if (line.contains('MANUAL]')) return const Color(0xFFE67E22);
    return AppTheme.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final robot = context.watch<RobotController>();
    final log = robot.terminalLog;

    _scrollToBottom();

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.border)),
          ),
          child: Row(
            children: [
              const Icon(Icons.terminal, color: AppTheme.primary, size: 16),
              const SizedBox(width: 8),
              Text(
                'TERMINAL',
                style: TextStyle(
                  color: AppTheme.primary,
                  fontSize: 12,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Orbitron',
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  '${log.length} líneas',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              // Copy all
              IconButton(
                icon: const Icon(Icons.copy, size: 18),
                color: AppTheme.textSecondary,
                tooltip: 'Copiar todo',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: log.join('\n')));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Log copiado al portapapeles'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              // Clear
              IconButton(
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                color: AppTheme.textSecondary,
                tooltip: 'Limpiar terminal',
                onPressed: robot.clearLog,
              ),
            ],
          ),
        ),
        // Log content
        Expanded(
          child: Container(
            color: AppTheme.surfaceAlt,
            child: log.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.terminal,
                            color: AppTheme.textSecondary.withAlpha(60),
                            size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Esperando datos del Arduino...',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: log.length,
                    itemBuilder: (ctx, i) {
                      final line = log[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          line,
                          style: TextStyle(
                            color: _lineColor(line),
                            fontSize: 12,
                            fontFamily: 'monospace',
                            height: 1.5,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
        // Input bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            border: Border(top: BorderSide(color: AppTheme.border)),
            boxShadow: [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 8,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.chevron_right,
                  color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _inputController,
                  focusNode: _focusNode,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 14,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enviar comando...',
                    hintStyle: TextStyle(
                      color: AppTheme.textSecondary.withAlpha(150),
                      fontSize: 14,
                      fontFamily: 'monospace',
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 8),
                  ),
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendCommand(),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _sendCommand,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.send, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
