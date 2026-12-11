import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/drilling_activity.dart';
import '../services/cache_service.dart';
import '../services/database_helper.dart';
import '../services/media_service.dart';
import '../services/sensor_service.dart';
import '../services/sync_service.dart';

class SyncBatchResult {
  final int attempted;
  final int succeeded;
  final int failed;

  const SyncBatchResult({
    required this.attempted,
    required this.succeeded,
    required this.failed,
  });
}

class DrillingProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper;
  final SensorService _sensorService = SensorService();
  final MediaService _mediaService = MediaService();
  final CacheService _cacheService;
  final SyncService _syncService;

  List<DrillingActivity> _draftActivities = [];
  List<DrillingActivity> _submittedActivities = [];
  bool _isLoading = false;
  bool _isCleaningCache = false;
  bool _hasLoadedActivities = false;
  bool _isSyncing = false;
  CacheSummary _cacheSummary = const CacheSummary.empty();
  static int _idempotencySequence = 0;

  DrillingProvider({
    DatabaseHelper? dbHelper,
    CacheService? cacheService,
    SyncService? syncService,
  }) : _dbHelper = dbHelper ?? DatabaseHelper.instance,
       _cacheService = cacheService ?? CacheService(),
       _syncService = syncService ?? SyncService();

  String _searchQuery = '';
  String? _statusFilter;
  DateTime? _startDate;
  DateTime? _endDate;
  String? _syncStatusFilter;

  List<DrillingActivity> get draftActivities => _draftActivities;
  List<DrillingActivity> get submittedActivities => _submittedActivities;
  bool get isLoading => _isLoading;
  bool get isCleaningCache => _isCleaningCache;
  bool get isCacheReady => _hasLoadedActivities;
  bool get isSyncing => _isSyncing;
  CacheSummary get cacheSummary => _cacheSummary;
  int get pendingSyncCount => submittedActivities
      .where((activity) => activity.syncState == 'pending_sync')
      .length;
  int get failedSyncCount => submittedActivities
      .where((activity) => activity.syncState == 'failed')
      .length;

  String get searchQuery => _searchQuery;
  String? get statusFilter => _statusFilter;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String? get syncStatusFilter => _syncStatusFilter;
  bool get hasDateFilter => _startDate != null || _endDate != null;
  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty || _statusFilter != null || hasDateFilter;

  List<DrillingActivity> get filteredDraftActivities =>
      draftActivities.where(_matchesFilters).toList();

  List<DrillingActivity> get filteredSubmittedActivities =>
      submittedActivities.where(_matchesFilters).toList();

  List<DrillingActivity> get filteredActivities {
    final syncStatus = _syncStatusFilter;
    return [...draftActivities, ...submittedActivities].where((activity) {
      if (syncStatus != null && activity.syncStatus != syncStatus) {
        return false;
      }
      return _matchesFilters(activity);
    }).toList();
  }

  void setSearchQuery(String query) {
    final normalized = query.trim();
    if (_searchQuery == normalized) return;
    _searchQuery = normalized;
    notifyListeners();
  }

  void setStatusFilter(String? status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    notifyListeners();
  }

  void setDateRange(DateTime? start, DateTime? end) {
    var normalizedStart = _normalizeDate(start);
    var normalizedEnd = _normalizeDate(end);
    if (normalizedStart != null &&
        normalizedEnd != null &&
        normalizedStart.isAfter(normalizedEnd)) {
      final swap = normalizedStart;
      normalizedStart = normalizedEnd;
      normalizedEnd = swap;
    }
    if (_isSameDate(_startDate, normalizedStart) &&
        _isSameDate(_endDate, normalizedEnd)) {
      return;
    }
    _startDate = normalizedStart;
    _endDate = normalizedEnd;
    notifyListeners();
  }

  void setSyncStatusFilter(String? status) {
    if (_syncStatusFilter == status) return;
    _syncStatusFilter = status;
    notifyListeners();
  }

  void clearFilters() {
    if (!hasActiveFilters) return;
    _searchQuery = '';
    _statusFilter = null;
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  bool _matchesFilters(DrillingActivity activity) {
    if (_searchQuery.isNotEmpty &&
        !activity.holeId.toLowerCase().contains(_searchQuery.toLowerCase())) {
      return false;
    }

    if (_statusFilter != null && activity.status != _statusFilter) {
      return false;
    }

    if (hasDateFilter) {
      final activityDate = _parseActivityDate(activity.date);
      if (activityDate == null) return false;
      if (_startDate != null && activityDate.isBefore(_startDate!)) {
        return false;
      }
      if (_endDate != null && activityDate.isAfter(_endDate!)) {
        return false;
      }
    }

    return true;
  }

  DateTime? _parseActivityDate(String value) {
    final iso = DateTime.tryParse(value);
    if (iso != null) return _normalizeDate(iso);

    for (final pattern in ['dd MMMM yyyy', 'dd MMM yyyy']) {
      try {
        return _normalizeDate(DateFormat(pattern).parseStrict(value.trim()));
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  DateTime? _normalizeDate(DateTime? value) {
    if (value == null) return null;
    return DateTime(value.year, value.month, value.day);
  }

  bool _isSameDate(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> loadAllActivities() async {
    _isLoading = true;
    notifyListeners();

    try {
      final drafts = await _dbHelper.getActivitiesBySyncStatus('draft');
      final submitted = await _dbHelper.getActivitiesBySyncStatus('submitted');

      _draftActivities = drafts;
      _submittedActivities = submitted;
      _hasLoadedActivities = true;
      await _refreshCacheSummary();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CacheCleanupResult> clearUnusedCache() async {
    if (!isCacheReady) {
      throw StateError('Activities must be loaded before cleaning the cache.');
    }
    if (_isCleaningCache) {
      throw StateError('Cache cleanup is already in progress.');
    }

    _isCleaningCache = true;
    notifyListeners();
    try {
      final result = await _cacheService.clearUnused(_referencedImagePaths);
      _cacheSummary = result.summary;
      return result;
    } finally {
      _isCleaningCache = false;
      notifyListeners();
    }
  }

  Future<SyncBatchResult> syncNow() async {
    if (_isSyncing) {
      throw StateError('Synchronization is already in progress.');
    }

    final queue = submittedActivities
        .where(
          (activity) =>
              activity.syncState == 'pending_sync' ||
              activity.syncState == 'failed',
        )
        .toList();
    if (queue.isEmpty) {
      return const SyncBatchResult(attempted: 0, succeeded: 0, failed: 0);
    }

    _isSyncing = true;
    notifyListeners();
    var succeeded = 0;
    var failed = 0;
    try {
      for (final activity in queue) {
        final id = activity.id;
        if (id == null) {
          failed++;
          continue;
        }

        final key = activity.idempotencyKey ?? _newIdempotencyKey();
        final attemptTime = DateTime.now().toIso8601String();
        await _dbHelper.updateSyncMetadata(
          id: id,
          syncState: 'pending_sync',
          lastSyncAttempt: attemptTime,
          syncError: null,
          retryCount: activity.retryCount,
          idempotencyKey: key,
        );

        final queuedActivity = activity.copyWith(
          syncState: 'pending_sync',
          idempotencyKey: key,
        );
        try {
          final result = await _syncService.sync(queuedActivity);
          await _dbHelper.updateSyncMetadata(
            id: id,
            syncState: 'synced',
            lastSyncAttempt: DateTime.now().toIso8601String(),
            syncError: null,
            retryCount: activity.retryCount + result.attempts,
            idempotencyKey: key,
          );
          succeeded++;
        } catch (error) {
          final attempts = error is SyncException ? error.attempts : 1;
          await _dbHelper.updateSyncMetadata(
            id: id,
            syncState: 'failed',
            lastSyncAttempt: DateTime.now().toIso8601String(),
            syncError: error.toString(),
            retryCount: activity.retryCount + attempts,
            idempotencyKey: key,
          );
          failed++;
        }
      }

      await loadAllActivities();
      return SyncBatchResult(
        attempted: queue.length,
        succeeded: succeeded,
        failed: failed,
      );
    } finally {
      _isSyncing = false;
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
    _validateDraftHoleId(holeId: holeId, syncStatus: syncStatus);
    final now = DateTime.now().toIso8601String();
    final isSubmitted = syncStatus == 'submitted';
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
      syncState: isSubmitted ? 'pending_sync' : 'not_applicable',
      createdAt: now,
      submittedAt: isSubmitted ? now : null,
      notes: _normalizeNotes(notes),
      idempotencyKey: isSubmitted ? _newIdempotencyKey() : null,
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
    _validateDraftHoleId(holeId: holeId, syncStatus: syncStatus);
    final now = DateTime.now().toIso8601String();
    final isSubmitted = syncStatus == 'submitted';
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
      syncState: isSubmitted ? 'pending_sync' : 'not_applicable',
      createdAt: createdAt,
      submittedAt: isSubmitted ? (submittedAt ?? now) : null,
      notes: _normalizeNotes(notes),
      idempotencyKey: isSubmitted ? _newIdempotencyKey() : null,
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

  Set<String> get _referencedImagePaths =>
      {...draftActivities, ...submittedActivities}
          .map((activity) => activity.imagePath)
          .whereType<String>()
          .where((path) => path.trim().isNotEmpty)
          .toSet();

  String _newIdempotencyKey() {
    _idempotencySequence++;
    return 'activity-${DateTime.now().microsecondsSinceEpoch}-'
        '$_idempotencySequence';
  }

  Future<void> _refreshCacheSummary() async {
    try {
      final result = await _cacheService.clearUnused(_referencedImagePaths);
      _cacheSummary = result.summary;
    } catch (_) {
      // Cache maintenance must not prevent activities from loading.
      try {
        _cacheSummary = await _cacheService.scan();
      } catch (_) {
        // Keep the last known summary when the storage directory is unavailable.
      }
    }
  }

  void _validateDraftHoleId({
    required String holeId,
    required String syncStatus,
  }) {
    if (syncStatus == 'draft' && holeId.trim().isEmpty) {
      throw ArgumentError.value(
        holeId,
        'holeId',
        'Hole ID is required to save a draft.',
      );
    }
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
