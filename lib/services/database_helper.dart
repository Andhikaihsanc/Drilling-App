import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/drilling_activity.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper();

  DatabaseHelper._init();

  static const String tableName = 'drilling_activities';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('drilling_app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        hole_id TEXT NOT NULL,
        accel_x REAL,
        accel_y REAL,
        accel_z REAL,
        gyro_x REAL,
        gyro_y REAL,
        gyro_z REAL,
        image_path TEXT,
        status TEXT NOT NULL,
        sync_status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        submitted_at TEXT,
        notes TEXT,
        sync_state TEXT NOT NULL DEFAULT 'not_applicable',
        last_sync_attempt TEXT,
        sync_error TEXT,
        retry_count INTEGER NOT NULL DEFAULT 0,
        idempotency_key TEXT
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_drilling_idempotency_key '
      'ON $tableName (idempotency_key) WHERE idempotency_key IS NOT NULL',
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN submitted_at TEXT');
      await db.execute('ALTER TABLE $tableName ADD COLUMN notes TEXT');
    }
    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE $tableName ADD COLUMN sync_state TEXT "
        "NOT NULL DEFAULT 'not_applicable'",
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN last_sync_attempt TEXT',
      );
      await db.execute('ALTER TABLE $tableName ADD COLUMN sync_error TEXT');
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN retry_count INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN idempotency_key TEXT',
      );
      await db.execute(
        "UPDATE $tableName SET sync_state = 'synced' "
        "WHERE sync_status = 'submitted'",
      );
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_drilling_idempotency_key '
        'ON $tableName (idempotency_key) WHERE idempotency_key IS NOT NULL',
      );
    }
  }

  Future<int> insertActivity(DrillingActivity activity) async {
    final db = await database;
    return await db.insert(tableName, activity.toMap());
  }

  Future<List<DrillingActivity>> getActivitiesBySyncStatus(
    String syncStatus,
  ) async {
    final db = await database;
    final maps = await db.query(
      tableName,
      where: 'sync_status = ?',
      whereArgs: [syncStatus],
      orderBy: 'id DESC',
    );
    return maps.map((map) => DrillingActivity.fromMap(map)).toList();
  }

  Future<int> updateActivity(DrillingActivity activity) async {
    final db = await database;
    return await db.update(
      tableName,
      activity.toMap(),
      where: 'id = ?',
      whereArgs: [activity.id],
    );
  }

  Future<int> updateSyncMetadata({
    required int id,
    required String syncState,
    required String? lastSyncAttempt,
    required String? syncError,
    required int retryCount,
    String? idempotencyKey,
  }) async {
    final db = await database;
    final values = <String, Object?>{
      'sync_state': syncState,
      'last_sync_attempt': lastSyncAttempt,
      'sync_error': syncError,
      'retry_count': retryCount,
    };
    if (idempotencyKey != null) {
      values['idempotency_key'] = idempotencyKey;
    }
    return db.update(tableName, values, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteActivity(int id) async {
    final db = await database;
    return await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteDraft(int id) async {
    final db = await database;
    return db.delete(
      tableName,
      where: 'id = ? AND sync_status = ?',
      whereArgs: [id, 'draft'],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
