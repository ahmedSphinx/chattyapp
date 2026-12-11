import 'dart:io';

import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthStatusEvent extends AuthEvent {}

class SignInWithPhoneNumberEvent extends AuthEvent {
  final String phoneNumber;
  const SignInWithPhoneNumberEvent(this.phoneNumber);

  @override
  List<Object?> get props => [phoneNumber];
}

class VerifyOtpEvent extends AuthEvent {
  final String verificationId;
  final String otp;
  const VerifyOtpEvent({required this.verificationId, required this.otp});

  @override
  List<Object?> get props => [verificationId, otp];
}

class SaveUserDataEvent extends AuthEvent {
  final String name;
  final String about;
  final File? profilePicFile;
  const SaveUserDataEvent({required this.name, required this.about, required this.profilePicFile});

  @override
  List<Object?> get props => [name, about, profilePicFile];
}

class UpdateUserProfileEvent extends AuthEvent {
  final String name;
  final String? about;
  final File? profilePicFile;
  const UpdateUserProfileEvent({required this.name, this.about, this.profilePicFile});

  @override
  List<Object?> get props => [name, about, profilePicFile];
}

class ReauthenticateUserEvent extends AuthEvent {
  final String email;
  final String password;
  const ReauthenticateUserEvent({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class ChangePasswordEvent extends AuthEvent {
  final String currentPassword;
  final String newPassword;
  const ChangePasswordEvent({required this.currentPassword, required this.newPassword});

  @override
  List<Object?> get props => [currentPassword, newPassword];
}

class SignOutEvent extends AuthEvent {}
