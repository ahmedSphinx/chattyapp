# 🚀 ChattyApp - Professional Feature Implementation Plan

> **Project:** ChattyApp Enhancement & BLoC Migration  
> **Timeline:** 12-16 weeks  
> **Goal:** Add 20 premium features + Convert all Cubits to BLoCs  
> **Status:** Planning Phase

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Architecture Migration](#architecture-migration)
3. [Feature Implementation Roadmap](#feature-implementation-roadmap)
4. [Detailed Implementation Plans](#detailed-implementation-plans)
5. [Testing Strategy](#testing-strategy)
6. [Deployment Plan](#deployment-plan)

---

## 🎯 Overview

### **Objectives:**
1. ✅ Migrate all Cubits to BLoCs for better state management
2. ✅ Implement 20 premium features
3. ✅ Maintain code quality and clean architecture
4. ✅ Ensure backward compatibility
5. ✅ Comprehensive testing coverage

### **Success Metrics:**
- 100% Cubit → BLoC migration
- All 20 features implemented and tested
- 0 critical bugs
- 90%+ test coverage
- Performance maintained or improved

---

## 🏗️ Architecture Migration

### **Phase 0: Cubit to BLoC Conversion** (Week 1-2)

#### **Why BLoC over Cubit?**
- Better event tracking and debugging
- More explicit state transitions
- Better for complex business logic
- Easier to test with BlocTest
- Better DevTools support

#### **Migration Strategy:**

```dart
// BEFORE (Cubit)
class AuthCubit extends Cubit<AuthState> {
  void signIn(String phone) {
    emit(AuthLoading());
    // logic
    emit(AuthSuccess());
  }
}

// AFTER (BLoC)
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(AuthInitial()) {
    on<SignInRequested>(_onSignInRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
  }
  
  Future<void> _onSignInRequested(
    SignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      // logic
      emit(AuthSuccess());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}
```

#### **BLoCs to Create:**

1. **AuthBloc** (from AuthCubit)
   - Events: SignInRequested, SignOutRequested, VerifyOtpRequested, UpdateProfileRequested
   - States: AuthInitial, AuthLoading, AuthAuthenticated, AuthError, AuthCodeSent

2. **ChatBloc** (from ChatCubit)
   - Events: LoadMessages, SendMessage, DeleteMessage, ReactToMessage, StarMessage
   - States: ChatInitial, ChatLoading, ChatLoaded, ChatError, MessageSent

3. **ContactsBloc** (from ContactsCubit)
   - Events: LoadContacts, SearchContacts, SyncContacts, InviteContact
   - States: ContactsInitial, ContactsLoading, ContactsLoaded, ContactsError

4. **StatusBloc** (new)
   - Events: CreateStatus, LoadStatuses, ViewStatus, DeleteStatus
   - States: StatusInitial, StatusLoading, StatusLoaded, StatusError

5. **GroupBloc** (new)
   - Events: CreateGroup, LoadGroups, AddMember, RemoveMember, UpdateGroup
   - States: GroupInitial, GroupLoading, GroupLoaded, GroupError

6. **NotificationBloc** (new)
   - Events: InitializeNotifications, HandleNotification, UpdateToken
   - States: NotificationInitial, NotificationReceived, NotificationError

7. **SearchBloc** (new)
   - Events: SearchMessages, SearchContacts, ClearSearch
   - States: SearchInitial, SearchLoading, SearchResults, SearchError

8. **SettingsBloc** (new)
   - Events: UpdateTheme, UpdateLanguage, UpdatePrivacy, BackupChats
   - States: SettingsInitial, SettingsLoading, SettingsUpdated, SettingsError

#### **Migration Checklist:**

**Week 1:**
- [ ] Create BLoC events for AuthCubit
- [ ] Create BLoC states for AuthCubit
- [ ] Implement AuthBloc with all handlers
- [ ] Update UI to use AuthBloc
- [ ] Test AuthBloc thoroughly
- [ ] Remove AuthCubit

**Week 2:**
- [ ] Migrate ChatCubit → ChatBloc
- [ ] Migrate ContactsCubit → ContactsBloc
- [ ] Update dependency injection
- [ ] Update all UI references
- [ ] Run full regression tests
- [ ] Update documentation

---

## 🗓️ Feature Implementation Roadmap

### **Sprint 1: Quick Wins** (Week 3-4)

#### **Features:**
1. ✅ Message Reactions
2. ✅ Starred Messages
3. ✅ Message Pinning
4. ✅ Custom Wallpapers
5. ✅ Read Receipts Control

**Deliverables:**
- 5 features fully implemented
- Unit tests for each feature
- Updated UI/UX
- Documentation

---

### **Sprint 2: Core Messaging** (Week 5-6)

#### **Features:**
6. ✅ Push Notifications (FCM)
7. ✅ Typing Indicators
8. ✅ Voice Messages
9. ✅ Message Forwarding
10. ✅ Block & Report Users

**Deliverables:**
- FCM integration complete
- Real-time typing indicators
- Voice recording & playback
- Forward functionality
- Block/report system

---

### **Sprint 3: Search & Discovery** (Week 7-8)

#### **Features:**
11. ✅ Message Search
12. ✅ Media Gallery
13. ✅ Contact Sync & Invite
14. ✅ Message Scheduling
15. ✅ Disappearing Messages

**Deliverables:**
- Global search functionality
- Media filtering & gallery
- Contact sync system
- Scheduled messages
- Auto-delete messages

---

### **Sprint 4: Social Features** (Week 9-10)

#### **Features:**
16. ✅ Status/Stories
17. ✅ Group Chats
18. ✅ Live Location Sharing
19. ✅ Polls & Surveys (Bonus)
20. ✅ Stickers & GIFs (Bonus)

**Deliverables:**
- 24h status feature
- Group chat system
- Location sharing
- Interactive polls
- Sticker packs

---

### **Sprint 5: Advanced Features** (Week 11-12)

#### **Features:**
21. ✅ Chat Backup & Restore
22. ✅ Multi-Device Support
23. ✅ End-to-End Encryption
24. ✅ Message Translation
25. ✅ Broadcast Lists

**Deliverables:**
- Cloud backup system
- Web app sync
- E2E encryption
- Auto-translation
- Broadcast feature

---

### **Sprint 6: Polish & Production** (Week 13-16)

#### **Tasks:**
- [ ] Performance optimization
- [ ] UI/UX polish
- [ ] Comprehensive testing
- [ ] Bug fixes
- [ ] Documentation
- [ ] App store preparation
- [ ] Beta testing
- [ ] Production deployment

---

## 📝 Detailed Implementation Plans

### **Feature 1: Message Reactions** ❤️

#### **Timeline:** 2 days

#### **Architecture:**
```
lib/features/reactions/
├── data/
│   ├── models/
│   │   └── reaction_model.dart
│   ├── datasources/
│   │   └── reaction_remote_data_source.dart
│   └── repositories/
│       └── reaction_repository_impl.dart
├── domain/
│   ├── entities/
│   │   └── reaction.dart
│   ├── repositories/
│   │   └── reaction_repository.dart
│   └── usecases/
│       ├── add_reaction.dart
│       └── remove_reaction.dart
└── presentation/
    ├── bloc/
    │   ├── reaction_bloc.dart
    │   ├── reaction_event.dart
    │   └── reaction_state.dart
    └── widgets/
        ├── reaction_picker.dart
        └── reaction_display.dart
```

#### **Implementation Steps:**

**Day 1: Backend & Logic**
```dart
// 1. Create Reaction Entity
class Reaction {
  final String userId;
  final String emoji;
  final DateTime timestamp;
  
  const Reaction({
    required this.userId,
    required this.emoji,
    required this.timestamp,
  });
}

// 2. Update Message Entity
class Message {
  // ... existing fields
  final Map<String, Reaction>? reactions; // userId -> Reaction
}

// 3. Create ReactionBloc
abstract class ReactionEvent {}
class AddReactionRequested extends ReactionEvent {
  final String messageId;
  final String emoji;
}
class RemoveReactionRequested extends ReactionEvent {
  final String messageId;
}

abstract class ReactionState {}
class ReactionInitial extends ReactionState {}
class ReactionAdded extends ReactionState {}
class ReactionRemoved extends ReactionState {}
class ReactionError extends ReactionState {
  final String message;
}

// 4. Implement Firestore logic
Future<void> addReaction(String messageId, String emoji) async {
  await FirebaseFirestore.instance
    .collection('messages')
    .doc(messageId)
    .update({
      'reactions.$currentUserId': {
        'emoji': emoji,
        'timestamp': FieldValue.serverTimestamp(),
      }
    });
}
```

**Day 2: UI Implementation**
```dart
// 5. Create Reaction Picker Widget
class ReactionPicker extends StatelessWidget {
  final Function(String) onReactionSelected;
  
  final reactions = ['❤️', '😂', '😮', '😢', '😡', '👍'];
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(blurRadius: 8)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: reactions.map((emoji) => 
          GestureDetector(
            onTap: () => onReactionSelected(emoji),
            child: Text(emoji, style: TextStyle(fontSize: 24)),
          ),
        ).toList(),
      ),
    );
  }
}

// 6. Add to Message Bubble
Widget _buildMessageBubble(Message message) {
  return GestureDetector(
    onLongPress: () => _showReactionPicker(message),
    child: Column(
      children: [
        // Message content
        Container(child: Text(message.text)),
        
        // Reactions display
        if (message.reactions != null && message.reactions!.isNotEmpty)
          _buildReactionsDisplay(message.reactions!),
      ],
    ),
  );
}

Widget _buildReactionsDisplay(Map<String, Reaction> reactions) {
  final grouped = _groupReactions(reactions);
  return Wrap(
    spacing: 4,
    children: grouped.entries.map((entry) =>
      Chip(
        label: Text('${entry.key} ${entry.value.length}'),
        onPressed: () => _showReactionDetails(entry.value),
      ),
    ).toList(),
  );
}
```

#### **Testing:**
```dart
// Unit Tests
test('should add reaction to message', () async {
  // Arrange
  final bloc = ReactionBloc();
  
  // Act
  bloc.add(AddReactionRequested(messageId: '123', emoji: '❤️'));
  
  // Assert
  await expectLater(
    bloc.stream,
    emitsInOrder([
      ReactionAdded(),
    ]),
  );
});

// Widget Tests
testWidgets('should show reaction picker on long press', (tester) async {
  await tester.pumpWidget(MessageBubble(message: testMessage));
  await tester.longPress(find.byType(MessageBubble));
  await tester.pump();
  
  expect(find.byType(ReactionPicker), findsOneWidget);
});
```

---

### **Feature 2: Starred Messages** ⭐

#### **Timeline:** 1.5 days

#### **Implementation:**

```dart
// 1. Update Message Entity
class Message {
  final bool isStarred;
  final DateTime? starredAt;
}

// 2. Create StarredMessagesBloc
class StarredMessagesBloc extends Bloc<StarredMessagesEvent, StarredMessagesState> {
  on<LoadStarredMessages>(_onLoadStarredMessages);
  on<ToggleStarMessage>(_onToggleStarMessage);
  
  Future<void> _onLoadStarredMessages(event, emit) async {
    emit(StarredMessagesLoading());
    final messages = await _repository.getStarredMessages();
    emit(StarredMessagesLoaded(messages));
  }
}

// 3. Create Starred Messages Screen
class StarredMessagesScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Starred Messages')),
      body: BlocBuilder<StarredMessagesBloc, StarredMessagesState>(
        builder: (context, state) {
          if (state is StarredMessagesLoaded) {
            return ListView.builder(
              itemCount: state.messages.length,
              itemBuilder: (context, index) {
                final message = state.messages[index];
                return ListTile(
                  title: Text(message.text),
                  subtitle: Text(message.senderName),
                  trailing: IconButton(
                    icon: Icon(Icons.star),
                    onPressed: () => _unstarMessage(message),
                  ),
                  onTap: () => _navigateToChat(message),
                );
              },
            );
          }
          return CircularProgressIndicator();
        },
      ),
    );
  }
}

// 4. Add Star Button to Message
IconButton(
  icon: Icon(
    message.isStarred ? Icons.star : Icons.star_border,
    color: message.isStarred ? Colors.amber : null,
  ),
  onPressed: () {
    context.read<ChatBloc>().add(
      ToggleStarMessage(messageId: message.id),
    );
  },
)
```

---

### **Feature 3: Push Notifications** 📲

#### **Timeline:** 3 days

#### **Implementation:**

```dart
// 1. Add FCM package
dependencies:
  firebase_messaging: ^14.0.0
  flutter_local_notifications: ^16.0.0

// 2. Create NotificationBloc
class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  
  NotificationBloc() : super(NotificationInitial()) {
    on<InitializeNotifications>(_onInitialize);
    on<HandleForegroundNotification>(_onForeground);
    on<HandleBackgroundNotification>(_onBackground);
  }
  
  Future<void> _onInitialize(event, emit) async {
    // Request permissions
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    
    // Get FCM token
    final token = await _messaging.getToken();
    await _saveTokenToFirestore(token);
    
    // Listen to token refresh
    _messaging.onTokenRefresh.listen(_saveTokenToFirestore);
    
    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((message) {
      add(HandleForegroundNotification(message));
    });
    
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    emit(NotificationInitialized());
  }
}

// 3. Background handler (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background notification
}

// 4. Local notification setup
class NotificationService {
  final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  Future<void> initialize() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    
    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
  }
  
  Future<void> showNotification(RemoteMessage message) async {
    const android = AndroidNotificationDetails(
      'chat_messages',
      'Chat Messages',
      channelDescription: 'Notifications for new messages',
      importance: Importance.high,
      priority: Priority.high,
    );
    
    const ios = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: ios);
    
    await _notifications.show(
      message.hashCode,
      message.notification?.title,
      message.notification?.body,
      details,
      payload: jsonEncode(message.data),
    );
  }
}

// 5. Send notification from Cloud Functions
// functions/index.js
exports.sendMessageNotification = functions.firestore
  .document('messages/{messageId}')
  .onCreate(async (snap, context) => {
    const message = snap.data();
    const receiverDoc = await admin.firestore()
      .collection('users')
      .doc(message.receiverId)
      .get();
    
    const fcmToken = receiverDoc.data().fcmToken;
    
    if (fcmToken) {
      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: message.senderName,
          body: message.text,
        },
        data: {
          chatId: message.chatId,
          senderId: message.senderId,
        },
        android: {
          priority: 'high',
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      });
    }
  });
```

---

### **Feature 4: Group Chats** 👥

#### **Timeline:** 5 days

#### **Architecture:**
```
lib/features/groups/
├── data/
│   ├── models/
│   │   ├── group_model.dart
│   │   └── group_member_model.dart
│   ├── datasources/
│   │   └── group_remote_data_source.dart
│   └── repositories/
│       └── group_repository_impl.dart
├── domain/
│   ├── entities/
│   │   ├── group.dart
│   │   └── group_member.dart
│   ├── repositories/
│   │   └── group_repository.dart
│   └── usecases/
│       ├── create_group.dart
│       ├── add_member.dart
│       ├── remove_member.dart
│       └── update_group.dart
└── presentation/
    ├── bloc/
    │   ├── group_bloc.dart
    │   ├── group_event.dart
    │   └── group_state.dart
    └── screens/
        ├── create_group_screen.dart
        ├── group_info_screen.dart
        └── add_members_screen.dart
```

#### **Implementation:**

```dart
// 1. Group Entity
class Group {
  final String id;
  final String name;
  final String? description;
  final String? iconUrl;
  final List<GroupMember> members;
  final String createdBy;
  final DateTime createdAt;
  final GroupSettings settings;
  
  const Group({
    required this.id,
    required this.name,
    this.description,
    this.iconUrl,
    required this.members,
    required this.createdBy,
    required this.createdAt,
    required this.settings,
  });
}

class GroupMember {
  final String userId;
  final String name;
  final String? profilePicUrl;
  final GroupRole role;
  final DateTime joinedAt;
  
  const GroupMember({
    required this.userId,
    required this.name,
    this.profilePicUrl,
    required this.role,
    required this.joinedAt,
  });
}

enum GroupRole { admin, member }

class GroupSettings {
  final bool onlyAdminsCanSend;
  final bool onlyAdminsCanEditInfo;
  final bool membersCanAddOthers;
  
  const GroupSettings({
    this.onlyAdminsCanSend = false,
    this.onlyAdminsCanEditInfo = true,
    this.membersCanAddOthers = false,
  });
}

// 2. GroupBloc
abstract class GroupEvent {}
class CreateGroupRequested extends GroupEvent {
  final String name;
  final String? description;
  final List<String> memberIds;
}
class LoadGroupsRequested extends GroupEvent {}
class AddMemberRequested extends GroupEvent {
  final String groupId;
  final String userId;
}
class RemoveMemberRequested extends GroupEvent {
  final String groupId;
  final String userId;
}
class UpdateGroupInfoRequested extends GroupEvent {
  final String groupId;
  final String? name;
  final String? description;
  final String? iconUrl;
}
class PromoteToAdminRequested extends GroupEvent {
  final String groupId;
  final String userId;
}

abstract class GroupState {}
class GroupInitial extends GroupState {}
class GroupLoading extends GroupState {}
class GroupsLoaded extends GroupState {
  final List<Group> groups;
  GroupsLoaded(this.groups);
}
class GroupCreated extends GroupState {
  final Group group;
  GroupCreated(this.group);
}
class GroupError extends GroupState {
  final String message;
  GroupError(this.message);
}

// 3. Create Group Screen
class CreateGroupScreen extends StatefulWidget {
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final List<String> _selectedMembers = [];
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('New Group'),
        actions: [
          IconButton(
            icon: Icon(Icons.check),
            onPressed: _createGroup,
          ),
        ],
      ),
      body: Column(
        children: [
          // Group icon
          GestureDetector(
            onTap: _pickGroupIcon,
            child: CircleAvatar(
              radius: 50,
              child: Icon(Icons.camera_alt),
            ),
          ),
          
          // Group name
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Group Name',
              hintText: 'Enter group name',
            ),
          ),
          
          // Description
          TextField(
            controller: _descController,
            decoration: InputDecoration(
              labelText: 'Description (optional)',
            ),
          ),
          
          // Members list
          Expanded(
            child: ContactsListView(
              onMemberSelected: (userId) {
                setState(() {
                  if (_selectedMembers.contains(userId)) {
                    _selectedMembers.remove(userId);
                  } else {
                    _selectedMembers.add(userId);
                  }
                });
              },
              selectedMembers: _selectedMembers,
            ),
          ),
        ],
      ),
    );
  }
  
  void _createGroup() {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter group name')),
      );
      return;
    }
    
    if (_selectedMembers.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Select at least 2 members')),
      );
      return;
    }
    
    context.read<GroupBloc>().add(
      CreateGroupRequested(
        name: _nameController.text,
        description: _descController.text.isEmpty ? null : _descController.text,
        memberIds: _selectedMembers,
      ),
    );
  }
}

// 4. Firestore structure
/*
groups/{groupId}
  - id: string
  - name: string
  - description: string?
  - iconUrl: string?
  - createdBy: string
  - createdAt: timestamp
  - settings: map
  - members: map<userId, memberData>
    - userId1:
      - name: string
      - role: 'admin' | 'member'
      - joinedAt: timestamp
    - userId2: ...

group_messages/{groupId}/messages/{messageId}
  - senderId: string
  - senderName: string
  - text: string
  - timestamp: timestamp
  - type: string
  - reactions: map
*/
```

---

### **Feature 5: Status/Stories** 📸

#### **Timeline:** 4 days

#### **Implementation:**

```dart
// 1. Status Entity
class Status {
  final String id;
  final String userId;
  final String userName;
  final String? userProfilePic;
  final List<StatusItem> items;
  final DateTime createdAt;
  final DateTime expiresAt;
  
  const Status({
    required this.id,
    required this.userId,
    required this.userName,
    this.userProfilePic,
    required this.items,
    required this.createdAt,
    required this.expiresAt,
  });
}

class StatusItem {
  final String id;
  final StatusType type;
  final String? text;
  final String? mediaUrl;
  final String? caption;
  final Color? backgroundColor;
  final List<String> viewedBy;
  final DateTime createdAt;
  
  const StatusItem({
    required this.id,
    required this.type,
    this.text,
    this.mediaUrl,
    this.caption,
    this.backgroundColor,
    required this.viewedBy,
    required this.createdAt,
  });
}

enum StatusType { text, image, video }

// 2. StatusBloc
class StatusBloc extends Bloc<StatusEvent, StatusState> {
  on<CreateStatusRequested>(_onCreate);
  on<LoadStatusesRequested>(_onLoad);
  on<ViewStatusRequested>(_onView);
  on<DeleteStatusRequested>(_onDelete);
  
  Future<void> _onCreate(event, emit) async {
    emit(StatusCreating());
    
    // Upload media if needed
    String? mediaUrl;
    if (event.file != null) {
      mediaUrl = await _uploadMedia(event.file);
    }
    
    // Create status
    final status = await _repository.createStatus(
      type: event.type,
      text: event.text,
      mediaUrl: mediaUrl,
      caption: event.caption,
      backgroundColor: event.backgroundColor,
    );
    
    emit(StatusCreated(status));
  }
}

// 3. Status Viewer Screen
class StatusViewerScreen extends StatefulWidget {
  final Status status;
  final int initialIndex;
  
  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> 
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _progressController;
  int _currentIndex = 0;
  
  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    _progressController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 5),
    );
    
    _startProgress();
  }
  
  void _startProgress() {
    _progressController.forward().then((_) {
      if (_currentIndex < widget.status.items.length - 1) {
        _nextStatus();
      } else {
        Navigator.pop(context);
      }
    });
  }
  
  void _nextStatus() {
    _progressController.reset();
    setState(() => _currentIndex++);
    _pageController.nextPage(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _startProgress();
  }
  
  void _previousStatus() {
    if (_currentIndex > 0) {
      _progressController.reset();
      setState(() => _currentIndex--);
      _pageController.previousPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _startProgress();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width / 2) {
            _previousStatus();
          } else {
            _nextStatus();
          }
        },
        child: Stack(
          children: [
            // Status content
            PageView.builder(
              controller: _pageController,
              physics: NeverScrollableScrollPhysics(),
              itemCount: widget.status.items.length,
              itemBuilder: (context, index) {
                final item = widget.status.items[index];
                return _buildStatusItem(item);
              },
            ),
            
            // Progress indicators
            Positioned(
              top: 40,
              left: 8,
              right: 8,
              child: Row(
                children: List.generate(
                  widget.status.items.length,
                  (index) => Expanded(
                    child: Container(
                      height: 2,
                      margin: EdgeInsets.symmetric(horizontal: 2),
                      child: LinearProgressIndicator(
                        value: index < _currentIndex ? 1.0 :
                               index == _currentIndex ? _progressController.value : 0.0,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            
            // User info
            Positioned(
              top: 50,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundImage: widget.status.userProfilePic != null
                        ? NetworkImage(widget.status.userProfilePic!)
                        : null,
                    child: widget.status.userProfilePic == null
                        ? Text(widget.status.userName[0])
                        : null,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.status.userName,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _getTimeAgo(widget.status.items[_currentIndex].createdAt),
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.more_vert, color: Colors.white),
                    onPressed: _showOptions,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStatusItem(StatusItem item) {
    switch (item.type) {
      case StatusType.text:
        return Container(
          color: item.backgroundColor ?? Colors.blue,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                item.text ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      
      case StatusType.image:
        return Image.network(
          item.mediaUrl!,
          fit: BoxFit.contain,
        );
      
      case StatusType.video:
        return VideoPlayerWidget(url: item.mediaUrl!);
    }
  }
}
```

---

## 🧪 Testing Strategy

### **Unit Tests**

```dart
// Test for each BLoC
group('AuthBloc', () {
  late AuthBloc bloc;
  late MockAuthRepository repository;
  
  setUp(() {
    repository = MockAuthRepository();
    bloc = AuthBloc(repository);
  });
  
  tearDown(() {
    bloc.close();
  });
  
  test('initial state is AuthInitial', () {
    expect(bloc.state, AuthInitial());
  });
  
  blocTest<AuthBloc, AuthState>(
    'emits [AuthLoading, AuthCodeSent] when SignInRequested is added',
    build: () {
      when(repository.signInWithPhone(any))
          .thenAnswer((_) async => Right('verification-id'));
      return bloc;
    },
    act: (bloc) => bloc.add(SignInRequested('+1234567890')),
    expect: () => [
      AuthLoading(),
      AuthCodeSent('verification-id'),
    ],
  );
});
```

### **Widget Tests**

```dart
testWidgets('ReactionPicker shows all reactions', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ReactionPicker(
          onReactionSelected: (emoji) {},
        ),
      ),
    ),
  );
  
  expect(find.text('❤️'), findsOneWidget);
  expect(find.text('😂'), findsOneWidget);
  expect(find.text('😮'), findsOneWidget);
});
```

### **Integration Tests**

```dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  testWidgets('complete message flow with reaction', (tester) async {
    await tester.pumpWidget(MyApp());
    
    // Login
    await tester.enterText(find.byType(TextField), '+1234567890');
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    
    // Enter OTP
    await tester.enterText(find.byType(Pinput), '123456');
    await tester.pumpAndSettle();
    
    // Navigate to chat
    await tester.tap(find.text('John Doe'));
    await tester.pumpAndSettle();
    
    // Send message
    await tester.enterText(find.byType(TextField), 'Hello!');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    
    // Add reaction
    await tester.longPress(find.text('Hello!'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('❤️'));
    await tester.pumpAndSettle();
    
    // Verify reaction
    expect(find.text('❤️ 1'), findsOneWidget);
  });
}
```

---

## 📅 Detailed Timeline

### **Week 1-2: BLoC Migration**
- Mon-Tue: AuthCubit → AuthBloc
- Wed-Thu: ChatCubit → ChatBloc
- Fri: ContactsCubit → ContactsBloc
- Mon: Testing & bug fixes
- Tue: Documentation

### **Week 3-4: Quick Wins**
- Mon: Message Reactions
- Tue: Starred Messages
- Wed: Message Pinning
- Thu: Custom Wallpapers
- Fri: Read Receipts Control
- Mon-Tue: Testing & polish

### **Week 5-6: Core Messaging**
- Mon-Tue: Push Notifications
- Wed: Typing Indicators
- Thu-Fri: Voice Messages
- Mon: Message Forwarding
- Tue: Block & Report

### **Week 7-8: Search & Discovery**
- Mon-Tue: Message Search
- Wed: Media Gallery
- Thu: Contact Sync
- Fri: Message Scheduling
- Mon: Disappearing Messages
- Tue: Testing

### **Week 9-10: Social Features**
- Mon-Wed: Status/Stories
- Thu-Fri: Group Chats (Part 1)
- Mon-Tue: Group Chats (Part 2)
- Wed: Live Location
- Thu-Fri: Polls & Stickers

### **Week 11-12: Advanced**
- Mon-Tue: Chat Backup
- Wed-Thu: Multi-Device
- Fri-Mon: E2E Encryption
- Tue: Message Translation
- Wed: Broadcast Lists
- Thu-Fri: Testing

### **Week 13-16: Production**
- Week 13: Performance optimization
- Week 14: UI/UX polish & bug fixes
- Week 15: Beta testing & feedback
- Week 16: Final polish & deployment

---

## 📊 Progress Tracking

### **Metrics to Track:**
- [ ] Features completed: 0/20
- [ ] BLoCs migrated: 0/8
- [ ] Unit tests: 0/100
- [ ] Widget tests: 0/50
- [ ] Integration tests: 0/20
- [ ] Code coverage: 0%
- [ ] Performance score: 0/100

### **Weekly Reports:**
- Features completed this week
- Blockers encountered
- Next week's goals
- Risk assessment

---

## 🚀 Deployment Strategy

### **Beta Testing:**
1. Internal testing (Week 13)
2. Closed beta (Week 14)
3. Open beta (Week 15)
4. Production (Week 16)

### **Rollout Plan:**
1. Deploy to Firebase Hosting (Web)
2. TestFlight (iOS)
3. Google Play Internal Testing (Android)
4. Gradual rollout to 10% → 50% → 100%

---

## ✅ Success Criteria

- [ ] All 20 features implemented
- [ ] All Cubits converted to BLoCs
- [ ] 90%+ test coverage
- [ ] 0 critical bugs
- [ ] Performance score > 90
- [ ] User satisfaction > 4.5/5
- [ ] App store ready

---

**Last Updated:** December 3, 2025  
**Status:** Planning Complete - Ready to Execute! 🚀
