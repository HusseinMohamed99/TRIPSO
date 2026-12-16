import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tripso/shared/services/deep_link.dart';

/// app_links queues launch intents for its stream. Reading getInitialLink as
/// well would process that same intent twice. Keep the latest valid target
/// until Splash has installed the route that replaces the startup stack.
class StartupLinks extends NavigatorObserver {
  StartupLinks({required this.startRoutes, required this.open});

  final Set<String> startRoutes;
  final Future<void> Function(DeepLinkTarget) open;
  DeepLinkTarget? _pending;
  bool _ready = false;

  void receive(Uri uri) {
    final target = TripsoDeepLink.parse(uri);
    if (target == null || target.kind == DeepLinkKind.home) return;
    if (_ready) {
      unawaited(open(target));
    } else {
      _pending = target;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_ready || !startRoutes.contains(route.settings.name)) return;
    // Wait for Navigator to finish its mutation before pushing another route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_ready || navigator == null) return;
      _ready = true;
      final target = _pending;
      _pending = null;
      if (target != null) unawaited(open(target));
    });
  }
}
