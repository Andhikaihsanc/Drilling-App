import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/services/cache_service.dart';
import 'package:test_app/services/database_helper.dart';
import 'package:test_app/services/sync_service.dart';

import '../helpers/test_helpers.dart';

List<String> _holeIds(List<DrillingActivity> activities) =>
    activities.map((activity) => activity.holeId).toList();

class _FakeDatabaseHelper extends DatabaseHelper {
  _FakeDatabaseHelper({
    List<DrillingActivity>? drafts,
    List<DrillingActivity>? submitted,
  }) : drafts = drafts ?? <DrillingActivity>[],
       submitted = submitted ?? <DrillingActivity>[],
       super();

  final List<DrillingActivity> drafts;
  final List<DrillingActivity> submitted;
  final List<Map<String, Object?>> syncUpdates = <Map<String, Object?>>[];

  @override
  Future<List<DrillingActivity>> getActivitiesBySyncStatus(
    String syncStatus,
  ) async => syncStatus == 'draft' ? drafts : submitted;

  @override
  Future<int> updateSyncMetadata({
    required int id,
    required String syncState,
    required String? lastSyncAttempt,
    required String? syncError,
    required int retryCount,
    String? idempotencyKey,
  }) async {
    syncUpdates.add({
      'id': id,
      'syncState': syncState,
      'lastSyncAttempt': lastSyncAttempt,
      'syncError': syncError,
      'retryCount': retryCount,
      'idempotencyKey': idempotencyKey,
    });
    final target = [...drafts, ...submitted];
    final index = target.indexWhere((activity) => activity.id == id);
    if (index < 0) return 0;
    final existing = target[index];
    final updated = existing.copyWith(
      syncState: syncState,
      lastSyncAttempt: lastSyncAttempt,
      syncError: syncError,
      retryCount: retryCount,
      idempotencyKey: idempotencyKey,
    );
    final list = existing.syncStatus == 'draft' ? drafts : submitted;
    list[list.indexWhere((activity) => activity.id == id)] = updated;
    return 1;
  }
}

