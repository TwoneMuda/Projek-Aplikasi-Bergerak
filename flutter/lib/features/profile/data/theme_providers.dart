import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:laporin/core/storage/key_value_storage.dart';

class ThemeController extends AsyncNotifier<ThemeMode> {
  static const storageKey = 'laporin.settings.theme';

  @override
  Future<ThemeMode> build() async {
    final raw = await ref.watch(storageProvider).read(storageKey);
    for (final mode in ThemeMode.values) {
      if (mode.name == raw) {
        return mode;
      }
    }
    return ThemeMode.system;
  }

  Future<void> setTheme(ThemeMode mode) async {
    await ref.read(storageProvider).write(storageKey, mode.name);
    state = AsyncData(mode);
  }
}

final themeControllerProvider =
    AsyncNotifierProvider<ThemeController, ThemeMode>(ThemeController.new);
