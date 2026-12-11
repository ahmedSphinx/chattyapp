import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chattyapp/core/services/app_logging_service.dart';

class AppBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    AppLogging.logInfo('🔍 Bloc Created: ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    AppLogging.logInfo('🔁 Bloc Change in ${bloc.runtimeType}: $change');
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    AppLogging.logError('❌ Bloc Error in ${bloc.runtimeType}: $error', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase bloc) {
    AppLogging.logInfo('🛑 Bloc Closed: ${bloc.runtimeType}');
    super.onClose(bloc);
  }
}
