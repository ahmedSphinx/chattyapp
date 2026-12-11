# 🔄 Cubit to BLoC Migration Guide

> **Quick Reference for Converting Cubits to BLoCs**

---

## 📋 Migration Checklist

### **For Each Cubit:**
- [ ] Create event classes
- [ ] Create state classes (if not already done)
- [ ] Convert Cubit to BLoC
- [ ] Add event handlers
- [ ] Update UI to dispatch events
- [ ] Update dependency injection
- [ ] Write tests
- [ ] Remove old Cubit

---

## 🔄 Conversion Pattern

### **BEFORE (Cubit):**

```dart
// auth_cubit.dart
class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repository;
  
  AuthCubit(this._repository) : super(AuthInitial());
  
  Future<void> signIn(String phoneNumber) async {
    emit(AuthLoading());
    try {
      final result = await _repository.signInWithPhone(phoneNumber);
      result.fold(
        (failure) => emit(AuthError(failure.message)),
        (verificationId) => emit(AuthCodeSent(verificationId)),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  
  Future<void> verifyOtp(String verificationId, String otp) async {
    emit(AuthLoading());
    try {
      final result = await _repository.verifyOtp(verificationId, otp);
      result.fold(
        (failure) => emit(AuthError(failure.message)),
        (user) => emit(AuthAuthenticated(user)),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  
  Future<void> signOut() async {
    await _repository.signOut();
    emit(AuthInitial());
  }
}

// UI usage
context.read<AuthCubit>().signIn(phoneNumber);
```

---

### **AFTER (BLoC):**

```dart
// 1. Create Events (auth_event.dart)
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

// 2. States remain the same (auth_state.dart)
abstract class AuthState extends Equatable {
  const AuthState();
  
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthCodeSent extends AuthState {
  final String verificationId;
  
  const AuthCodeSent(this.verificationId);
  
  @override
  List<Object?> get props => [verificationId];
}

class AuthAuthenticated extends AuthState {
  final User user;
  
  const AuthAuthenticated(this.user);
  
  @override
  List<Object?> get props => [user];
}

class AuthUserInfoNeeded extends AuthState {}

class AuthError extends AuthState {
  final String message;
  
  const AuthError(this.message);
  
  @override
  List<Object?> get props => [message];
}

// 3. Create BLoC (auth_bloc.dart)
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;
  
  AuthBloc(this._repository) : super(AuthInitial()) {
    on<SignInRequested>(_onSignInRequested);
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
    on<SignOutRequested>(_onSignOutRequested);
    on<UpdateProfileRequested>(_onUpdateProfileRequested);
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
  
  Future<void> _onVerifyOtpRequested(
    VerifyOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final result = await _repository.verifyOtp(
        event.verificationId,
        event.otp,
      );
      result.fold(
        (failure) => emit(AuthError(failure.message)),
        (user) => emit(AuthAuthenticated(user)),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  
  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      await _repository.signOut();
      emit(AuthInitial());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
  
  Future<void> _onUpdateProfileRequested(
    UpdateProfileRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final result = await _repository.updateProfile(
        name: event.name,
        about: event.about,
        profilePic: event.profilePic,
      );
      result.fold(
        (failure) => emit(AuthError(failure.message)),
        (user) => emit(AuthAuthenticated(user)),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}

// 4. Update UI
// BEFORE:
context.read<AuthCubit>().signIn(phoneNumber);

// AFTER:
context.read<AuthBloc>().add(SignInRequested(phoneNumber));

// 5. Update Dependency Injection
// BEFORE:
sl.registerFactory(() => AuthCubit(sl()));

// AFTER:
sl.registerFactory(() => AuthBloc(sl()));

// 6. Update BlocProvider
// BEFORE:
BlocProvider(
  create: (_) => sl<AuthCubit>(),
  child: LoginScreen(),
)

// AFTER:
BlocProvider(
  create: (_) => sl<AuthBloc>(),
  child: LoginScreen(),
)
```

---

## 📝 Complete Example: ChatCubit → ChatBloc

### **Step 1: Create Events**

