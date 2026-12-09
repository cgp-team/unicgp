import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.largeText = false,
    this.liveViewEnabled = false,
  });

  final ThemeMode themeMode;
  final bool largeText;
  final bool liveViewEnabled;

  AppSettings copyWith({
    ThemeMode? themeMode,
    bool? largeText,
    bool? liveViewEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      largeText: largeText ?? this.largeText,
      liveViewEnabled: liveViewEnabled ?? this.liveViewEnabled,
    );
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsController, AppSettings>(
  (ref) => AppSettingsController(),
);

class AppSettingsController extends StateNotifier<AppSettings> {
  AppSettingsController() : super(const AppSettings());

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setLargeText(bool enabled) {
    state = state.copyWith(largeText: enabled);
  }

  void setLiveViewEnabled(bool enabled) {
    state = state.copyWith(liveViewEnabled: enabled);
  }
}
