# Chat App Audit Fix Plan

## Priority Levels
- **P0**: Critical - Data loss, security, crashes
- **P1**: High - Race conditions, sync issues
- **P2**: Medium - UX improvements, performance
- **P3**: Low - Nice to have

---

## Phase 1: Data Model & Idempotency (P0)

### 1.1 Fix Message ID Generation
- [ ] Replace `DateTime.now().millisecondsSinceEpoch` with UUID v4
- [ ] Add `clientMessageId` for idempotency
- **Files**: `chat_screen.dart`, `chat_bloc.dart`, `message.dart`

### 1.2 Enhance Message Entity
- [ ] Add `editedAt` timestamp
- [ ] Add `deletedAt` timestamp  
- [ ] Add `deletedForEveryone` flag
- [ ] Add `deliveredAt` timestamp
- [ ] Add `readAt` timestamp
- [ ] Add `retryCount` field
- [ ] Add `clientTimestamp` for clock skew handling
- **Files**: `message.dart`, `chat_local_data_source.dart`, `local_database_service.dart`

### 1.3 Update Local Database Schema
- [ ] Add missing columns to messages table
- [ ] Add indices for performance
- [ ] Add TTL/cleanup mechanism
- **Files**: `local_database_service.dart`, `chat_local_data_source.dart`

---

## Phase 2: Offline Queue & Retry Logic (P0)

### 2.1 Create Offline Queue Manager
- [ ] Create `OfflineQueueManager` class
- [ ] Implement exponential backoff
- [ ] Add retry limits (max 5 retries)
- [ ] Add priority queue (newer messages first)
- [ ] Add deduplication using clientMessageId
- **Files**: NEW `offline_queue_manager.dart`

### 2.2 Fix Pending Message Sync
- [ ] Add batch sending for efficiency
- [ ] Add conflict resolution rules
- [ ] Preserve message order on sync
- **Files**: `chat_repository_impl.dart`

---

## Phase 3: Media Upload Improvements (P0)

### 3.1 Add Resumable Upload Support
- [ ] Track upload progress in local DB
- [ ] Store upload session ID
- [ ] Resume from last byte on reconnect
- **Files**: `chat_remote_data_source.dart`, `chat_repository_impl.dart`

### 3.2 Add File Validation
- [ ] Max file size check (100MB default)
- [ ] Format validation per message type
- [ ] Duplicate file detection via hash
- **Files**: `chat_bloc.dart`, NEW `file_validator.dart`

### 3.3 Add Temp File Cleanup
- [ ] Clean orphaned files on app start
- [ ] Clean failed upload files after 24h
- [ ] Clean successful upload local copies after 7 days
- **Files**: NEW `media_cleanup_service.dart`

---

## Phase 4: Delivery & Read Receipts (P1)

### 4.1 Fix Read Receipt Logic
- [ ] Batch mark-as-read calls
- [ ] Debounce rapid read events
- [ ] Handle offline read marking
- **Files**: `chat_screen.dart`, `chat_repository_impl.dart`

### 4.2 Add Delivery Receipts
- [ ] Update `isDelivered` when recipient receives
- [ ] Add `deliveredAt` timestamp
- [ ] Show delivery status in UI
- **Files**: `chat_remote_data_source.dart`, `chat_screen.dart`

---

## Phase 5: Edit & Delete Operations (P1)

### 5.1 Fix Edit Message
- [ ] Add `editedAt` timestamp on edit
- [ ] Sync edits to local DB
- [ ] Show "edited" indicator in UI
- [ ] Add edit history (optional)
- **Files**: `chat_remote_data_source.dart`, `chat_screen.dart`

### 5.2 Fix Delete Message
- [ ] Add "delete for me" vs "delete for everyone"
- [ ] Soft delete with `deletedAt` timestamp
- [ ] Sync deletes to local DB
- [ ] Handle delete conflicts
- **Files**: `chat_remote_data_source.dart`, `chat_repository_impl.dart`

---

## Phase 6: Reactions & Presence (P1)