```dart
// chat_event.dart
abstract class ChatEvent extends Equatable {
  const ChatEvent();
  
  @override
  List<Object?> get props => [];
}

class LoadMessagesRequested extends ChatEvent {
  final String chatId;
  
  const LoadMessagesRequested(this.chatId);
  
  @override
  List<Object?> get props => [chatId];
}

class SendMessageRequested extends ChatEvent {
  final Message message;
  final Map<String, dynamic> chatData;
  
  const SendMessageRequested({
    required this.message,
    required this.chatData,
  });
  
  @override
  List<Object?> get props => [message, chatData];
}

class DeleteMessageRequested extends ChatEvent {
  final String messageId;
  final bool deleteForEveryone;
  
  const DeleteMessageRequested({
    required this.messageId,
    required this.deleteForEveryone,
  });
  
  @override
  List<Object?> get props => [messageId, deleteForEveryone];
}

class ReactToMessageRequested extends ChatEvent {
  final String messageId;
  final String emoji;
  
  const ReactToMessageRequested({
    required this.messageId,
    required this.emoji,
  });
  
  @override
  List<Object?> get props => [messageId, emoji];
}

class StarMessageRequested extends ChatEvent {
  final String messageId;
  final bool isStarred;
  
  const StarMessageRequested({
    required this.messageId,
    required this.isStarred,
  });
  
  @override
  List<Object?> get props => [messageId, isStarred];
}

class ForwardMessageRequested extends ChatEvent {
  final Message message;
  final List<String> recipientIds;
  
  const ForwardMessageRequested({
    required this.message,
    required this.recipientIds,
  });
  
  @override
  List<Object?> get props => [message, recipientIds];
}

class MarkMessagesAsReadRequested extends ChatEvent {
  final String chatId;
  final List<String> messageIds;
  
  const MarkMessagesAsReadRequested({
    required this.chatId,
    required this.messageIds,
  });
  
  @override
  List<Object?> get props => [chatId, messageIds];
}
```

### **Step 2: Create BLoC**

```dart
// chat_bloc.dart
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository _repository;
  StreamSubscription? _messagesSubscription;
  
  ChatBloc(this._repository) : super(ChatInitial()) {
    on<LoadMessagesRequested>(_onLoadMessagesRequested);
    on<SendMessageRequested>(_onSendMessageRequested);
    on<DeleteMessageRequested>(_onDeleteMessageRequested);
    on<ReactToMessageRequested>(_onReactToMessageRequested);
    on<StarMessageRequested>(_onStarMessageRequested);
    on<ForwardMessageRequested>(_onForwardMessageRequested);
    on<MarkMessagesAsReadRequested>(_onMarkMessagesAsReadRequested);
  }
  
  Future<void> _onLoadMessagesRequested(
    LoadMessagesRequested event,
    Emitter<ChatState> emit,
  ) async {
    emit(ChatLoading());
    
    await _messagesSubscription?.cancel();
    
    _messagesSubscription = _repository
        .getMessages(event.chatId)
        .listen((messages) {
      add(_MessagesUpdated(messages)); // Internal event
    });
  }
  
  Future<void> _onSendMessageRequested(
    SendMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.sendMessage(event.message, event.chatData);
      // Don't emit state - messages will update via stream
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  Future<void> _onDeleteMessageRequested(
    DeleteMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.deleteMessage(
        event.messageId,
        deleteForEveryone: event.deleteForEveryone,
      );
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  Future<void> _onReactToMessageRequested(
    ReactToMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.addReaction(event.messageId, event.emoji);
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  Future<void> _onStarMessageRequested(
    StarMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.toggleStarMessage(event.messageId, event.isStarred);
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  Future<void> _onForwardMessageRequested(
    ForwardMessageRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      for (final recipientId in event.recipientIds) {
        await _repository.forwardMessage(event.message, recipientId);
      }
      emit(ChatMessageForwarded());
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  Future<void> _onMarkMessagesAsReadRequested(
    MarkMessagesAsReadRequested event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _repository.markMessagesAsRead(event.chatId, event.messageIds);
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }
  
  @override
  Future<void> close() {
    _messagesSubscription?.cancel();
    return super.close();
  }
}

// Internal event for stream updates
class _MessagesUpdated extends ChatEvent {
  final List<Message> messages;
  
  const _MessagesUpdated(this.messages);
  
  @override
  List<Object?> get props => [messages];
}
```

### **Step 3: Update UI**

```dart
// chat_screen.dart

// BEFORE:
class ChatScreen extends StatefulWidget {
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ChatCubit>().loadMessages(widget.chatId);
  }
  
  void _sendMessage() {
    context.read<ChatCubit>().sendMessage(message, chatData);
  }
  
  void _deleteMessage(String messageId) {
    context.read<ChatCubit>().deleteMessage(messageId, deleteForEveryone: true);
  }
}

// AFTER:
class ChatScreen extends StatefulWidget {
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ChatBloc>().add(LoadMessagesRequested(widget.chatId));
  }
  
  void _sendMessage() {
    context.read<ChatBloc>().add(
      SendMessageRequested(
        message: message,
        chatData: chatData,
      ),
    );
  }
  
  void _deleteMessage(String messageId) {
    context.read<ChatBloc>().add(
      DeleteMessageRequested(
        messageId: messageId,
        deleteForEveryone: true,
      ),
    );
  }
  
  void _reactToMessage(String messageId, String emoji) {
    context.read<ChatBloc>().add(
      ReactToMessageRequested(
        messageId: messageId,
        emoji: emoji,
      ),
    );
  }
  
  void _starMessage(String messageId, bool isStarred) {
    context.read<ChatBloc>().add(
      StarMessageRequested(
        messageId: messageId,
        isStarred: isStarred,
      ),
    );
  }
}
```

