import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../constants/app_constants.dart';
import '../../utils/app_shared_preferences.dart';
import 'locale_event.dart';

part 'locale_state.dart';

class LocaleBloc extends Bloc<LocaleEvent, LocaleState> {
  LocaleBloc() : super(LocaleState(_getInitialLocale())) {
    on<ChangeLocaleEvent>(_onChangeLocale);
  }

  static Locale _getInitialLocale() {
    final savedLocale = AppPreferences().getData(AppConstants.localeKey);
    return savedLocale == 'ar' ? const Locale('ar') : const Locale('en');
  }

  Future<void> _onChangeLocale(
    ChangeLocaleEvent event,
    Emitter<LocaleState> emit,
  ) async {
    await AppPreferences().setData(AppConstants.localeKey, event.locale.languageCode);
    emit(LocaleState(event.locale));
  }

  /// Convenience method to match the old Cubit API
  void changeLocale(Locale newLocale) {
    add(ChangeLocaleEvent(newLocale));
  }
}
