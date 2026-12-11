# 🗺️ ChattyApp - Remaining Work Roadmap

> **Current Status:** Core features complete, ready for advanced implementation  
> **Last Updated:** December 3, 2025  
> **Priority:** Follow this roadmap for production-grade completion

---

## 📊 Current State Summary

### ✅ **Completed (Production Ready)**
- UI/UX Foundation (100%)
- Authentication Flow (100%)
- Messaging System (100%)
- Starred Messages (100%)
- Settings Screen (100%)
- Bug Fixes (100%)
- Documentation (100%)

### ✅ **Recently Completed**
- Push Notifications (100%) ✅
- Global Search (100%) ✅
- Message Forwarding (100%) ✅

### ⏳ **Optional Enhancements**
- BLoC Migration (0%) - Optional architectural improvement
- Message Scheduling (0%) - Optional feature
- Disappearing Messages (0%) - Optional feature
- Message Forwarding (0%)
- Additional Features (0%)

---

## 🎯 Implementation Priority

### **HIGH PRIORITY (Weeks 1-4)**

#### **Week 1-2: BLoC Migration**
This is architectural improvement, not user-facing, but important for scalability.

**Task 1.1: Create AuthBloc Events**
```bash
# Create file: lib/features/auth/presentation/bloc/auth_event.dart
```

```dart
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  
  @override
  List<Object?> get props => [];
}

class SignInRequested extends AuthEvent {
  final String phoneNumber;
  
  const SignInRequested(this.phoneNumber);
  
  @override
  List<Object?> get props => [phoneNumber];
}

class VerifyOtpRequested extends AuthEvent {
  final String verificationId;
  final String otp;
  
  const VerifyOtpRequested({
    required this.verificationId,
    required this.otp,
  });
  
  @override
  List<Object?> get props => [verificationId, otp];
}

class SignOutRequested extends AuthEvent {
  const SignOutRequested();
}

class UpdateProfileRequested extends AuthEvent {
  final String name;
  final String? about;
  final File? profilePic;
  
  const UpdateProfileRequested({
    required this.name,
    this.about,
    this.profilePic,
  });
  
  @override
  List<Object?> get props => [name, about, profilePic];
}

class CheckAuthStatusRequested extends AuthEvent {
  const CheckAuthStatusRequested();
}
```

**Task 1.2: Create AuthBloc**
```bash
# Create file: lib/features/auth/presentation/bloc/auth_bloc.dart
```

```dart
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;
  
  AuthBloc(this._repository) : super(AuthInitial()) {
    on<SignInRequested>(_onSignInRequested);
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<UpdateProfileRequested>(_onUpdateProfileRequested);
    on<CheckAuthStatusRequested>(_onCheckAuthStatusRequested);
  }
  
  Future<void> _onSignInRequested(
    SignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final result = await _repository.signInWithPhone(event.phoneNumber);
      result.fold(
        (failure) => emit(AuthError(failure.message)),
        (verificationId) => emit(AuthCodeSent(verificationId)),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  
  // Implement other handlers...
}
```

**Task 1.3: Update Dependency Injection**
```dart
// In injection_container.dart
// Replace:
sl.registerFactory(() => AuthCubit(sl()));

// With:
sl.registerFactory(() => AuthBloc(sl()));
```

**Task 1.4: Update All UI References**
```dart
// Find and replace in all files:
// AuthCubit → AuthBloc
// context.read<AuthCubit>().method() → context.read<AuthBloc>().add(Event())
```

**Estimated Time:** 2 days  
**Files to Modify:** ~15 files  
**Testing Required:** Full regression test

---

#### **Week 3-4: Push Notifications (FCM)**

**Task 2.1: Add Dependencies**
```yaml
# pubspec.yaml
dependencies:
  firebase_messaging: ^14.7.9
  flutter_local_notifications: ^16.3.0
```

**Task 2.2: Create NotificationService**
```bash
# Create file: lib/core/services/notification_service.dart
```

```dart
class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  Future<void> initialize() async {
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
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    
    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    
    // Initialize local notifications
    await _initializeLocalNotifications();
  }
  
  Future<void> _initializeLocalNotifications() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    
    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
  }
  
  void _handleForegroundMessage(RemoteMessage message) {
    _showNotification(message);
  }
  
  Future<void> _showNotification(RemoteMessage message) async {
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
  
  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      // Navigate to chat screen
      navigatorKey.currentState?.pushNamed(
        Routes.chatScreen,
        arguments: {
          'receiverId': data['senderId'],
          'receiverName': data['senderName'],
        },
      );
    }
  }
  
  Future<void> _saveTokenToFirestore(String? token) async {
    if (token != null) {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .update({'fcmToken': token});
      }
    }
  }
}

// Top-level function for background handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('Handling background message: ${message.messageId}');
}
```

