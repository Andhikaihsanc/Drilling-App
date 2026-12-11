import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/models/drilling_activity.dart';

import '../helpers/test_helpers.dart';

void main() {
  group('DrillingActivity model', () {
    test('toMap/fromMap roundtrip preserves all fields', () {
      final activity = buildActivity(
        id: 7,
        date: '01 January 2027',
        holeId: 'HD-900',
        accelX: -1.5,
        accelY: 0,
        accelZ: 9.81,
        gyroX: 0.25,
        gyroY: -0.5,
        gyroZ: 12.75,
        imagePath: '/tmp/photo.jpg',
        status: 'Not Complete',
        syncStatus: 'submitted',
        createdAt: '2027-01-01T08:30:00.000Z',
      );

      final restored = DrillingActivity.fromMap(activity.toMap());

      expect(restored.id, activity.id);
      expect(restored.date, activity.date);
      expect(restored.holeId, activity.holeId);
      expect(restored.accelX, activity.accelX);
      expect(restored.accelY, activity.accelY);
      expect(restored.accelZ, activity.accelZ);
      expect(restored.gyroX, activity.gyroX);
      expect(restored.gyroY, activity.gyroY);
      expect(restored.gyroZ, activity.gyroZ);
      expect(restored.imagePath, activity.imagePath);
      expect(restored.status, activity.status);
      expect(restored.syncStatus, activity.syncStatus);
      expect(restored.createdAt, activity.createdAt);
    });

    test('fromMap accepts integer numerics and null optional fields', () {
      final restored = DrillingActivity.fromMap(<String, dynamic>{
        'id': 3,
        'date': '02 February 2027',
        'hole_id': 'HD-1',
        'accel_x': 1,
        'accel_y': 2,
        'accel_z': 3,
        'gyro_x': null,
        'gyro_y': null,
        'gyro_z': null,
        'image_path': null,
        'status': 'Complete',
        'sync_status': 'draft',
        'created_at': '2027-02-02T00:00:00.000',
      });

      expect(restored.accelX, 1.0);
      expect(restored.accelY, 2.0);
      expect(restored.accelZ, 3.0);
      expect(restored.gyroX, isNull);
      expect(restored.imagePath, isNull);
    });

    test('roundtrips sync metadata and applies legacy defaults', () {
      final activity = DrillingActivity(
        date: '03 March 2027',
        holeId: 'HD-SYNC',
        status: 'Complete',
        syncStatus: 'submitted',
        syncState: 'failed',
        lastSyncAttempt: '2027-03-03T10:00:00.000Z',
        syncError: 'Simulated timeout',
        retryCount: 3,
        idempotencyKey: 'activity-123',
        createdAt: '2027-03-03T09:00:00.000Z',
      );

      final restored = DrillingActivity.fromMap(activity.toMap());

      expect(restored.syncState, 'failed');
      expect(restored.lastSyncAttempt, activity.lastSyncAttempt);
      expect(restored.syncError, activity.syncError);
      expect(restored.retryCount, 3);
      expect(restored.idempotencyKey, 'activity-123');

      final legacySubmittedMap = activity.toMap()
        ..remove('sync_state')
        ..remove('retry_count');
      legacySubmittedMap['sync_status'] = 'submitted';
      final legacyDraftMap = Map<String, dynamic>.from(legacySubmittedMap)
        ..['sync_status'] = 'draft';
      final legacySubmitted = DrillingActivity.fromMap(legacySubmittedMap);
      final legacyDraft = DrillingActivity.fromMap(legacyDraftMap);

      expect(legacySubmitted.syncState, 'synced');
      expect(legacyDraft.syncState, 'not_applicable');
      expect(legacySubmitted.retryCount, 0);
    });

    test('copyWith replaces provided values only', () {
      final original = buildActivity();
      final updated = original.copyWith(holeId: 'HD-2', status: 'Not Complete');

      expect(updated.holeId, 'HD-2');
      expect(updated.status, 'Not Complete');
      expect(updated.date, original.date);
      expect(updated.id, original.id);
    });

    test('survives 1000 randomized roundtrips', () {
      final random = Random(42);
      for (var i = 0; i < 1000; i++) {
        String text() =>
            List.generate(random.nextInt(12), (index) => 'x$index').join();
        double? number() =>
            random.nextBool() ? (random.nextDouble() * 2000 - 1000) : null;

        final activity = DrillingActivity(
          id: random.nextBool() ? random.nextInt(100000) : null,
          date: text(),
          holeId: text(),
          accelX: number(),
          accelY: number(),
          accelZ: number(),
          gyroX: number(),
          gyroY: number(),
          gyroZ: number(),
          imagePath: random.nextBool() ? '/tmp/${text()}.jpg' : null,
          status: random.nextBool() ? 'Complete' : 'Not Complete',
          syncStatus: random.nextBool() ? 'draft' : 'submitted',
          createdAt: '2027-01-01T00:00:00.000',
        );

        final restored = DrillingActivity.fromMap(activity.toMap());
        expect(restored.id, activity.id, reason: 'iteration $i');
        expect(restored.date, activity.date);
        expect(restored.holeId, activity.holeId);
        expect(restored.accelX, activity.accelX);
        expect(restored.gyroZ, activity.gyroZ);
        expect(restored.imagePath, activity.imagePath);
        expect(restored.status, activity.status);
        expect(restored.syncStatus, activity.syncStatus);
      }
    });
  });
}
