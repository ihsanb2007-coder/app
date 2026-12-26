import 'dart:convert';

enum SyncEntityType { focusSession, task, moodEntry, restrictionRule }

enum SyncOperation { upsert, delete }

class SyncQueueItem {
  const SyncQueueItem({
    required this.idempotencyKey,
    required this.entityType,
    required this.operation,
    required this.payload,
    required this.clientTimestampUtc,
    this.retryCount = 0,
  });

  final String idempotencyKey;
  final SyncEntityType entityType;
  final SyncOperation operation;
  final Map<String, dynamic> payload;
  final DateTime clientTimestampUtc;
  final int retryCount;

  SyncQueueItem incrementRetry() => SyncQueueItem(
    idempotencyKey: idempotencyKey,
    entityType: entityType,
    operation: operation,
    payload: payload,
    clientTimestampUtc: clientTimestampUtc,
    retryCount: retryCount + 1,
  );

  Map<String, dynamic> toJson() => {
    'idempotencyKey': idempotencyKey,
    'entityType': entityType.name,
    'operation': operation.name,
    'payload': payload,
    'clientTimestampUtc': clientTimestampUtc.toIso8601String(),
    'retryCount': retryCount,
  };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      idempotencyKey: json['idempotencyKey'] as String,
      entityType: SyncEntityType.values.byName(json['entityType'] as String),
      operation: SyncOperation.values.byName(json['operation'] as String),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      clientTimestampUtc: DateTime.parse(json['clientTimestampUtc'] as String)
          .toUtc(),
      retryCount: (json['retryCount'] as int?) ?? 0,
    );
  }
}

/// Offline-first synchronization queue with idempotency deduplication,
/// bounded retry limits, and timestamp-based conflict resolution.
class SyncQueueService {
  static const int maxRetries = 5;
  final List<SyncQueueItem> _queue = [];

  List<SyncQueueItem> get pendingItems => List.unmodifiable(_queue);

  /// Enqueues an operation, deduplicating by [idempotencyKey] so concurrent
  /// or repeated offline edits collapse into the latest state.
  void enqueue(SyncQueueItem item) {
    final idx = _queue.indexWhere(
      (e) => e.idempotencyKey == item.idempotencyKey,
    );
    if (idx >= 0) {
      _queue[idx] = item;
    } else {
      _queue.add(item);
    }
  }

  /// Resolves a conflict between a local record and a server record using
  /// server-authoritative UTC timestamps for shared state.
  static Map<String, dynamic> resolveConflict({
    required Map<String, dynamic> localRecord,
    required Map<String, dynamic> serverRecord,
    required DateTime localUpdatedUtc,
    required DateTime serverUpdatedUtc,
  }) {
    if (!serverUpdatedUtc.isBefore(localUpdatedUtc)) {
      return serverRecord;
    }
    return localRecord;
  }

  /// Flushes pending items using the provided [dispatcher]. Failed items
  /// increment their retry count up to [maxRetries].
  Future<({int flushed, int remaining})> flush(
    Future<bool> Function(SyncQueueItem item) dispatcher,
  ) async {
    int flushed = 0;
    final nextQueue = <SyncQueueItem>[];

    for (final item in _queue) {
      if (item.retryCount >= maxRetries) {
        nextQueue.add(item);
        continue;
      }
      final ok = await dispatcher(item);
      if (ok) {
        flushed++;
      } else {
        nextQueue.add(item.incrementRetry());
      }
    }

    _queue
      ..clear()
      ..addAll(nextQueue);
    return (flushed: flushed, remaining: _queue.length);
  }

  String serialize() => jsonEncode(_queue.map((e) => e.toJson()).toList());

  void restore(String rawJson) {
    final list = jsonDecode(rawJson) as List;
    _queue
      ..clear()
      ..addAll(list.cast<Map<String, dynamic>>().map(SyncQueueItem.fromJson));
  }
}
