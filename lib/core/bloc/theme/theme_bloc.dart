import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../constants/app_constants.dart';
import '../../utils/app_shared_preferences.dart';
import 'theme_event.dart';

part 'theme_state.dart';

class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  ThemeBloc() : super(ThemeState(_getInitialTheme())) {
    on<ChangeThemeEvent>(_onChangeTheme);
  }

  static ThemeMode _getInitialTheme() {
    final savedTheme = AppPreferences().getData(AppConstants.themeKey);
    if (savedTheme == 'dark') return ThemeMode.dark;
    if (savedTheme == 'light') return ThemeMode.light;
    return ThemeMode.system;
  }

  Future<void> _onChangeTheme(
    ChangeThemeEvent event,
    Emitter<ThemeState> emit,
  ) async {
    await AppPreferences().setData(AppConstants.themeKey, event.themeMode.name);
    emit(ThemeState(event.themeMode));
  }

  /// Convenience method to match the old Cubit API
  void changeTheme(ThemeMode newTheme) {
    add(ChangeThemeEvent(newTheme));
  }
}
