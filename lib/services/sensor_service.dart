import 'package:sensors_plus/sensors_plus.dart';

class SensorReading {
  final double x;
  final double y;
  final double z;

  const SensorReading({
    required this.x,
    required this.y,
    required this.z,
  });
}

class SensorService {
  Future<SensorReading> getAccelerometerReading() async {
    final event = await userAccelerometerEventStream().first;
    return SensorReading(
      x: event.x,
      y: event.y,
      z: event.z,
    );
  }

  Future<SensorReading> getGyroscopeReading() async {
    final event = await gyroscopeEventStream().first;
    return SensorReading(
      x: event.x,
      y: event.y,
      z: event.z,
    );
  }
}