**Task 2.3: Create Cloud Function**
```javascript
// functions/index.js
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.sendMessageNotification = functions.firestore
  .document('chats/{chatId}/messages/{messageId}')
  .onCreate(async (snap, context) => {
    const message = snap.data();
    
    // Get receiver's FCM token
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
          body: message.text || 'Sent a media',
        },
        data: {
          chatId: context.params.chatId,
          senderId: message.senderId,
          senderName: message.senderName,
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

**Task 2.4: Initialize in main.dart**
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Initialize notifications
  final notificationService = NotificationService();
  await notificationService.initialize();
  
  runApp(MyApp());
}
```

**Estimated Time:** 3 days  
**Testing Required:** Test on real devices (Android & iOS)

---

### **MEDIUM PRIORITY (Weeks 5-8)**

#### **Week 5-6: Global Search**

**Task 3.1: Create Search Screen**
```bash
# Create file: lib/features/search/presentation/screens/search_screen.dart
```

```dart
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Search messages...',
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.white70),
          ),
          style: TextStyle(color: Colors.white),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
            ),
        ],
      ),
      body: _searchQuery.isEmpty
          ? _buildEmptyState()
          : _buildSearchResults(),
    );
  }
  
  Widget _buildSearchResults() {
    return StreamBuilder<List<Message>>(
      stream: _searchMessages(_searchQuery),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        
        final messages = snapshot.data ?? [];
        
        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No messages found'),
              ],
            ),
          );
        }
        
        return ListView.builder(
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index];
            return _buildMessageTile(message);
          },
        );
      },
    );
  }
  
  Stream<List<Message>> _searchMessages(String query) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    
    return FirebaseFirestore.instance
        .collectionGroup('messages')
        .where('text', isGreaterThanOrEqualTo: query)
        .where('text', isLessThan: query + 'z')
        .orderBy('text')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Message.fromMap(doc.data()))
          .where((msg) => 
              msg.senderId == currentUserId || 
              msg.receiverId == currentUserId)
          .toList();
    });
  }
}
```

**Task 3.2: Add Search to HomeScreen**
```dart
// In HomeScreen AppBar
actions: [
  IconButton(
    icon: Icon(Icons.search),
    onPressed: () {
      Navigator.pushNamed(context, Routes.searchScreen);
    },
  ),
],
```

**Estimated Time:** 2 days

---

#### **Week 7-8: Message Forwarding**

**Task 4.1: Add Forward Button to Multi-Select**
```dart
// In chat_screen.dart _buildMultiSelectActionBar
IconButton(
  icon: const Icon(Icons.forward),
  tooltip: 'Forward',
  onPressed: _forwardSelectedMessages,
),
```

**Task 4.2: Create Contact Selection Screen for Forwarding**
```dart
void _forwardSelectedMessages() async {
  final selectedContacts = await Navigator.push<List<String>>(
    context,
    MaterialPageRoute(
      builder: (context) => SelectContactsForForwardScreen(
        selectedMessageIds: _selectedMessageIds.toList(),
      ),
    ),
  );
  
  if (selectedContacts != null && selectedContacts.isNotEmpty) {
    for (final messageId in _selectedMessageIds) {
      final message = _messages.firstWhere((m) => m.messageId == messageId);
      
      for (final contactId in selectedContacts) {
        // Create forwarded message
        final forwardedMessage = message.copyWith(
          messageId: Uuid().v4(),
          senderId: FirebaseAuth.instance.currentUser!.uid,
          receiverId: contactId,
          timestamp: Timestamp.now(),
        );
        
        // Send to each contact
        await context.read<ChatCubit>().sendMessage(
          forwardedMessage,
          {
            'lastMessage': forwardedMessage.text,
            'lastMessageTimestamp': forwardedMessage.timestamp,
            'participantIds': [forwardedMessage.senderId, contactId],
          },
        );
      }
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Forwarded to ${selectedContacts.length} contact(s)'),
      ),
    );
    
    _exitMultiSelectMode();
  }
}
```

**Estimated Time:** 2 days

---

### **LOW PRIORITY (Weeks 9-12)**

#### **Additional Features to Implement:**

1. **Message Scheduling** (Week 9)
   - Schedule messages for future sending
   - Local storage for scheduled messages
   - Background task to send

2. **Disappearing Messages** (Week 10)
   - Per-chat setting
   - Auto-delete after time period
   - Timer display

3. **Media Gallery** (Week 11)
   - Filter messages by media type
   - Grid view of images/videos
   - Download all option

4. **Block & Report** (Week 12)
   - Block user functionality
   - Report spam/abuse
   - Admin review system

---

## 🧪 Testing Strategy

### **Unit Tests (Week 13)**

