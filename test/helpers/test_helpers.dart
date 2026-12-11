import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/services/cache_service.dart';
import 'package:test_app/services/sensor_service.dart';

const String _transparentPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
    '+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

File createTempImageFile() {
  final dir = Directory.systemTemp.createTempSync('drilling_test_');
  addTearDown(() {
    if (dir.existsSync()) {
      dir.deleteSync(recursive: true);
    }
  });
  final file = File('${dir.path}/test.png');
  file.writeAsBytesSync(base64Decode(_transparentPngBase64));
  return file;
}

DrillingActivity buildActivity({
  int? id = 1,
  String date = '11 December 2026',
  String holeId = 'DH-001A',
  double? accelX = 1.0,
  double? accelY = 2.0,
  double? accelZ = 3.0,
  double? gyroX = 4.0,
  double? gyroY = 5.0,
  double? gyroZ = 6.0,
  String? imagePath,
  String status = 'Complete',
  String syncStatus = 'draft',
  String? syncState,
  String createdAt = '2026-12-11T10:00:00.000',
  String? submittedAt,
  String? notes,
  String? lastSyncAttempt,
  String? syncError,
  int retryCount = 0,
  String? idempotencyKey,
}) {
  return DrillingActivity(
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
    syncState: syncState,
    createdAt: createdAt,
    submittedAt: submittedAt,
    notes: notes,
    lastSyncAttempt: lastSyncAttempt,
    syncError: syncError,
    retryCount: retryCount,
    idempotencyKey: idempotencyKey,
  );
}

class FakeDrillingProvider extends DrillingProvider {
  FakeDrillingProvider({
    List<DrillingActivity>? drafts,
    List<DrillingActivity>? submitted,
    this.loading = false,
    this.accelReading = const SensorReading(x: 1, y: 2, z: 3),
    this.gyroReading = const SensorReading(x: 4, y: 5, z: 6),
    this.imageToReturn,
    this.sensorError,
    super.cacheService,
    this.cacheSummaryOverride,
    this.cleanupResultOverride,
    this.cacheReadyOverride,
    this.syncResultOverride,
    this.syncingOverride = false,
  }) : drafts = drafts ?? <DrillingActivity>[],
       submitted = submitted ?? <DrillingActivity>[];

  final List<DrillingActivity> drafts;
  final List<DrillingActivity> submitted;
  final bool loading;
  final SensorReading accelReading;
  final SensorReading gyroReading;
  final File? imageToReturn;
  final Object? sensorError;
  final CacheSummary? cacheSummaryOverride;
  final CacheCleanupResult? cleanupResultOverride;
  final bool? cacheReadyOverride;
  final SyncBatchResult? syncResultOverride;
  final bool syncingOverride;

  int loadCallCount = 0;
  int accelCallCount = 0;
  int gyroCallCount = 0;
  int imagePickCallCount = 0;
  int clearUnusedCacheCallCount = 0;
  int syncNowCallCount = 0;
  final List<Map<String, Object?>> savedActivities = <Map<String, Object?>>[];
  final List<Map<String, Object?>> updatedActivities = <Map<String, Object?>>[];

  @override
  List<DrillingActivity> get draftActivities => drafts;

  @override
  List<DrillingActivity> get submittedActivities => submitted;

  @override
  bool get isLoading => loading;

  @override
  CacheSummary get cacheSummary => cacheSummaryOverride ?? super.cacheSummary;

  @override
  bool get isCacheReady =>
      cacheReadyOverride ??
      (cacheSummaryOverride != null || super.isCacheReady);

  @override
  bool get isSyncing => syncingOverride || super.isSyncing;

  @override
  Future<void> loadAllActivities() async {
    loadCallCount++;
  }

  @override
  Future<CacheCleanupResult> clearUnusedCache() async {
    clearUnusedCacheCallCount++;
    final result = cleanupResultOverride;
    if (result != null) return result;
    return super.clearUnusedCache();
  }

  @override
  Future<SyncBatchResult> syncNow() async {
    syncNowCallCount++;
    final result = syncResultOverride;
    if (result != null) return result;
    return super.syncNow();
  }

  @override
  Future<SensorReading> readAccelerometer() async {
    accelCallCount++;
    if (sensorError != null) throw sensorError!;
    return accelReading;
  }

  @override
  Future<SensorReading> readGyroscope() async {
    gyroCallCount++;
    if (sensorError != null) throw sensorError!;
    return gyroReading;
  }

  @override
  Future<File?> captureOrPickImage(ImageSource source) async {
    imagePickCallCount++;
    return imageToReturn;
  }

  @override
  Future<void> saveActivity({
    required String date,
    required String holeId,
    required String status,
    required String syncStatus,
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    String? imagePath,
    String? notes,
  }) async {
    savedActivities.add({
      'date': date,
      'holeId': holeId,
      'status': status,
      'syncStatus': syncStatus,
      'accelX': accelX,
      'accelY': accelY,
      'accelZ': accelZ,
      'gyroX': gyroX,
      'gyroY': gyroY,
      'gyroZ': gyroZ,
      'imagePath': imagePath,
      'notes': notes,
    });
  }

  @override
  Future<void> updateActivity({
    required int id,
    required String createdAt,
    required String date,
    required String holeId,
    required String status,
    required String syncStatus,
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    String? imagePath,
    String? notes,
    String? submittedAt,
  }) async {
    updatedActivities.add({
      'id': id,
      'createdAt': createdAt,
      'date': date,
      'holeId': holeId,
      'status': status,
      'syncStatus': syncStatus,
      'accelX': accelX,
      'accelY': accelY,
      'accelZ': accelZ,
      'gyroX': gyroX,
      'gyroY': gyroY,
      'gyroZ': gyroZ,
      'imagePath': imagePath,
      'notes': notes,
      'submittedAt': submittedAt,
    });
  }
}
