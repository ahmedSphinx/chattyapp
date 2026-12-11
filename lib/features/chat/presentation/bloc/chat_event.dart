import 'package:equatable/equatable.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

// NOTE: ChatScreen and other widgets currently call methods directly on the
// ChatCubit. ChatBloc is introduced first with the same public API so the UI
// can be switched over gradually. Concrete events can be added here as part of
// a future refactor to fully event-driven flows.
