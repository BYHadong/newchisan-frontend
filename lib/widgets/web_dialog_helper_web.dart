import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'web_dialog_helper_stub.dart'
    show DialogHistoryCoordinator, DialogHistoryEntry;

export 'web_dialog_helper_stub.dart'
    show DialogHistoryCoordinator, DialogHistoryEntry;

bool _listenerRegistered = false;

final DialogHistoryCoordinator _coordinator = DialogHistoryCoordinator(
  pushHistory: (id) {
    web.window.history.pushState(
      {'__newchisan_dialog': id}.jsify(),
      '',
      web.window.location.href,
    );
  },
  historyBack: () {
    web.window.history.back();
  },
);

void _ensurePopStateListener() {
  if (_listenerRegistered) return;
  _listenerRegistered = true;
  web.window.addEventListener(
    'popstate',
    ((web.Event event) {
      if (_coordinator.handlePopState()) {
        event.stopImmediatePropagation();
      }
    }).toJS,
    true.toJS,
  );
}

Future<T?> showWebDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useRootNavigator = true,
}) async {
  _ensurePopStateListener();
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  ModalRoute<dynamic>? capturedRoute;

  late final DialogHistoryEntry entry;
  entry = _coordinator.openDialog(() {
    final route = capturedRoute;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    } else if (navigator.canPop()) {
      navigator.pop();
    }
  });

  try {
    return await showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      useRootNavigator: useRootNavigator,
      builder: (dialogContext) {
        capturedRoute ??= ModalRoute.of(dialogContext);
        return builder(dialogContext);
      },
    );
  } finally {
    _coordinator.completeDialog(entry);
  }
}

Future<T?> showWebGeneralDialog<T>({
  required BuildContext context,
  required RoutePageBuilder pageBuilder,
  bool barrierDismissible = true,
  String? barrierLabel,
  Color barrierColor = const Color(0x80000000),
  Duration transitionDuration = const Duration(milliseconds: 200),
  RouteTransitionsBuilder? transitionBuilder,
  bool useRootNavigator = true,
}) async {
  _ensurePopStateListener();
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  ModalRoute<dynamic>? capturedRoute;

  late final DialogHistoryEntry entry;
  entry = _coordinator.openDialog(() {
    final route = capturedRoute;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    } else if (navigator.canPop()) {
      navigator.pop();
    }
  });

  try {
    return await showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: transitionDuration,
      transitionBuilder: transitionBuilder,
      useRootNavigator: useRootNavigator,
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        capturedRoute ??= ModalRoute.of(dialogContext);
        return pageBuilder(dialogContext, animation, secondaryAnimation);
      },
    );
  } finally {
    _coordinator.completeDialog(entry);
  }
}
