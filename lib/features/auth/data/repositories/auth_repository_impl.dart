import 'dart:io';

import 'package:chattyapp/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:chattyapp/features/auth/domain/entities/user.dart';
import 'package:chattyapp/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl({required this.remoteDataSource});

  @override
  Future<void> signInWithPhoneNumber({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
  }) async {
    return remoteDataSource.signInWithPhoneNumber(
      phoneNumber: phoneNumber,
      onCodeSent: onCodeSent,
    );
  }

  @override
  Future<void> verifyOtp(String verificationId, String otp) async {
    return remoteDataSource.verifyOtp(verificationId, otp);
  }

  @override
  Future<void> saveUserData({required String name, required String about, required File? profilePicFile}) async {
    return remoteDataSource.saveUserData(name: name, about: about, profilePicFile: profilePicFile);
  }

  @override
  Stream<int?> getLastSeen(String userId) {
    return remoteDataSource.getLastSeen(userId);
  }

  @override
  Stream<bool> getOnlineStatus(String userId) {
    return remoteDataSource.getOnlineStatus(userId);
  }

  @override
  Future<void> updateOnlineStatus(String userId, bool isOnline) {
    return remoteDataSource.updateOnlineStatus(userId, isOnline);
  }

  @override
  Future<bool> checkIfUserDataExists(String uid) {
    return remoteDataSource.checkIfUserDataExists(uid);
  }

  @override
  Future<User?> getUserData(String uid){
    return remoteDataSource.getUserData(uid);
  }

  @override
  Future<void> updateUserProfile({
    required String userId,
    required String name,
    required String about,
    File? profilePic,
  }) async {
    return remoteDataSource.updateUserProfile(
      userId: userId,
      name: name,
      about: about,
      profilePic: profilePic,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return remoteDataSource.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  @override
  Future<void> reauthenticateUser(String email, String password) async {
    return remoteDataSource.reauthenticateUser(email, password);
  }
}
