import 'package:chattyapp/features/auth/domain/entities/user.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
// Import ChangePasswordScreen
import 'package:chattyapp/features/auth/presentation/screens/edit_profile_screen.dart'; // Import EditProfileScreen
import 'package:chattyapp/features/auth/presentation/screens/login_screen.dart';
import 'package:chattyapp/features/auth/presentation/screens/otp_screen.dart';
import 'package:chattyapp/features/auth/presentation/screens/profile_screen.dart'; // Import ProfileScreen
import 'package:chattyapp/features/auth/presentation/screens/user_info_screen.dart';
import 'package:chattyapp/features/auth/presentation/screens/welcome_screen.dart';
import 'package:chattyapp/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:chattyapp/features/contacts/presentation/screens/select_contacts_screen.dart';
import 'package:chattyapp/features/home/presentation/screens/home_screen.dart';
import 'package:chattyapp/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:chattyapp/features/chat/presentation/screens/starred_messages_screen.dart';
import 'package:chattyapp/features/chat/presentation/screens/block_report_screen.dart';
import 'package:chattyapp/features/chat/presentation/screens/media_gallery_screen.dart';
import 'package:chattyapp/features/chat/presentation/screens/disappearing_messages_screen.dart';
import 'package:chattyapp/features/chat/presentation/screens/schedule_message_screen.dart';
import 'package:chattyapp/features/search/presentation/screens/search_screen.dart';
import 'package:chattyapp/features/settings/presentation/screens/settings_screen.dart';
import 'package:chattyapp/features/splash/presentation/screens/splash_screen.dart';
import 'package:chattyapp/features/status/presentation/screens/create_text_status_screen.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/chat/presentation/bloc/chat_bloc.dart';
import '../../features/chat/presentation/screens/chat_screen.dart';
import '../../features/status/domain/entities/status_item.dart';
import '../../features/status/presentation/screens/status_preview_screen.dart';
import '../di/injection_container.dart';
import 'routes.dart';

class AppRouter {
  Route? generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.splashScreen:
        return _createRoute(const SplashScreen());
      case Routes.onBoardingScreen:
        return _createRoute(const OnboardingScreen());
      case Routes.homeScreen:
        return _createRoute(const HomeScreen());
      case Routes.welcomeScreen:
        return _createRoute(const WelcomeScreen());
      case Routes.loginScreen:
        return _createRoute(
          BlocProvider(create: (_) => sl<AuthBloc>(), child: const LoginScreen()),
        );
      case Routes.otpScreen:
        final args = settings.arguments as Map<String, dynamic>;
        final verificationId = args['verificationId'] as String;
        final phoneNumber = args['phoneNumber'] as String;
        return _createRoute(
          BlocProvider(
            create: (_) => sl<AuthBloc>(),
            child: OtpScreen(verificationId: verificationId, phoneNumber: phoneNumber),
          ),
        );
      case Routes.userInfoScreen:
        return _createRoute(
          BlocProvider(create: (_) => sl<AuthBloc>(), child: const UserInfoScreen()),
        );
      case Routes.selectContactsScreen:
        return _createRoute(
          BlocProvider(create: (_) => sl<ContactsBloc>(), child: const SelectContactsScreen()),
        );
      case Routes.profileScreen: // New case for ProfileScreen
        return _createRoute(
          BlocProvider(create: (_) => sl<AuthBloc>(), child: const ProfileScreen()),
        );
      case Routes.editProfileScreen: // New case for EditProfileScreen
        final args = settings.arguments as Map<String, dynamic>;

        final user = args['user'] as User;

        return _createRoute(
          BlocProvider(create: (_) => sl<AuthBloc>(), child: EditProfileScreen(user: user)),
        );

      case Routes.settingsScreen:
        return _createRoute(
          BlocProvider(create: (_) => sl<AuthBloc>(), child: const SettingsScreen()),
        );
      case Routes.starredMessagesScreen:
        return _createRoute(
          MultiBlocProvider(providers: [BlocProvider<ChatBloc>.value(value: sl<ChatBloc>()), BlocProvider<AuthBloc>(create: (_) => sl<AuthBloc>())], child: const StarredMessagesScreen()),
        );
      case Routes.searchScreen:
        return _createRoute(const SearchScreen());
      case Routes.blockReportScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _createRoute(
          BlockReportScreen(userId: args['userId'] as String, userName: args['userName'] as String),
        );
      case Routes.mediaGalleryScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _createRoute(
          MediaGalleryScreen(chatId: args['chatId'] as String, receiverName: args['receiverName'] as String),
        );
      case Routes.disappearingMessagesScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _createRoute(
          DisappearingMessagesScreen(chatId: args['chatId'] as String, receiverName: args['receiverName'] as String),
        );
      case Routes.scheduleMessageScreen:
        final args = settings.arguments as Map<String, dynamic>;
        return _createRoute(
          ScheduleMessageScreen(receiverId: args['receiverId'] as String, receiverName: args['receiverName'] as String),
        );
      case Routes.chatScreen:
        final args = settings.arguments as Map<String, dynamic>;
        final receiverId = args['receiverId'] as String;
        final receiverName = args['receiverName'] as String;
        return _createRoute(
          MultiBlocProvider(
            providers: [BlocProvider(create: (_) => sl<ChatBloc>()), BlocProvider<AuthBloc>(create: (_) => sl<AuthBloc>())],
            child: ChatScreen(receiverId: receiverId, receiverName: receiverName, otherParticipantProfilePic: args['receiverProfilePic'] as String),
          ),
        );
      case Routes.previewUserStatus:
        final args = settings.arguments as Map<String, dynamic>;
        final statusItem = args['statusItem'] as StatusItem;
        return _createRoute(
          BlocProvider(
            create: (_) => sl<StatusBloc>(),
            child: StatusPreviewScreen(statusItem: statusItem),
          ),
        );

      case Routes.createTextStatusScreen:
        return _createRoute(
          BlocProvider(create: (_) => sl<StatusBloc>(), child: const CreateTextStatusScreen()),
        );

      // ignore: dead_code
      // return null;
    }
    return null;
  }

  PageRouteBuilder _createRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
    );
  }
}
