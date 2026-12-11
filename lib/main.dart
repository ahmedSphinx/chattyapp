import 'package:chattyapp/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/core/services/app_lifecycle_manager.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'core/constants/app_constants.dart';
import 'core/bloc/locale/locale_bloc.dart';
import 'core/bloc/theme/theme_bloc.dart';
import 'core/utils/app_shared_preferences.dart';
import 'core/routing/app_router.dart';
import 'app.dart';
import 'app_bloc_observer.dart';
import 'package:chattyapp/features/auth/presentation/bloc/auth_bloc.dart';
import 'firebase_options.dart';
import 'core/di/injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await EasyLocalization.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  await AppPreferences().init();

  // Initialize app lifecycle manager for background cleanup and sync
  di.sl<AppLifecycleManager>().initialize();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleBloc()),
        BlocProvider(create: (_) => ThemeBloc()),
        BlocProvider(create: (_) => di.sl<AuthBloc>()),
        BlocProvider(create: (_) => di.sl<ChatBloc>()),
        BlocProvider(create: (_) => di.sl<StatusBloc>()),
      ],
      child: EasyLocalization(
        supportedLocales: AppConstants.supportedLocales,
        path: 'assets/lang',
        fallbackLocale: const Locale('en'),
        child: MyApp(appRouter: AppRouter()),
      ),
    ),
  );
}
