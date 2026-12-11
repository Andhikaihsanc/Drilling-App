import '../models/drilling_activity.dart';

enum SyncAttemptOutcome { success, failure, timeout }

class SyncSimulationConfig {
  final Duration latency;
  final Duration initialBackoff;
  final int maxAttempts;
  final List<SyncAttemptOutcome> outcomes;

  const SyncSimulationConfig({
    this.latency = const Duration(milliseconds: 300),
    this.initialBackoff = const Duration(seconds: 1),
    this.maxAttempts = 3,
    this.outcomes = const [SyncAttemptOutcome.success],
  }) : assert(maxAttempts > 0);
}

class SyncResult {
  final String idempotencyKey;
  final int attempts;

  const SyncResult({required this.idempotencyKey, required this.attempts});
}

class SyncException implements Exception {
  final SyncAttemptOutcome outcome;
  final int attempts;

  const SyncException({required this.outcome, required this.attempts});

  @override
  String toString() =>
      'Sync ${outcome.name} after $attempts attempt${attempts == 1 ? '' : 's'}.';
}

typedef SyncDelay = Future<void> Function(Duration duration);
typedef SyncAttemptListener = void Function(
  DrillingActivity activity,
  String idempotencyKey,
  int attempt,
);

class SyncService {
  final SyncSimulationConfig config;
  final SyncDelay _delay;
  final SyncAttemptListener? onAttempt;

  SyncService({
    this.config = const SyncSimulationConfig(),
    SyncDelay? delay,
    this.onAttempt,
  }) : _delay = delay ?? _defaultDelay;

  Future<SyncResult> sync(DrillingActivity activity) async {
    final key = activity.idempotencyKey?.trim();
    if (key == null || key.isEmpty) {
      throw ArgumentError.value(
        activity.idempotencyKey,
        'idempotencyKey',
        'An idempotency key is required for synchronization.',
      );
    }

    for (var attempt = 1; attempt <= config.maxAttempts; attempt++) {
      await _delay(config.latency);
      onAttempt?.call(activity, key, attempt);

      final outcome = _outcomeForAttempt(attempt);
      if (outcome == SyncAttemptOutcome.success) {
        return SyncResult(idempotencyKey: key, attempts: attempt);
      }

      if (attempt == config.maxAttempts) {
        throw SyncException(outcome: outcome, attempts: attempt);
      }
      await _delay(_backoffForAttempt(attempt));
    }

    throw StateError('Synchronization ended without an attempt result.');
  }

  SyncAttemptOutcome _outcomeForAttempt(int attempt) {
    if (config.outcomes.isEmpty) return SyncAttemptOutcome.success;
    final index = attempt - 1 < config.outcomes.length
        ? attempt - 1
        : config.outcomes.length - 1;
    return config.outcomes[index];
  }

  Duration _backoffForAttempt(int attempt) {
    final multiplier = 1 << (attempt - 1);
    return Duration(
      microseconds: config.initialBackoff.inMicroseconds * multiplier,
    );
  }

  static Future<void> _defaultDelay(Duration duration) =>
      Future<void>.delayed(duration);
}
