enum RobotMode { manual, autonomous }

enum ConnectionStatus { disconnected, connecting, connected }

enum MovementCommand {
  forward,
  backward,
  left,
  right,
  curveLeft,
  curveRight,
  curveBackLeft,
  curveBackRight,
  stop,
}

extension MovementCommandExt on MovementCommand {
  String get code {
    switch (this) {
      case MovementCommand.forward:
        return 'F';
      case MovementCommand.backward:
        return 'B';
      case MovementCommand.left:
        return 'L';
      case MovementCommand.right:
        return 'R';
      case MovementCommand.curveLeft:
        return 'Q';
      case MovementCommand.curveRight:
        return 'E';
      case MovementCommand.curveBackLeft:
        return 'Z';
      case MovementCommand.curveBackRight:
        return 'C';
      case MovementCommand.stop:
        return 'S';
    }
  }

  String get label {
    switch (this) {
      case MovementCommand.forward:
        return 'Adelante';
      case MovementCommand.backward:
        return 'Atrás';
      case MovementCommand.left:
        return 'Izquierda';
      case MovementCommand.right:
        return 'Derecha';
      case MovementCommand.curveLeft:
        return 'Curva Izq.';
      case MovementCommand.curveRight:
        return 'Curva Der.';
      case MovementCommand.curveBackLeft:
        return 'Rev. Izq.';
      case MovementCommand.curveBackRight:
        return 'Rev. Der.';
      case MovementCommand.stop:
        return 'Detenido';
    }
  }
}
