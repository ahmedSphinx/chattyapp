// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:async';
 
import 'package:bloc/bloc.dart';
import 'package:chattyapp/features/auth/domain/repositories/auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import '../../../../core/services/app_logging_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc({required this.authRepository}) : super(AuthInitial()) {
    on<CheckAuthStatusEvent>(_onCheckAuthStatus);
    on<SignInWithPhoneNumberEvent>(_onSignInWithPhoneNumber);
    on<VerifyOtpEvent>(_onVerifyOtp);
    on<SaveUserDataEvent>(_onSaveUserData);
    on<UpdateUserProfileEvent>(_onUpdateUserProfile);
    on<ReauthenticateUserEvent>(_onReauthenticateUser);
    on<ChangePasswordEvent>(_onChangePassword);
    on<SignOutEvent>(_onSignOut);
  }

  Future<void> _onCheckAuthStatus(CheckAuthStatusEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        emit(AuthInitial());
      } else {
        final userExists = await authRepository.checkIfUserDataExists(currentUser.uid);
        if (userExists) {
          final user = await authRepository.getUserData(currentUser.uid);
          if (user != null) {
            emit(AuthAuthenticated(user));
          } else {
            emit(AuthError('User data not found after successful login.'));
          }
        } else {
          emit(AuthUserInfoNeeded());
        }
      }
    } catch (e) {
      emit(AuthError('Error checking auth status: $e'));
    }
  }

  Future<void> _onSignInWithPhoneNumber(SignInWithPhoneNumberEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final completer = Completer<void>();
      String? verificationId;

      await authRepository.signInWithPhoneNumber(
        phoneNumber: event.phoneNumber,
        onCodeSent: (vid) {
          verificationId = vid;
          completer.complete();
        },
      );

      // Wait for the callback to complete
      await completer.future;

      // Now emit the state
      if (verificationId != null && !isClosed) {
        emit(AuthCodeSent(verificationId!));
      }
    } catch (e) {
      if (!isClosed) {
        emit(AuthError('Error signing in with phone number: $e'));
      }
    }
  }

  Future<void> _onVerifyOtp(VerifyOtpEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      AppLogging.logInfo('(verificationId ${event.verificationId}, otp ${event.otp}))');
      await authRepository.verifyOtp(event.verificationId, event.otp);
      final uid = firebase_auth.FirebaseAuth.instance.currentUser!.uid;
      AppLogging.logInfo('(uid $uid ');
      final userExists = await authRepository.checkIfUserDataExists(uid);

      if (userExists) {
        final user = await authRepository.getUserData(uid);
        if (user != null) {
          emit(AuthAuthenticated(user));
        } else {
          emit(AuthError('User data not found after successful login.'));
        }
      } else {
        emit(AuthUserInfoNeeded());
      }
    } catch (e) {
      emit(AuthError('Error verifying OTP: ${e.toString()}'));
    }
  }

  Future<void> _onSaveUserData(SaveUserDataEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await authRepository.saveUserData(
        name: event.name,
        about: event.about,
        profilePicFile: event.profilePicFile,
      );
      final uid = firebase_auth.FirebaseAuth.instance.currentUser!.uid;
      final user = await authRepository.getUserData(uid);
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthError('User data not found after saving.'));
      }
    } catch (e) {
      emit(AuthError('Error saving user data: ${e.toString()}'));
    }
  }

  Future<void> _onUpdateUserProfile(UpdateUserProfileEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final uid = firebase_auth.FirebaseAuth.instance.currentUser!.uid;
      await authRepository.updateUserProfile(
        userId: uid,
        name: event.name,
        about: event.about!,
        profilePic: event.profilePicFile,
      );
      final user = await authRepository.getUserData(uid);
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(AuthError('User data not found after updating profile.'));
      }
    } catch (e) {
      emit(AuthError('Error updating user profile: ${e.toString()}'));
    }
  }

  Future<void> _onReauthenticateUser(ReauthenticateUserEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await authRepository.reauthenticateUser(event.email, event.password);
      // No state change needed; this is a prerequisite for other ops.
    } catch (e) {
      emit(AuthError('Error re-authenticating user: ${e.toString()}'));
    }
  }

  Future<void> _onChangePassword(ChangePasswordEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await authRepository.changePassword(
        currentPassword: event.currentPassword,
        newPassword: event.newPassword,
      );
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        final updatedUser = await authRepository.getUserData(currentUser.uid);
        if (updatedUser != null) {
          emit(AuthAuthenticated(updatedUser));
        } else {
          emit(AuthError('User data not found after password change.'));
        }
      } else {
        emit(AuthError('No user signed in to change password.'));
      }
    } on firebase_auth.FirebaseAuthException catch (e) {
      emit(AuthError(e.message ?? 'An unknown Firebase error occurred.'));
      rethrow;
    } catch (e) {
      emit(AuthError('Error changing password: ${e.toString()}'));
    }
  }

  Future<void> _onSignOut(SignOutEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await firebase_auth.FirebaseAuth.instance.signOut();
      emit(AuthInitial());
    } catch (e) {
      emit(AuthError('Error signing out: $e'));
    }
  }

  /// Convenience method to update online status (matches old Cubit API)
  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    try {
      await authRepository.updateOnlineStatus(userId, isOnline);
    } catch (e) {
      // Silently fail for online status updates
    }
  }

  /// Convenience method to change password (matches old Cubit API)
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    add(ChangePasswordEvent(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ));
  }

  /// Convenience method to update user profile (matches old Cubit API)
  Future<void> updateUserProfile({
    required String name,
    String? about,
    dynamic profilePicFile,
  }) async {
    add(UpdateUserProfileEvent(
      name: name,
      about: about,
      profilePicFile: profilePicFile,
    ));
  }

  /// Convenience method to check auth status (matches old Cubit API)
  void checkAuthStatus() {
    add(CheckAuthStatusEvent());
  }

  /// Convenience method to sign out (matches old Cubit API)
  void signOut() {
    add(SignOutEvent());
  }

  /// Get user data from repository
  Future<dynamic> getUserData(String userId) async {
    return await authRepository.getUserData(userId);
  }

  /// Get online status stream
  Stream<bool> getOnlineStatus(String oderId) {
    return authRepository.getOnlineStatus(oderId);
  }

  /// Get last seen stream
  Stream<int?> getLastSeen(String oderId) {
    return authRepository.getLastSeen(oderId);
  }
}
