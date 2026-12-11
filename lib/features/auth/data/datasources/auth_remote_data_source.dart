import 'dart:io';

import 'package:chattyapp/features/auth/domain/entities/user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:firebase_storage/firebase_storage.dart';

abstract class AuthRemoteDataSource {
  Future<void> signInWithPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
  });
  Future<void> verifyOtp(String verificationId, String otp);Future<void> saveUserData({required String name, required String about, required File? profilePicFile});
  Future<void> updateOnlineStatus(String userId, bool isOnline);
  Stream<bool> getOnlineStatus(String userId);
  Stream<int?> getLastSeen(String userId);
  Future<bool> checkIfUserDataExists(String uid);
  Future<User?> getUserData(String uid);
  Future<void> updateUserProfile({
    required String userId,
    required String name,
    required String about,
    File? profilePic,
  });
  Future<void> changePassword({required String currentPassword, required String newPassword});
  Future<void> reauthenticateUser(String email, String password);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  AuthRemoteDataSourceImpl(this._firebaseAuth, this._firestore, this._storage);

  @override
  Future<void> signInWithPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
  }) async {
    await _firebaseAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (firebase_auth.PhoneAuthCredential credential) async {
        await _firebaseAuth.signInWithCredential(credential);
      },
      verificationFailed: (firebase_auth.FirebaseAuthException e) {
        throw e;
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  @override
  Future<void> verifyOtp(String verificationId, String otp) async {
    firebase_auth.PhoneAuthCredential credential = firebase_auth.PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: otp,
    );
    await _firebaseAuth.signInWithCredential(credential);
  }

  @override
  Future<void> saveUserData({required String name, required String about, required File? profilePicFile}) async {
    String uid = _firebaseAuth.currentUser!.uid;
    String profilePicUrl = '';

    if (profilePicFile != null) {
      // Upload to Firebase Storage
      TaskSnapshot snapshot = await _storage.ref('profile_pics').child(uid).putFile(profilePicFile);
      profilePicUrl = await snapshot.ref.getDownloadURL();
    }

    // Save to Firestore
    await _firestore.collection('users').doc(uid).set({
      'name': name,
      'uid': uid,
      'phoneNumber': _firebaseAuth.currentUser!.phoneNumber,
      'profilePicUrl': profilePicUrl,
      'about': about,
      'isOnline': true,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> updateUserProfile({
    required String userId,
    required String name,
    required String about,
    File? profilePic,
  }) async {
    String? profilePicUrl;

    if (profilePic != null) {
      // Upload new profile picture to Firebase Storage
      TaskSnapshot snapshot = await _storage.ref('profile_pics').child(userId).putFile(profilePic);
      profilePicUrl = await snapshot.ref.getDownloadURL();
    }

    // Prepare data for update
    Map<String, dynamic> updateData = {
      'name': name,
      'about': about,
    };

    if (profilePicUrl != null) {
      updateData['profilePicUrl'] = profilePicUrl;
    }

    // Update to Firestore
    await _firestore.collection('users').doc(userId).update(updateData);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('No user is currently signed in.');
    }

    try {
      // Re-authenticate user with current password
      final credential = firebase_auth.EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw Exception('This operation is sensitive and requires recent authentication. Please log in again.');
      } else if (e.code == 'wrong-password') {
        throw Exception('Incorrect current password.');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address.');
      } else {
        throw Exception('Failed to change password: ${e.message}');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred: ${e.toString()}');
    }
  }

  @override
  Future<void> reauthenticateUser(String email, String password) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw Exception('No user is currently signed in.');
    }
    final credential = firebase_auth.EmailAuthProvider.credential(email: email, password: password);
    await user.reauthenticateWithCredential(credential);
  }

  @override
  Future<bool> checkIfUserDataExists(String uid) async {
    final docSnapshot = await _firestore.collection('users').doc(uid).get();
    return docSnapshot.exists;
  }

  @override
  Future<User?> getUserData(String uid) async {
    final docSnapshot = await _firestore.collection('users').doc(uid).get();
    if (docSnapshot.exists) {
      return User.fromMap(docSnapshot.data()!);
    } else {
      return null;
    }
  }

  @override
  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    await _firestore.collection('users').doc(userId).update({
      'isOnline': isOnline,
      'lastSeen': DateTime.now().millisecondsSinceEpoch, // Set lastSeen only when offline
    });
  }

/* 


participantIds
(array)


0
"Ulvw9YRFCtMCCzrYITH75RcjnLF2"
(string)


1
"mmhkjAMqCFeg8ZXw4MTaKJJObXb2"
(string)



 */

  @override
  Stream<bool> getOnlineStatus(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snapshot) {
      return snapshot.data()?['isOnline'] ?? false;
    });
  }

  @override
  Stream<int?> getLastSeen(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snapshot) {
      return snapshot.data()?['lastSeen'] as int?;
    });
  }
}
