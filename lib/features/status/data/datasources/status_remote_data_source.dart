import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:chattyapp/features/status/domain/entities/status_collection.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/domain/entities/status_privacy_settings.dart';

abstract class StatusRemoteDataSource {
  Future<List<StatusCollection>> getStatusCollections(String userId);
  Future<StatusCollection?> getOwnStatus(String userId);
  Future<StatusItem> createStatus(StatusItem item);
  Future<void> deleteStatus(String statusId, String userId);
  Future<void> markStatusViewed(String statusId, String viewerId, {String? deviceId});
  Future<void> reactToStatus(String statusId, String userId, String emoji);
  Future<void> removeReaction(String statusId, String userId);
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings);
  Future<String> uploadMedia(File file, String path);
  Stream<double> getUploadProgress(String uploadSessionId);
}

class StatusRemoteDataSourceImpl implements StatusRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  StatusRemoteDataSourceImpl(this._firestore, this._storage, this._auth);

  @override
  Future<List<StatusCollection>> getStatusCollections(String userId) async {
    try {
      // Get user's contacts first (simplified - in real app, get from contacts service)
      final userContacts = await _getUserContacts(userId);

      // Get status collections for contacts
      final collections = <StatusCollection>[];

      for (final contactId in userContacts) {
        final collection = await _getStatusCollection(contactId, userId);
        if (collection != null && collection.activeItems.isNotEmpty) {
          collections.add(collection);
        }
      }

      // Sort by last updated
      collections.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));

      return collections;
    } catch (e) {
      throw Exception('Failed to get status collections: $e');
    }
  }

  @override
  Future<StatusCollection?> getOwnStatus(String userId) async {
    try {
      return await _getStatusCollection(userId, userId, isOwn: true);
    } catch (e) {
      throw Exception('Failed to get own status: $e');
    }
  }

  Future<StatusCollection?> _getStatusCollection(String ownerId, String viewerId, {bool isOwn = false}) async {
    final doc = await _firestore.collection('statusCollections').doc(ownerId).get();

    if (!doc.exists) return null;

    final data = doc.data()!;
    final privacySettings = StatusPrivacySettings.fromMap(data['privacySettings'] ?? {});

    // Privacy check for non-own status
    if (!isOwn) {
      final userContacts = await _getUserContacts(viewerId);
      final blockedBy = await _getBlockedByUsers(viewerId);

      if (!privacySettings.canView(viewerId, userContacts, blockedBy)) {
        return null;
      }
    }

    // Get status items
    final itemsSnapshot = await _firestore.collection('statusCollections').doc(ownerId).collection('items').where('expiresAt', isGreaterThan: Timestamp.now()).orderBy('expiresAt').orderBy('createdAt').get();

    final items = itemsSnapshot.docs.map((doc) {
      final itemData = doc.data();
      return StatusItem.fromMap(itemData);
    }).toList();

    if (items.isEmpty && !isOwn) return null;

    // Calculate unseen count for viewer
    int unseenCount = 0;
    if (!isOwn) {
      for (final item in items) {
        final viewerDoc = await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(item.id).collection('viewers').doc(viewerId).get();

        if (!viewerDoc.exists) {
          unseenCount++;
        }
      }
    }

    return StatusCollection(
      userId: ownerId,
      userName: data['userName'] ?? 'Unknown',
      userProfilePic: data['userProfilePic'],
      lastUpdated: (data['lastUpdated'] as Timestamp).toDate(),
      totalItems: items.length,
      unseenCount: unseenCount,
      privacySettings: privacySettings,
      items: items,
      isOwn: isOwn,
      lastSyncedAt: DateTime.now(),
    );
  }

  @override
  Future<StatusItem> createStatus(StatusItem item) async {
    try {
      final batch = _firestore.batch();

      // Create/update status collection
      final collectionRef = _firestore.collection('statusCollections').doc(item.userId);
      batch.set(
          collectionRef,
          {
            'userId': item.userId,
            'userName': _auth.currentUser?.displayName ?? 'Unknown',
            'userProfilePic': _auth.currentUser?.photoURL,
            'lastUpdated': Timestamp.fromDate(item.createdAt),
            'totalItems': FieldValue.increment(1),
            'privacySettings': item.isMine ? {} : null, // Only set for own status
          },
          SetOptions(merge: true));

      // Create status item
      final itemRef = collectionRef.collection('items').doc(item.id);
      batch.set(itemRef, item.toFirestoreMap());

      await batch.commit();

      return item.copyWith(uploadStatus: StatusUploadStatus.uploaded);
    } catch (e) {
      throw Exception('Failed to create status: $e');
    }
  }

  @override
  Future<void> deleteStatus(String statusId, String userId) async {
    try {
      final batch = _firestore.batch();

      // Delete status item
      final itemRef = _firestore.collection('statusCollections').doc(userId).collection('items').doc(statusId);

      batch.delete(itemRef);

      // Update collection count
      final collectionRef = _firestore.collection('statusCollections').doc(userId);
      batch.update(collectionRef, {
        'totalItems': FieldValue.increment(-1),
        'lastUpdated': Timestamp.now(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete status: $e');
    }
  }

  @override
  Future<void> markStatusViewed(String statusId, String viewerId, {String? deviceId}) async {
    try {
      // Find the status owner
      final statusDoc = await _findStatusDocument(statusId);
      if (statusDoc == null) return;

      final ownerId = statusDoc['ownerId'];

      // Record view
      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).collection('viewers').doc(viewerId).set({
        'viewerId': viewerId,
        'viewedAt': Timestamp.now(),
        'deviceId': deviceId,
      });

      // Update view count
      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to mark status as viewed: $e');
    }
  }

  @override
  Future<void> reactToStatus(String statusId, String userId, String emoji) async {
    try {
      final statusDoc = await _findStatusDocument(statusId);
      if (statusDoc == null) throw Exception('Status not found');

      final ownerId = statusDoc['ownerId'];

      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).collection('reactions').doc(userId).set({
        'userId': userId,
        'emoji': emoji,
        'reactedAt': Timestamp.now(),
      });

      // Update reaction count
      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).update({
        'reactionCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to react to status: $e');
    }
  }

  @override
  Future<void> removeReaction(String statusId, String userId) async {
    try {
      final statusDoc = await _findStatusDocument(statusId);
      if (statusDoc == null) return;

      final ownerId = statusDoc['ownerId'];

      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).collection('reactions').doc(userId).delete();

      // Update reaction count
      await _firestore.collection('statusCollections').doc(ownerId).collection('items').doc(statusId).update({
        'reactionCount': FieldValue.increment(-1),
      });
    } catch (e) {
      throw Exception('Failed to remove reaction: $e');
    }
  }

  @override
  Future<void> updatePrivacySettings(String userId, StatusPrivacySettings settings) async {
    try {
      await _firestore.collection('statusCollections').doc(userId).update({
        'privacySettings': settings.toMap(),
      });
    } catch (e) {
      throw Exception('Failed to update privacy settings: $e');
    }
  }

  @override
  Future<String> uploadMedia(File file, String path) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = ref.putFile(file);

      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload media: $e');
    }
  }

  @override
  Stream<double> getUploadProgress(String uploadSessionId) {
    // Implementation would track upload progress by session ID
    // For now, return a simple stream
    return Stream.periodic(Duration(milliseconds: 100), (i) => (i + 1) / 10.0).take(10);
  }

  // Helper methods
  Future<List<String>> _getUserContacts(String userId) async {
    // Simplified - in real app, get from contacts service
    // For now, return empty list
    return [];
  }

  Future<List<String>> _getBlockedByUsers(String userId) async {
    // Simplified - in real app, get from user settings
    return [];
  }

  Future<Map<String, dynamic>?> _findStatusDocument(String statusId) async {
    // This is a simplified approach - in production, you'd want to index this better
    final collections = await _firestore.collection('statusCollections').get();

    for (final collection in collections.docs) {
      final item = await collection.reference.collection('items').doc(statusId).get();

      if (item.exists) {
        return {
          'ownerId': collection.id,
          ...item.data()!,
        };
      }
    }

    return null;
  }
}
