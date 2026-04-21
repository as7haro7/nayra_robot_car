class RadarPoint {
  final int angle;     // 0 - 180 degrees (servo position)
  final double distance; // cm
  final DateTime timestamp;

  RadarPoint({
    required this.angle,
    required this.distance,
    required this.timestamp,
  });

  bool get isClose => distance < 10;
  bool get isNear => distance < 30;

  @override
  String toString() => 'RadarPoint(angle: $angle°, dist: ${distance.toStringAsFixed(1)} cm)';
}