---

## 🧪 Testing BLoCs

### **BLoC Test Setup:**

```dart
// pubspec.yaml
dev_dependencies:
  bloc_test: ^9.1.0
  mocktail: ^1.0.0

// chat_bloc_test.dart
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';

class MockChatRepository extends Mock implements ChatRepository {}

void main() {
  late ChatBloc bloc;
  late MockChatRepository repository;
  
  setUp(() {
    repository = MockChatRepository();
    bloc = ChatBloc(repository);
  });
  
  tearDown(() {
    bloc.close();
  });
  
  group('ChatBloc', () {
    test('initial state is ChatInitial', () {
      expect(bloc.state, ChatInitial());
    });
    
    blocTest<ChatBloc, ChatState>(
      'emits [ChatLoading, ChatLoaded] when LoadMessagesRequested is added',
      build: () {
        when(() => repository.getMessages(any()))
            .thenAnswer((_) => Stream.value([testMessage]));
        return bloc;
      },
      act: (bloc) => bloc.add(LoadMessagesRequested('chat-123')),
      expect: () => [
        ChatLoading(),
        ChatLoaded([testMessage]),
      ],
    );
    
    blocTest<ChatBloc, ChatState>(
      'emits ChatError when SendMessageRequested fails',
      build: () {
        when(() => repository.sendMessage(any(), any()))
            .thenThrow(Exception('Network error'));
        return bloc;
      },
      act: (bloc) => bloc.add(
        SendMessageRequested(
          message: testMessage,
          chatData: {},
        ),
      ),
      expect: () => [
        ChatError('Exception: Network error'),
      ],
    );
    
    blocTest<ChatBloc, ChatState>(
      'calls repository.addReaction when ReactToMessageRequested',
      build: () {
        when(() => repository.addReaction(any(), any()))
            .thenAnswer((_) async => {});
        return bloc;
      },
      act: (bloc) => bloc.add(
        ReactToMessageRequested(
          messageId: 'msg-123',
          emoji: '❤️',
        ),
      ),
      verify: (_) {
        verify(() => repository.addReaction('msg-123', '❤️')).called(1);
      },
    );
  });
}
```

---

## 📊 Migration Progress Tracker

### **BLoCs to Migrate:**

- [ ] **AuthCubit → AuthBloc**
  - [ ] Create events
  - [ ] Create BLoC
  - [ ] Update UI (5 screens)
  - [ ] Update DI
  - [ ] Write tests
  - [ ] Remove Cubit

- [ ] **ChatCubit → ChatBloc**
  - [ ] Create events
  - [ ] Create BLoC
  - [ ] Update UI (2 screens)
  - [ ] Update DI
  - [ ] Write tests
  - [ ] Remove Cubit

- [ ] **ContactsCubit → ContactsBloc**
  - [ ] Create events
  - [ ] Create BLoC
  - [ ] Update UI (1 screen)
  - [ ] Update DI
  - [ ] Write tests
  - [ ] Remove Cubit

---

## 💡 Best Practices

### **1. Event Naming:**
- Use past tense for events: `SignInRequested`, `MessageSent`
- Be specific: `LoadMessagesRequested` not `Load`
- Include context: `DeleteMessageRequested` not `Delete`

### **2. State Naming:**
- Use present tense: `AuthLoading`, `ChatLoaded`
- Include status: `Loading`, `Loaded`, `Error`
- Be descriptive: `AuthCodeSent` not `CodeSent`

### **3. Handler Naming:**
- Prefix with `_on`: `_onSignInRequested`
- Match event name: `SignInRequested` → `_onSignInRequested`

### **4. Error Handling:**
```dart
Future<void> _onEventRequested(
  EventRequested event,
  Emitter<State> emit,
) async {
  emit(Loading());
  try {
    final result = await _repository.doSomething();
    result.fold(
      (failure) => emit(Error(failure.message)),
      (data) => emit(Loaded(data)),
    );
  } catch (e) {
    emit(Error(e.toString()));
  }
}
```

### **5. Stream Subscriptions:**
```dart
class MyBloc extends Bloc<MyEvent, MyState> {
  StreamSubscription? _subscription;
  
  MyBloc() : super(Initial()) {
    on<LoadData>(_onLoadData);
  }
  
  Future<void> _onLoadData(event, emit) async {
    await _subscription?.cancel();
    _subscription = _repository.stream.listen((data) {
      add(_DataUpdated(data));
    });
  }
  
  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
```

---

## ✅ Verification Checklist

After migration, verify:

- [ ] All events are handled
- [ ] All states are emitted correctly
- [ ] UI updates properly
- [ ] No memory leaks (subscriptions closed)
- [ ] Tests pass
- [ ] No compilation errors
- [ ] No runtime errors
- [ ] Performance is maintained
- [ ] DevTools shows events properly

---

**Ready to migrate? Start with AuthCubit! 🚀**
