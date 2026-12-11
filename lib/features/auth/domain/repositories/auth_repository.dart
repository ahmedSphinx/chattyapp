import 'dart:io';

import 'package:chattyapp/features/auth/domain/entities/user.dart';

abstract class AuthRepository {
  Future<void> signInWithPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
  });
  Future<void> verifyOtp(String verificationId, String otp);
  Future<void> saveUserData({required String name, required String about, required File? profilePicFile});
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
