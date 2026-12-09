import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unicgp/app/router.dart';
import 'package:unicgp/core/platform/harmony_card_data.dart';
import 'package:unicgp/core/platform/harmony_intents.dart';
import 'package:unicgp/core/platform/harmony_live_view_data.dart';
import 'package:unicgp/core/settings/app_settings.dart';
import 'package:unicgp/features/auth/application/auth_controller.dart';
import 'package:unicgp/features/demo/data/demo_store.dart';

final harmonyIntentControllerProvider =
    Provider<HarmonyIntentController>((ref) {
  final controller = HarmonyIntentController(ref);
  ref.onDispose(controller.dispose);
  return controller;
});

class HarmonyIntentController {
  HarmonyIntentController(this._ref) {
    HarmonyIntents.initialize(_openRoute);
    _ref.listen<AuthState>(authControllerProvider, (_, next) {
      if (next.status != AuthStatus.restoring && _pendingRoute != null) {
        final route = _pendingRoute!;
        _pendingRoute = null;
        _openRoute(route);
      }
      _syncSystemData();
    });
    _ref.listen<DemoStore>(demoStoreProvider, (_, __) => _syncSystemData());
    _ref.listen<AppSettings>(appSettingsProvider, (_, next) {
      _syncLiveView(next.liveViewEnabled);
    });
    _syncSystemData();
  }

  final Ref _ref;
  String? _pendingRoute;
  Timer? _syncDebounce;
  Future<void> _liveViewQueue = Future<void>.value();
  int _liveViewGeneration = 0;

  void _openRoute(String path) {
    if (_ref.read(authControllerProvider).status == AuthStatus.restoring) {
      _pendingRoute = path;
      return;
    }
    _ref.read(routerProvider).go(path);
  }

  void _syncSystemData() {
    _syncCard();
    _syncLiveView(_ref.read(appSettingsProvider).liveViewEnabled);
  }

  void _syncLiveView(bool enabled) {
    final generation = ++_liveViewGeneration;
    final data = harmonyLiveViewData(
          _ref.read(demoStoreProvider),
          _ref.read(authControllerProvider).session?.role,
        ) ??
        const {'id': 0};
    _liveViewQueue = _liveViewQueue.then((_) async {
      final result = await HarmonyIntents.syncLiveView(enabled, data);
      if (generation == _liveViewGeneration &&
          _ref.read(appSettingsProvider).liveViewEnabled != result.enabled) {
        _ref
            .read(appSettingsProvider.notifier)
            .setLiveViewEnabled(result.enabled);
      }
    });
  }

  void _syncCard() {
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 160), () {
      final data = HarmonyCardData.fromStore(
        _ref.read(demoStoreProvider),
        _ref.read(authControllerProvider).session?.role,
      );
      unawaited(HarmonyIntents.syncParcelCard(data.toMap()));
    });
  }

  void dispose() {
    _syncDebounce?.cancel();
    HarmonyIntents.dispose();
  }
}