### 6.1 Optimize Reactions
- [ ] Cache user details for reactions
- [ ] Batch reaction queries
- [ ] Add optimistic UI updates
- **Files**: `chat_screen.dart`, `chat_remote_data_source.dart`

### 6.2 Fix Typing Indicator
- [ ] Move typing status to chat room document
- [ ] Add throttling (max 1 update per 2s)
- [ ] Auto-clear after 5s timeout
- **Files**: `chat_remote_data_source.dart`, `chat_screen.dart`

### 6.3 Fix Presence/Online Status
- [ ] Add heartbeat mechanism
- [ ] Handle app backgrounding
- [ ] Add privacy settings
- **Files**: `auth_bloc.dart`, NEW `presence_service.dart`

---

## Phase 7: Voice Note Handling (P1)

### 7.1 Fix Recording Lifecycle
- [ ] Handle app backgrounding during recording
- [ ] Save partial recordings on interrupt
- [ ] Add recording time limit (5 min default)
- **Files**: `chat_screen.dart`

### 7.2 Add Recording Resume
- [ ] Persist recording state
- [ ] Resume after app restart
- **Files**: `chat_screen.dart`, NEW `recording_state_manager.dart`

---

## Phase 8: Cache & Storage Management (P2)

### 8.1 Add Cache TTL
- [ ] Messages older than 30 days: remove from cache
- [ ] Media files older than 7 days: remove local copy
- [ ] Keep starred messages indefinitely
- **Files**: `chat_local_data_source.dart`, NEW `cache_manager.dart`

### 8.2 Add Storage Limits
- [ ] Max cache size: 500MB default
- [ ] LRU eviction when limit reached
- [ ] User-configurable limits
- **Files**: NEW `storage_manager.dart`

---

## Phase 9: Error Handling & UX (P2)

### 9.1 Add Retry UI
- [ ] Show retry button for failed messages
- [ ] Show upload progress indicator
- [ ] Show offline indicator
- **Files**: `chat_screen.dart`

### 9.2 Add Error Recovery
- [ ] Graceful degradation on errors
- [ ] User-friendly error messages
- [ ] Automatic retry with backoff
- **Files**: `chat_bloc.dart`, `chat_screen.dart`

---

## Phase 10: Testing & Migration (P2)

### 10.1 Add Unit Tests
- [ ] Message send/receive flow
- [ ] Offline queue behavior
- [ ] Retry logic
- [ ] Deduplication
- **Files**: NEW `test/chat_bloc_test.dart`, etc.

### 10.2 Add Migration
- [ ] Database schema migration
- [ ] Backward compatibility for old messages
- **Files**: `local_database_service.dart`

---

## Implementation Order

1. **Phase 1.1-1.2**: Message ID & Entity (FIRST - foundation)
2. **Phase 1.3**: Database Schema
3. **Phase 2**: Offline Queue
4. **Phase 3**: Media Upload
5. **Phase 4**: Receipts
6. **Phase 5**: Edit/Delete
7. **Phase 6**: Reactions/Presence
8. **Phase 7**: Voice Notes
9. **Phase 8**: Cache Management
10. **Phase 9-10**: Polish & Testing

---

## Files to Create
1. `lib/core/services/offline_queue_manager.dart`
2. `lib/core/services/media_cleanup_service.dart`
3. `lib/core/services/presence_service.dart`
4. `lib/core/services/cache_manager.dart`
5. `lib/core/services/storage_manager.dart`
6. `lib/core/utils/file_validator.dart`
7. `lib/features/chat/data/models/offline_message.dart`

## Files to Modify
1. `lib/features/chat/domain/entities/message.dart`
2. `lib/features/chat/data/datasources/chat_local_data_source.dart`
3. `lib/features/chat/data/datasources/chat_remote_data_source.dart`
4. `lib/features/chat/data/repositories/chat_repository_impl.dart`
5. `lib/features/chat/presentation/bloc/chat_bloc.dart`
6. `lib/features/chat/presentation/screens/chat_screen.dart`
7. `lib/core/database/local_database_service.dart`
8. `lib/core/di/injection_container.dart`

