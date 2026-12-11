import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String uid;
  final String name;
  final String phoneNumber;
  final String? profilePicUrl;
  final String? about;
  final bool isOnline;
  final int lastSeen;

  const User({
    required this.uid,
    required this.name,
    required this.phoneNumber,
    this.profilePicUrl,
    this.about,
    required this.isOnline,
    required this.lastSeen,
  });

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uid: map['uid'] as String,
      name: map['name'] as String,
      phoneNumber: map['phoneNumber'] as String,
      profilePicUrl: map['profilePicUrl'] as String?,
      about: map['about'] as String?,
      isOnline: map['isOnline'] as bool,
      lastSeen: map['lastSeen'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'phoneNumber': phoneNumber,
      'profilePicUrl': profilePicUrl,
      'about': about,
      'isOnline': isOnline,
      'lastSeen': lastSeen,
    };
  }

  @override
  List<Object?> get props => [
        uid,
        name,
        phoneNumber,
        profilePicUrl,
        about,
        isOnline,
        lastSeen,
      ];
}
