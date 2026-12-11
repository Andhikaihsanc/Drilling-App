import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/drilling_activity.dart';
import '../services/database_helper.dart';
import '../services/media_service.dart';
import '../services/sensor_service.dart';

class DrillingProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final SensorService _sensorService = SensorService();
  final MediaService _mediaService = MediaService();

  List<DrillingActivity> _draftActivities = [];
  List<DrillingActivity> _submittedActivities = [];
  bool _isLoading = false;

  List<DrillingActivity> get draftActivities => _draftActivities;
  List<DrillingActivity> get submittedActivities => _submittedActivities;
  bool get isLoading => _isLoading;

  Future<void> loadAllActivities() async {
    _isLoading = true;
    notifyListeners();

    try {
      final drafts = await _dbHelper.getActivitiesBySyncStatus('draft');
      final submitted = await _dbHelper.getActivitiesBySyncStatus('submitted');

      _draftActivities = drafts;
      _submittedActivities = submitted;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveActivity({
    required String date,
    required String holeId,
    required String status,
    required String syncStatus, // 'draft' atau 'submitted'
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    String? imagePath,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final activity = DrillingActivity(
      date: date,
      holeId: holeId,
      accelX: accelX,
      accelY: accelY,
      accelZ: accelZ,
      gyroX: gyroX,
      gyroY: gyroY,
      gyroZ: gyroZ,
      imagePath: imagePath,
      status: status,
      syncStatus: syncStatus,
      createdAt: now,
      submittedAt: syncStatus == 'submitted' ? now : null,
      notes: _normalizeNotes(notes),
    );

    await _dbHelper.insertActivity(activity);
    await loadAllActivities();
  }

  Future<void> updateActivity({
    required int id,
    required String createdAt,
    required String date,
    required String holeId,
    required String status,
    required String syncStatus, // 'draft' atau 'submitted'
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    String? imagePath,
    String? submittedAt,
    String? notes,
  }) async {
    final now = DateTime.now().toIso8601String();
    final activity = DrillingActivity(
      id: id,
      date: date,
      holeId: holeId,
      accelX: accelX,
      accelY: accelY,
      accelZ: accelZ,
      gyroX: gyroX,
      gyroY: gyroY,
      gyroZ: gyroZ,
      imagePath: imagePath,
      status: status,
      syncStatus: syncStatus,
      createdAt: createdAt,
      submittedAt: syncStatus == 'submitted' ? (submittedAt ?? now) : null,
      notes: _normalizeNotes(notes),
    );

    final updated = await _dbHelper.updateActivity(activity);
    if (updated == 0) {
      throw StateError('The draft no longer exists.');
    }
    await loadAllActivities();
  }

  String? _normalizeNotes(String? notes) {
    final trimmed = notes?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  Future<bool> deleteDraft(int id) async {
    final deleted = await _dbHelper.deleteDraft(id);
    await loadAllActivities();
    return deleted > 0;
  }

  Future<SensorReading> readAccelerometer() =>
      _sensorService.getAccelerometerReading();

  Future<SensorReading> readGyroscope() => _sensorService.getGyroscopeReading();

  Future<File?> captureOrPickImage(ImageSource source) =>
      _mediaService.pickAndCompressImage(source);
}