void main() {
  group('DrillingProvider filters', () {
    late FakeDrillingProvider provider;

    setUp(() {
      provider = FakeDrillingProvider(
        drafts: [
          buildActivity(
            id: 1,
            holeId: 'DH-001A',
            status: 'Complete',
            date: '11 December 2026',
          ),
          buildActivity(
            id: 2,
            holeId: 'DH-002B',
            status: 'Not Complete',
            date: '10 December 2026',
          ),
          buildActivity(
            id: 3,
            holeId: 'XX-100',
            status: 'Complete',
            date: '2026-12-09',
          ),
        ],
        submitted: [
          buildActivity(
            id: 4,
            holeId: 'DH-001A',
            syncStatus: 'submitted',
            status: 'Complete',
            date: '12 December 2026',
          ),
        ],
      );
    });

    test('returns everything when no filters are active', () {
      expect(provider.filteredDraftActivities, hasLength(3));
      expect(provider.filteredSubmittedActivities, hasLength(1));
      expect(provider.filteredActivities, hasLength(4));
      expect(provider.hasActiveFilters, isFalse);
      expect(provider.hasDateFilter, isFalse);
    });

    test('searches hole IDs case-insensitively and partially', () {
      provider.setSearchQuery('  dh-00  ');

      expect(_holeIds(provider.filteredDraftActivities), [
        'DH-001A',
        'DH-002B',
      ]);
      expect(provider.searchQuery, 'dh-00');
      expect(provider.hasActiveFilters, isTrue);
    });

    test('filters by status', () {
      provider.setStatusFilter('Complete');

      expect(_holeIds(provider.filteredDraftActivities), ['DH-001A', 'XX-100']);
      expect(_holeIds(provider.filteredSubmittedActivities), ['DH-001A']);

      provider.setStatusFilter(null);
      expect(provider.filteredDraftActivities, hasLength(3));
    });

    test('filters by an inclusive date range across formats', () {
      provider.setDateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 11));

      expect(_holeIds(provider.filteredDraftActivities), [
        'DH-001A',
        'DH-002B',
      ]);
      expect(provider.filteredSubmittedActivities, isEmpty);
      expect(provider.hasDateFilter, isTrue);
    });

    test('swaps reversed date ranges and normalizes to day boundaries', () {
      provider.setDateRange(
        DateTime(2026, 12, 11, 18, 30),
        DateTime(2026, 12, 10, 1, 15),
      );

      expect(provider.startDate, DateTime(2026, 12, 10));
      expect(provider.endDate, DateTime(2026, 12, 11));
      expect(_holeIds(provider.filteredDraftActivities), [
        'DH-001A',
        'DH-002B',
      ]);
    });

    test('filters combined activities by sync status', () {
      provider.setSyncStatusFilter('submitted');

      expect(_holeIds(provider.filteredActivities), ['DH-001A']);
      expect(provider.filteredDraftActivities, hasLength(3));

      provider.setSyncStatusFilter(null);
      expect(provider.filteredActivities, hasLength(4));
    });

    test('combines search, status, and date filters', () {
      provider.setSearchQuery('DH');
      provider.setStatusFilter('Not Complete');
      provider.setDateRange(DateTime(2026, 12, 10), DateTime(2026, 12, 11));

      expect(_holeIds(provider.filteredDraftActivities), ['DH-002B']);
    });

    test('clearFilters resets query, status, and date but not sync status', () {
      provider.setSearchQuery('DH');
      provider.setStatusFilter('Complete');
      provider.setDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 31));
      provider.setSyncStatusFilter('submitted');

      provider.clearFilters();

      expect(provider.searchQuery, isEmpty);
      expect(provider.statusFilter, isNull);
      expect(provider.hasDateFilter, isFalse);
      expect(provider.hasActiveFilters, isFalse);
      expect(provider.syncStatusFilter, 'submitted');
      expect(provider.filteredDraftActivities, hasLength(3));
    });
  });

  group('DrillingProvider draft validation', () {
    test('rejects a draft save when Hole ID is blank', () async {
      final provider = DrillingProvider();

      await expectLater(
        provider.saveActivity(
          date: '11 December 2026',
          holeId: '   ',
          status: 'Not Complete',
          syncStatus: 'draft',
        ),
        throwsArgumentError,
      );
    });

    test('rejects a draft update when Hole ID is blank', () async {
      final provider = DrillingProvider();

      await expectLater(
        provider.updateActivity(
          id: 1,
          createdAt: '2026-12-11T10:00:00.000',
          date: '11 December 2026',
          holeId: '',
          status: 'Not Complete',
          syncStatus: 'draft',
        ),
        throwsArgumentError,
      );
    });
  });

  test(
    'syncNow processes pending submitted records and skips synced records',
    () async {
      final cacheDirectory = await Directory.systemTemp.createTemp(
        'sync_provider_',
      );
      addTearDown(() async {
        if (await cacheDirectory.exists()) {
          await cacheDirectory.delete(recursive: true);
        }
      });
      final pending = buildActivity(
        id: 11,
        syncStatus: 'submitted',
        syncState: 'pending_sync',
        idempotencyKey: 'activity-pending',
      );
      final synced = buildActivity(
        id: 12,
        syncStatus: 'submitted',
        syncState: 'synced',
        idempotencyKey: 'activity-synced',
      );
      final database = _FakeDatabaseHelper(submitted: [pending, synced]);
      final provider = DrillingProvider(
        dbHelper: database,
        cacheService: CacheService(directory: cacheDirectory),
        syncService: SyncService(delay: (_) async {}),
      );

      await provider.loadAllActivities();
      final result = await provider.syncNow();

      expect(result.attempted, 1);
      expect(result.succeeded, 1);
      expect(result.failed, 0);
      expect(database.syncUpdates, hasLength(2));
      expect(database.syncUpdates[0]['idempotencyKey'], 'activity-pending');
      expect(database.syncUpdates[1]['syncState'], 'synced');
      expect(provider.pendingSyncCount, 0);
      expect(provider.failedSyncCount, 0);
      expect(provider.submittedActivities.first.syncState, 'synced');
      expect(provider.submittedActivities.first.retryCount, 1);
    },
  );

  test(
    'manual cache cleanup preserves loaded draft image references',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'provider_cache_',
      );
      addTearDown(() async {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      });
      final active = await File('${directory.path}/drilling_active.jpg')
          .writeAsBytes([1, 2]);
      final orphan = await File('${directory.path}/drilling_orphan.jpg')
          .writeAsBytes([3, 4, 5]);
      final provider = FakeDrillingProvider(
        drafts: [buildActivity(imagePath: active.path)],
        cacheService: CacheService(directory: directory),
        cacheReadyOverride: true,
      );

      final result = await provider.clearUnusedCache();

      expect(result.deletedFileCount, 1);
      expect(result.deletedBytes, 3);
      expect(await active.exists(), isTrue);
      expect(await orphan.exists(), isFalse);
      expect(provider.cacheSummary.totalBytes, 2);
      expect(provider.isCleaningCache, isFalse);
    },
  );
}
