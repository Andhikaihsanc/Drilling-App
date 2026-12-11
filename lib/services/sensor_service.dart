import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

class SensorReading {
  final double x;
  final double y;
  final double z;
  final int sampleCount;
  final double stdDev;

  const SensorReading({
    required this.x,
    required this.y,
    required this.z,
    this.sampleCount = 1,
    this.stdDev = 0,
  });
}

class SensorService {
  static const int _maxSamples = 10;
  static const Duration _window = Duration(milliseconds: 400);
  static const Duration _timeout = Duration(milliseconds: 800);

  Future<SensorReading> getAccelerometerReading() =>
      _sample(userAccelerometerEventStream());

  Future<SensorReading> getGyroscopeReading() =>
      _sample(gyroscopeEventStream());

  Future<SensorReading> _sample(Stream<dynamic> stream) async {
    final xs = <double>[];
    final ys = <double>[];
    final zs = <double>[];
    final sw = Stopwatch()..start();

    try {
      await for (final event in stream.timeout(_timeout)) {
        xs.add((event.x as num).toDouble());
        ys.add((event.y as num).toDouble());
        zs.add((event.z as num).toDouble());
        if (xs.length >= _maxSamples || sw.elapsed >= _window) break;
      }
    } on TimeoutException {
      if (xs.isEmpty) rethrow;
    }

    if (xs.isEmpty) {
      throw StateError('No sensor samples received');
    }

    double avg(List<double> v) => v.reduce((a, b) => a + b) / v.length;
    final ax = avg(xs);
    final ay = avg(ys);
    final az = avg(zs);

    double variance(List<double> v, double mean) {
      var sum = 0.0;
      for (final value in v) {
        final d = value - mean;
        sum += d * d;
      }
      return sum / v.length;
    }

    final stdDev = math.sqrt(
      (variance(xs, ax) + variance(ys, ay) + variance(zs, az)) / 3,
    );

    return SensorReading(
      x: ax,
      y: ay,
      z: az,
      sampleCount: xs.length,
      stdDev: stdDev,
    );
  }
}
