import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/services/sync_service.dart';

DrillingActivity _activity() => DrillingActivity(
  date: '11 December 2026',
  holeId: 'DH-SYNC',
  status: 'Complete',
  syncStatus: 'submitted',
  syncState: 'pending_sync',
  idempotencyKey: 'activity-fixed-key',
  createdAt: '2026-12-11T10:00:00.000Z',
);

void main() {
  group('SyncService', () {
    test('succeeds with simulated latency and reports one attempt', () async {
      final delays = <Duration>[];
      final attempts = <int>[];
      final service = SyncService(
        config: const SyncSimulationConfig(
          latency: Duration(milliseconds: 250),
        ),
        delay: (duration) async => delays.add(duration),
        onAttempt: (_, _, attempt) => attempts.add(attempt),
      );

      final result = await service.sync(_activity());

      expect(result.attempts, 1);
      expect(result.idempotencyKey, 'activity-fixed-key');
      expect(attempts, [1]);
      expect(delays, [const Duration(milliseconds: 250)]);
    });

    test(
      'retries timeout with exponential backoff and reuses the key',
      () async {
        final delays = <Duration>[];
        final keys = <String>[];
        final service = SyncService(
          config: const SyncSimulationConfig(
            latency: Duration(milliseconds: 100),
            initialBackoff: Duration(seconds: 1),
            outcomes: [SyncAttemptOutcome.timeout, SyncAttemptOutcome.success],
          ),
          delay: (duration) async => delays.add(duration),
          onAttempt: (_, key, _) => keys.add(key),
        );

        final result = await service.sync(_activity());

        expect(result.attempts, 2);
        expect(keys, ['activity-fixed-key', 'activity-fixed-key']);
        expect(delays, [
          const Duration(milliseconds: 100),
          const Duration(seconds: 1),
          const Duration(milliseconds: 100),
        ]);
      },
    );

    test('stops after max attempts and reports the final failure', () async {
      final service = SyncService(
        config: const SyncSimulationConfig(
          maxAttempts: 3,
          outcomes: [
            SyncAttemptOutcome.failure,
            SyncAttemptOutcome.failure,
            SyncAttemptOutcome.failure,
          ],
        ),
        delay: (_) async {},
      );

      await expectLater(
        service.sync(_activity()),
        throwsA(
          isA<SyncException>().having((error) => error.attempts, 'attempts', 3),
        ),
      );
    });

    test('requires an idempotency key', () async {
      final activity = DrillingActivity(
        date: '11 December 2026',
        holeId: 'DH-SYNC',
        status: 'Complete',
        syncStatus: 'submitted',
        syncState: 'pending_sync',
        createdAt: '2026-12-11T10:00:00.000Z',
      );

      await expectLater(
        SyncService(delay: (_) async {}).sync(activity),
        throwsArgumentError,
      );
    });
  });
}
