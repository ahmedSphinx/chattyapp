import 'package:flutter_test/flutter_test.dart';
import 'package:chattyapp/core/services/offline_queue_manager.dart';

void main() {
  group('OfflineQueueItem', () {
    test('should calculate backoff delay correctly', () {
      final item = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {'text': 'Hello'},
        createdAt: DateTime.now(),
        retryCount: 0,
      );

      expect(item.backoffDelay, equals(const Duration(seconds: 1)));

      final item2 = item.copyWith(retryCount: 3);
      expect(item2.backoffDelay, equals(const Duration(seconds: 8)));

      final item3 = item.copyWith(retryCount: 10);
      expect(item3.backoffDelay, equals(const Duration(seconds: 300))); // Capped at 5 min
    });

    test('should check if max retries exceeded', () {
      final item = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {},
        createdAt: DateTime.now(),
        retryCount: 4,
      );

      expect(item.maxRetriesExceeded, isFalse);

      final item2 = item.copyWith(retryCount: 5);
      expect(item2.maxRetriesExceeded, isTrue);
    });

    test('should check if can retry now', () {
      final item = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {},
        createdAt: DateTime.now(),
        retryCount: 0,
        lastRetryAt: null,
      );

      expect(item.canRetryNow, isTrue);

      final itemWithRecentRetry = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {},
        createdAt: DateTime.now(),
        retryCount: 1,
        lastRetryAt: DateTime.now(), // Just retried
      );

      expect(itemWithRecentRetry.canRetryNow, isFalse);
    });

    test('should serialize to and from map', () {
      final item = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {'text': 'Hello', 'type': 'text'},
        createdAt: DateTime(2024, 1, 1, 12, 0),
        retryCount: 2,
        priority: 5,
      );

      final map = item.toMap();
      final restored = OfflineQueueItem.fromMap(map);

      expect(restored.id, equals(item.id));
      expect(restored.operationType, equals(item.operationType));
      expect(restored.messageId, equals(item.messageId));
      expect(restored.chatId, equals(item.chatId));
      expect(restored.payload['text'], equals('Hello'));
      expect(restored.retryCount, equals(2));
      expect(restored.priority, equals(5));
    });

    test('should handle copyWith correctly', () {
      final item = OfflineQueueItem(
        id: 'test-id',
        operationType: OfflineOperationType.sendMessage,
        messageId: 'msg-1',
        chatId: 'chat-1',
        payload: {},
        createdAt: DateTime.now(),
        retryCount: 0,
        priority: 1,
      );

      final updated = item.copyWith(retryCount: 3, priority: 5);

      expect(updated.retryCount, equals(3));
      expect(updated.priority, equals(5));
      expect(updated.id, equals(item.id)); // Unchanged
      expect(updated.messageId, equals(item.messageId)); // Unchanged
    });
  });

  group('OfflineOperationType', () {
    test('should have all expected operation types', () {
      expect(OfflineOperationType.values.length, equals(7));
      expect(OfflineOperationType.values, contains(OfflineOperationType.sendMessage));
      expect(OfflineOperationType.values, contains(OfflineOperationType.sendMediaMessage));
      expect(OfflineOperationType.values, contains(OfflineOperationType.editMessage));
      expect(OfflineOperationType.values, contains(OfflineOperationType.deleteMessage));
      expect(OfflineOperationType.values, contains(OfflineOperationType.reactToMessage));
      expect(OfflineOperationType.values, contains(OfflineOperationType.markAsRead));
      expect(OfflineOperationType.values, contains(OfflineOperationType.markAsDelivered));
    });
  });
}
