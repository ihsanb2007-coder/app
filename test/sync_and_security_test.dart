import 'package:flutter_test/flutter_test.dart';
import 'package:focus_hq/core/services/mcp_connector_service.dart';
import 'package:focus_hq/core/services/supabase_sync_service.dart';
import 'package:focus_hq/core/services/sync_queue_service.dart';

void main() {
  group('SyncQueueService Offline & Conflict Resolution', () {
    test('deduplicates queued items by idempotencyKey', () {
      final queue = SyncQueueService();
      final t0 = DateTime.utc(2026, 12, 26, 10, 0);
      queue.enqueue(
        SyncQueueItem(
          idempotencyKey: 'task_1',
          entityType: SyncEntityType.task,
          operation: SyncOperation.upsert,
          payload: {'title': 'Draft 1'},
          clientTimestampUtc: t0,
        ),
      );
      queue.enqueue(
        SyncQueueItem(
          idempotencyKey: 'task_1',
          entityType: SyncEntityType.task,
          operation: SyncOperation.upsert,
          payload: {'title': 'Draft 2'},
          clientTimestampUtc: t0.add(const Duration(seconds: 5)),
        ),
      );

      expect(queue.pendingItems.length, 1);
      expect(queue.pendingItems.first.payload['title'], 'Draft 2');
    });

    test('resolves conflicts in favor of newer server timestamp', () {
      final localTime = DateTime.utc(2026, 12, 26, 10, 0);
      final serverTime = DateTime.utc(2026, 12, 26, 10, 5);
      final winner = SyncQueueService.resolveConflict(
        localRecord: {'status': 'local'},
        serverRecord: {'status': 'server'},
        localUpdatedUtc: localTime,
        serverUpdatedUtc: serverTime,
      );
      expect(winner['status'], 'server');
    });

    test('flushes succeeded items and increments retry on failures', () async {
      final queue = SyncQueueService();
      final t0 = DateTime.utc(2026, 12, 26, 10, 0);
      queue.enqueue(
        SyncQueueItem(
          idempotencyKey: 'ok_1',
          entityType: SyncEntityType.focusSession,
          operation: SyncOperation.upsert,
          payload: {'id': 'ok_1'},
          clientTimestampUtc: t0,
        ),
      );
      queue.enqueue(
        SyncQueueItem(
          idempotencyKey: 'fail_1',
          entityType: SyncEntityType.moodEntry,
          operation: SyncOperation.upsert,
          payload: {'id': 'fail_1'},
          clientTimestampUtc: t0,
        ),
      );

      final res = await queue.flush(
        (item) async => item.idempotencyKey == 'ok_1',
      );
      expect(res.flushed, 1);
      expect(res.remaining, 1);
      expect(queue.pendingItems.first.retryCount, 1);
    });

    test('serializes and restores queue cleanly', () {
      final queue = SyncQueueService();
      queue.enqueue(
        SyncQueueItem(
          idempotencyKey: 's_1',
          entityType: SyncEntityType.restrictionRule,
          operation: SyncOperation.upsert,
          payload: {'pkg': 'com.instagram.android'},
          clientTimestampUtc: DateTime.utc(2026, 12, 26, 12, 0),
        ),
      );

      final raw = queue.serialize();
      final restored = SyncQueueService()..restore(raw);
      expect(restored.pendingItems.length, 1);
      expect(restored.pendingItems.first.idempotencyKey, 's_1');
    });
  });

  group('Security & Input Validation', () {
    test('SupabaseSyncService has no hardcoded secrets by default', () {
      final sync = SupabaseSyncService();
      expect(sync.isConfigured, isFalse);
    });

    test('McpConnectorService rejects invalid URL schemes', () async {
      final mcp = McpConnectorService();
      final res = await mcp.testMcpEndpoint('ftp://insecure.example.com');
      expect(res.ok, isFalse);
      expect(res.message, contains('http:// or https://'));
    });
  });
}