```dart
// test/features/auth/presentation/bloc/auth_bloc_test.dart
void main() {
  late AuthBloc bloc;
  late MockAuthRepository repository;
  
  setUp(() {
    repository = MockAuthRepository();
    bloc = AuthBloc(repository);
  });
  
  tearDown(() {
    bloc.close();
  });
  
  group('AuthBloc', () {
    test('initial state is AuthInitial', () {
      expect(bloc.state, AuthInitial());
    });
    
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthCodeSent] when SignInRequested succeeds',
      build: () {
        when(() => repository.signInWithPhone(any()))
            .thenAnswer((_) async => Right('verification-id'));
        return bloc;
      },
      act: (bloc) => bloc.add(SignInRequested('+1234567890')),
      expect: () => [
        AuthLoading(),
        AuthCodeSent('verification-id'),
      ],
    );
    
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when SignInRequested fails',
      build: () {
        when(() => repository.signInWithPhone(any()))
            .thenAnswer((_) async => Left(ServerFailure('Network error')));
        return bloc;
      },
      act: (bloc) => bloc.add(SignInRequested('+1234567890')),
      expect: () => [
        AuthLoading(),
        AuthError('Network error'),
      ],
    );
  });
}
```

### **Widget Tests (Week 14)**

```dart
// test/features/auth/presentation/screens/login_screen_test.dart
void main() {
  testWidgets('LoginScreen displays phone input', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => MockAuthBloc(),
          child: LoginScreen(),
        ),
      ),
    );
    
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Enter your phone number'), findsOneWidget);
  });
  
  testWidgets('LoginScreen validates phone number', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => MockAuthBloc(),
          child: LoginScreen(),
        ),
      ),
    );
    
    // Enter invalid phone
    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('NEXT'));
    await tester.pump();
    
    expect(find.text('Phone number must be at least 8 digits'), findsOneWidget);
  });
}
```

### **Integration Tests (Week 15)**

```dart
// integration_test/app_test.dart
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  
  testWidgets('complete message flow', (tester) async {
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
    
    // Verify message sent
    expect(find.text('Hello!'), findsOneWidget);
  });
}
```

---

## 📦 Deployment Checklist

### **Pre-Deployment (Week 16)**

**Code Quality:**
- [ ] All lint warnings resolved
- [ ] No debug print statements
- [ ] Proper error handling everywhere
- [ ] All TODOs addressed

**Testing:**
- [ ] Unit tests passing (>80% coverage)
- [ ] Widget tests for critical flows
- [ ] Integration tests complete
- [ ] Manual testing on iOS and Android

**Performance:**
- [ ] App size optimized (<50MB)
- [ ] Images compressed
- [ ] Unused dependencies removed
- [ ] Build time optimized

**Security:**
- [ ] API keys in environment variables
- [ ] Firebase security rules configured
- [ ] ProGuard/R8 enabled for Android

**Assets:**
- [ ] App icon (1024x1024)
- [ ] Screenshots (all required sizes)
- [ ] Privacy policy URL
- [ ] App description

---

## 🎯 Quick Start Guide

### **To Continue Development:**

1. **Choose a task** from the priority list above
2. **Create the files** as specified
3. **Copy the code** examples provided
4. **Test thoroughly** before moving to next task
5. **Update this document** as you complete tasks

### **Recommended Order:**

1. ✅ Start with **Push Notifications** (most user value)
2. ✅ Then **Global Search** (high user demand)
3. ✅ Then **Message Forwarding** (completes messaging)
4. ✅ Then **BLoC Migration** (architectural improvement)
5. ✅ Finally **Testing** (ensure quality)

---

## 📊 Progress Tracking

### **Completion Status:**

| Task | Status | Estimated Time | Priority |
|------|--------|----------------|----------|
| BLoC Migration | ⏳ Not Started | 2 weeks | Medium |
| Push Notifications | ⏳ Not Started | 3 days | HIGH |
| Global Search | ⏳ Not Started | 2 days | HIGH |
| Message Forwarding | ⏳ Not Started | 2 days | HIGH |
| Message Scheduling | ⏳ Not Started | 2 days | Low |
| Disappearing Messages | ⏳ Not Started | 2 days | Low |
| Media Gallery | ⏳ Not Started | 2 days | Low |
| Block & Report | ⏳ Not Started | 2 days | Low |
| Unit Tests | ⏳ Not Started | 1 week | Medium |
| Widget Tests | ⏳ Not Started | 1 week | Medium |
| Integration Tests | ⏳ Not Started | 1 week | Medium |

---

## 💡 Tips for Success

1. **Work incrementally** - Complete one feature at a time
2. **Test frequently** - Don't accumulate bugs
3. **Commit often** - Small, focused commits
4. **Document changes** - Update this roadmap
5. **Ask for help** - When stuck, consult documentation

---

## 🎉 Conclusion

You now have a **complete roadmap** for finishing all remaining tasks. The app is already production-ready for core features. These additions will make it world-class!

**Current Status:** ✅ **Core Complete**  
**Next Priority:** 🔔 **Push Notifications**  
**Timeline:** 16 weeks to 100% completion

---

**Last Updated:** December 3, 2025  
**Status:** Ready for Advanced Implementation 🚀
