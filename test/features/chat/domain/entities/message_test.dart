import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chattyapp/features/chat/domain/entities/message.dart';

void main() {
  group('Message Entity', () {
    late Message testMessage;

    setUp(() {
      testMessage = Message(
        messageId: 'test-123',
        clientMessageId: 'client-123',
        senderId: 'sender-1',
        receiverId: 'receiver-1',
        text: 'Hello World',
        timestamp: Timestamp.fromDate(DateTime(2024, 1, 1, 12, 0)),
        messageType: MessageType.text,
        messageStatus: MessageStatus.pending,
        isRead: false,
        isDelivered: false,
        isSent: false,
      );
    });

    group('generateMessageId', () {
      test('should generate unique IDs', () {
        final id1 = generateMessageId();
        final id2 = generateMessageId();

        expect(id1, isNot(equals(id2)));
      });

      test('should contain timestamp prefix', () {
        final id = generateMessageId();
        final parts = id.split('_');

        expect(parts.length, equals(2));
        expect(int.tryParse(parts[0]), isNotNull);
      });

      test('should be sortable by timestamp', () {
        final id1 = generateMessageId();
        // Small delay to ensure different timestamp
        final id2 = generateMessageId();

        // IDs should be sortable as strings
        expect(id1.compareTo(id2), lessThanOrEqualTo(0));
      });
    });

    group('MessageStatus', () {
      test('should have correct status values', () {
        expect(MessageStatus.values.length, equals(6));
        expect(MessageStatus.values, contains(MessageStatus.pending));
        expect(MessageStatus.values, contains(MessageStatus.sending));
        expect(MessageStatus.values, contains(MessageStatus.sent));
        expect(MessageStatus.values, contains(MessageStatus.delivered));
        expect(MessageStatus.values, contains(MessageStatus.read));
        expect(MessageStatus.values, contains(MessageStatus.failed));
      });
    });

    group('copyWith', () {
      test('should create a copy with updated status', () {
        final updated = testMessage.copyWith(messageStatus: MessageStatus.sent);

        expect(updated.messageStatus, equals(MessageStatus.sent));
        expect(updated.messageId, equals(testMessage.messageId));
        expect(updated.text, equals(testMessage.text));
      });

      test('should preserve original values when not specified', () {
        final updated = testMessage.copyWith(text: 'New text');

        expect(updated.text, equals('New text'));
        expect(updated.senderId, equals(testMessage.senderId));
        expect(updated.receiverId, equals(testMessage.receiverId));
        expect(updated.messageType, equals(testMessage.messageType));
      });
    });

    group('Status helper methods', () {
      test('markSent should update status and timestamps', () {
        final sent = testMessage.markSent();

        expect(sent.messageStatus, equals(MessageStatus.sent));
        expect(sent.isSent, isTrue);
      });

      test('markDelivered should update status', () {
        final delivered = testMessage.markDelivered();

        expect(delivered.messageStatus, equals(MessageStatus.delivered));
        expect(delivered.isDelivered, isTrue);
        expect(delivered.deliveredAt, isNotNull);
      });

      test('markRead should update status', () {
        final read = testMessage.markRead();

        expect(read.messageStatus, equals(MessageStatus.read));
        expect(read.isRead, isTrue);
        expect(read.readAt, isNotNull);
      });

      test('markFailed should update status', () {
        final failed = testMessage.markFailed();

        expect(failed.messageStatus, equals(MessageStatus.failed));
      });
    });

    group('Retry logic', () {
      test('incrementRetry should increase retry count', () {
        final retried = testMessage.incrementRetry();

        expect(retried.retryCount, equals(1));
        expect(retried.lastRetryAt, isNotNull);
      });

      test('canRetry should return true when failed and under limit', () {
        // canRetry requires messageStatus == failed AND retryCount < 5
        final failedMessage = testMessage.copyWith(messageStatus: MessageStatus.failed);
        expect(failedMessage.canRetry, isTrue);

        final maxRetries = failedMessage.copyWith(retryCount: 5);
        expect(maxRetries.canRetry, isFalse);

        // Non-failed messages cannot be retried
        expect(testMessage.canRetry, isFalse);
      });
    });

    group('Helper getters', () {
      test('wasEdited should return true when editedAt is set', () {
        expect(testMessage.wasEdited, isFalse);

        final edited = testMessage.copyWith(editedAt: Timestamp.now());
        expect(edited.wasEdited, isTrue);
      });

      test('wasDeleted should return true when deletedAt is set', () {
        expect(testMessage.wasDeleted, isFalse);

        final deleted = testMessage.copyWith(deletedAt: Timestamp.now());
        expect(deleted.wasDeleted, isTrue);
      });

      test('isPendingUpload should check for local path without file URL', () {
        expect(testMessage.isPendingUpload, isFalse);

        final pendingUpload = testMessage.copyWith(
          localPath: '/path/to/file.jpg',
          fileUrl: null,
        );
        expect(pendingUpload.isPendingUpload, isTrue);

        final uploaded = testMessage.copyWith(
          localPath: '/path/to/file.jpg',
          fileUrl: 'https://example.com/file.jpg',
        );
        expect(uploaded.isPendingUpload, isFalse);
      });

      test('status getter should return string representation', () {
        expect(testMessage.status, equals('pending'));

        final sent = testMessage.copyWith(messageStatus: MessageStatus.sent);
        expect(sent.status, equals('sent'));
      });
    });

    group('Serialization', () {
      test('toMap should include all fields', () {
        final map = testMessage.toMap();

        expect(map['messageId'], equals('test-123'));
        expect(map['clientMessageId'], equals('client-123'));
        expect(map['senderId'], equals('sender-1'));
        expect(map['receiverId'], equals('receiver-1'));
        expect(map['text'], equals('Hello World'));
        expect(map['messageType'], equals('text'));
        expect(map['status'], equals('pending'));
      });

      test('fromMap should restore all fields', () {
        final map = {
          'messageId': 'test-456',
          'clientMessageId': 'client-456',
          'senderId': 'sender-2',
          'receiverId': 'receiver-2',
          'text': 'Test message',
          'timestamp': Timestamp.fromDate(DateTime(2024, 1, 2)),
          'messageType': 'text',
          'status': 'sent',
          'isRead': false,
          'isDelivered': true,
          'isSent': true,
          'retryCount': 2,
        };

        final message = Message.fromMap(map);

        expect(message.messageId, equals('test-456'));
        expect(message.clientMessageId, equals('client-456'));
        expect(message.senderId, equals('sender-2'));
        expect(message.messageStatus, equals(MessageStatus.sent));
        expect(message.isDelivered, isTrue);
        expect(message.retryCount, equals(2));
      });

      test('should handle null optional fields in fromMap', () {
        final map = {
          'messageId': 'test-789',
          'senderId': 'sender-3',
          'receiverId': 'receiver-3',
          'text': '',
          'timestamp': Timestamp.now(),
          'messageType': 'text',
          'status': 'pending',
          'isRead': false,
          'isDelivered': false,
          'isSent': false,
        };

        final message = Message.fromMap(map);

        // clientMessageId defaults to messageId if not provided
        expect(message.clientMessageId, equals('test-789'));
        expect(message.editedAt, isNull);
        expect(message.deletedAt, isNull);
        expect(message.fileUrl, isNull);
        expect(message.localPath, isNull);
      });
    });
  });
}