---

## Current Progress
- [x] Audit completed
- [x] Plan created
- [x] Phase 1.1: Message ID generation fixed (generateMessageId() with UUID)
- [x] Phase 1.2: Message entity enhanced with all new fields
- [x] Phase 1.3: Database schema updated to v4 with migrations
- [x] Phase 2.1: Offline queue manager created
- [x] Phase 3.2: File validator created
- [x] Phase 3.3: Media cleanup service created
- [x] Phase 4.2: Delivery receipts added
- [x] Phase 5.1: Edit message with editedAt timestamp + "edited" indicator in UI
- [x] Phase 5.2: Delete for everyone support added with WhatsApp-style dialog
- [x] Phase 9.1: Retry UI for failed messages added
- [x] Phase 9.2: Deleted message placeholder UI added
- [x] Phase 6: Reactions optimization - ReactionCacheService with batching, debouncing, TTL cache
- [x] Phase 7: Voice note improvements - VoiceRecordingManager with time limits, amplitude, state management
- [x] Phase 8: Cache management - AppLifecycleManager wired up in main.dart
- [x] Phase 10: Unit tests for Message entity, OfflineQueueItem, VoiceRecordingManager
- [x] **CRITICAL FIX**: Message duplication issue resolved - Added deduplication check using clientMessageId, fixed ID consistency between client/server

---

## Summary of Changes Made

### New Files Created
1. `lib/core/services/offline_queue_manager.dart` - Manages offline message queue with exponential backoff, retry limits, and deduplication
2. `lib/core/services/media_cleanup_service.dart` - Handles temp file cleanup, failed upload cleanup, cache size limits
3. `lib/core/utils/file_validator.dart` - Validates file size, format, and calculates hash for deduplication
4. `lib/core/services/reaction_cache_service.dart` - Caches reactions with TTL, batches updates, debounces rapid changes
5. `lib/core/services/voice_recording_manager.dart` - Manages voice recording lifecycle with time limits, amplitude monitoring
6. `lib/core/services/app_lifecycle_manager.dart` - Coordinates cleanup/sync on app lifecycle events
7. `test/core/services/offline_queue_manager_test.dart` - Unit tests for OfflineQueueItem
8. `test/core/services/voice_recording_manager_test.dart` - Unit tests for VoiceRecordingManager
9. `test/features/chat/domain/entities/message_test.dart` - Unit tests for Message entity

### Modified Files
1. **message.dart** - Added 15+ new fields (clientMessageId, editedAt, deletedAt, deliveredAt, readAt, retryCount, uploadProgress, etc.), MessageStatus enum, helper methods
2. **local_database_service.dart** - Schema v4 with new columns, indices, offline_queue table, migration logic, cleanup methods
3. **chat_local_data_source.dart** - Updated mappers for all new fields
4. **chat_remote_data_source.dart** - Added markMessageAsDelivered, checkDuplicateMessage, soft delete support
5. **chat_repository.dart** - Added new interface methods
6. **chat_repository_impl.dart** - Implemented retry logic, delivery receipts, delete for everyone
7. **chat_bloc.dart** - Added retryFailedMessage, getFailedMessages, forEveryone delete param
8. **chat_screen.dart** - Fixed message ID generation, added retry dialog, edited indicator, deleted message placeholder, delete for everyone UI
9. **pubspec.yaml** - Added crypto package for file hashing

### Key Fixes Implemented
- **Idempotency**: Messages now have clientMessageId for deduplication on retry
- **Collision-resistant IDs**: Using UUID + timestamp instead of just timestamp
- **Offline queue**: Proper exponential backoff (2^n seconds, max 5 min)
- **Retry limits**: Max 5 retries before permanent failure
- **Edit tracking**: editedAt timestamp + "edited" indicator in UI
- **Soft delete**: Delete for everyone preserves document with deletedAt flag
- **Delivery receipts**: Proper delivered/read status with timestamps
- **Cache management**: TTL cleanup, size limits, LRU eviction
- **File validation**: Size limits, format checks, duplicate detection
