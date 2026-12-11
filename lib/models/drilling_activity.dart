class DrillingActivity {
  final int? id;
  final String date;
  final String holeId;
  final double? accelX;
  final double? accelY;
  final double? accelZ;
  final double? gyroX;
  final double? gyroY;
  final double? gyroZ;
  final String? imagePath;
  final String status; // 'Complete' | 'Not Complete'
  final String syncStatus; // 'draft' | 'submitted'
  final String syncState;
  final String createdAt;
  final String? submittedAt;
  final String? notes;
  final String? lastSyncAttempt;
  final String? syncError;
  final int retryCount;
  final String? idempotencyKey;

  DrillingActivity({
    this.id,
    required this.date,
    required this.holeId,
    this.accelX,
    this.accelY,
    this.accelZ,
    this.gyroX,
    this.gyroY,
    this.gyroZ,
    this.imagePath,
    required this.status,
    required this.syncStatus,
    String? syncState,
    required this.createdAt,
    this.submittedAt,
    this.notes,
    this.lastSyncAttempt,
    this.syncError,
    this.retryCount = 0,
    this.idempotencyKey,
  }) : syncState =
           syncState ??
           (syncStatus == 'submitted' ? 'synced' : 'not_applicable');

  DrillingActivity copyWith({
    int? id,
    String? date,
    String? holeId,
    double? accelX,
    double? accelY,
    double? accelZ,
    double? gyroX,
    double? gyroY,
    double? gyroZ,
    String? imagePath,
    String? status,
    String? syncStatus,
    String? syncState,
    String? createdAt,
    String? submittedAt,
    String? notes,
    String? lastSyncAttempt,
    String? syncError,
    int? retryCount,
    String? idempotencyKey,
  }) {
    return DrillingActivity(
      id: id ?? this.id,
      date: date ?? this.date,
      holeId: holeId ?? this.holeId,
      accelX: accelX ?? this.accelX,
      accelY: accelY ?? this.accelY,
      accelZ: accelZ ?? this.accelZ,
      gyroX: gyroX ?? this.gyroX,
      gyroY: gyroY ?? this.gyroY,
      gyroZ: gyroZ ?? this.gyroZ,
      imagePath: imagePath ?? this.imagePath,
      status: status ?? this.status,
      syncStatus: syncStatus ?? this.syncStatus,
      syncState: syncState ?? this.syncState,
      createdAt: createdAt ?? this.createdAt,
      submittedAt: submittedAt ?? this.submittedAt,
      notes: notes ?? this.notes,
      lastSyncAttempt: lastSyncAttempt ?? this.lastSyncAttempt,
      syncError: syncError ?? this.syncError,
      retryCount: retryCount ?? this.retryCount,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'hole_id': holeId,
      'accel_x': accelX,
      'accel_y': accelY,
      'accel_z': accelZ,
      'gyro_x': gyroX,
      'gyro_y': gyroY,
      'gyro_z': gyroZ,
      'image_path': imagePath,
      'status': status,
      'sync_status': syncStatus,
      'sync_state': syncState,
      'created_at': createdAt,
      'submitted_at': submittedAt,
      'notes': notes,
      'last_sync_attempt': lastSyncAttempt,
      'sync_error': syncError,
      'retry_count': retryCount,
      'idempotency_key': idempotencyKey,
    };
  }

  factory DrillingActivity.fromMap(Map<String, dynamic> map) {
    final syncStatus = map['sync_status'] as String;
    return DrillingActivity(
      id: map['id'] as int?,
      date: map['date'] as String,
      holeId: map['hole_id'] as String,
      accelX: (map['accel_x'] as num?)?.toDouble(),
      accelY: (map['accel_y'] as num?)?.toDouble(),
      accelZ: (map['accel_z'] as num?)?.toDouble(),
      gyroX: (map['gyro_x'] as num?)?.toDouble(),
      gyroY: (map['gyro_y'] as num?)?.toDouble(),
      gyroZ: (map['gyro_z'] as num?)?.toDouble(),
      imagePath: map['image_path'] as String?,
      status: map['status'] as String,
      syncStatus: syncStatus,
      syncState:
          map['sync_state'] as String? ??
          (syncStatus == 'submitted' ? 'synced' : 'not_applicable'),
      createdAt: map['created_at'] as String,
      submittedAt: map['submitted_at'] as String?,
      notes: map['notes'] as String?,
      lastSyncAttempt: map['last_sync_attempt'] as String?,
      syncError: map['sync_error'] as String?,
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      idempotencyKey: map['idempotency_key'] as String?,
    );
  }
}
