enum StatusVisibility {
  everyone,
  contacts,
  selectedContacts,
  exceptContacts,
}

class StatusPrivacySettings {
  final StatusVisibility visibility;
  final List<String> allowedUsers;
  final List<String> blockedUsers;
  final bool hideViewers;
  final bool allowReplies;
  final bool allowReactions;

  const StatusPrivacySettings({
    this.visibility = StatusVisibility.contacts,
    this.allowedUsers = const [],
    this.blockedUsers = const [],
    this.hideViewers = false,
    this.allowReplies = true,
    this.allowReactions = true,
  });

  /// Privacy check logic - determines if a user can view this status
  bool canView(String userId, List<String> userContacts, List<String> blockedBy) {
    // Blocked users cannot view
    if (blockedUsers.contains(userId) || blockedBy.contains(userId)) {
      return false;
    }

    switch (visibility) {
      case StatusVisibility.everyone:
        return true;
      case StatusVisibility.contacts:
        return userContacts.contains(userId);
      case StatusVisibility.selectedContacts:
        return allowedUsers.contains(userId);
      case StatusVisibility.exceptContacts:
        return userContacts.contains(userId) && !allowedUsers.contains(userId);
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'visibility': visibility.name,
      'allowedUsers': allowedUsers,
      'blockedUsers': blockedUsers,
      'hideViewers': hideViewers,
      'allowReplies': allowReplies,
      'allowReactions': allowReactions,
    };
  }

  factory StatusPrivacySettings.fromMap(Map<String, dynamic> map) {
    return StatusPrivacySettings(
      visibility: StatusVisibility.values.firstWhere(
        (e) => e.name == map['visibility'],
        orElse: () => StatusVisibility.contacts,
      ),
      allowedUsers: List<String>.from(map['allowedUsers'] ?? []),
      blockedUsers: List<String>.from(map['blockedUsers'] ?? []),
      hideViewers: map['hideViewers'] ?? false,
      allowReplies: map['allowReplies'] ?? true,
      allowReactions: map['allowReactions'] ?? true,
    );
  }

  StatusPrivacySettings copyWith({
    StatusVisibility? visibility,
    List<String>? allowedUsers,
    List<String>? blockedUsers,
    bool? hideViewers,
    bool? allowReplies,
    bool? allowReactions,
  }) {
    return StatusPrivacySettings(
      visibility: visibility ?? this.visibility,
      allowedUsers: allowedUsers ?? this.allowedUsers,
      blockedUsers: blockedUsers ?? this.blockedUsers,
      hideViewers: hideViewers ?? this.hideViewers,
      allowReplies: allowReplies ?? this.allowReplies,
      allowReactions: allowReactions ?? this.allowReactions,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusPrivacySettings &&
        other.visibility == visibility &&
        other.allowedUsers.length == allowedUsers.length &&
        other.blockedUsers.length == blockedUsers.length &&
        other.hideViewers == hideViewers &&
        other.allowReplies == allowReplies &&
        other.allowReactions == allowReactions;
  }

  @override
  int get hashCode {
    return visibility.hashCode ^ allowedUsers.hashCode ^ blockedUsers.hashCode ^ hideViewers.hashCode ^ allowReplies.hashCode ^ allowReactions.hashCode;
  }
}
