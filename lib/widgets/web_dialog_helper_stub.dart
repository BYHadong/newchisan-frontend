import 'package:flutter/material.dart';

class DialogHistoryEntry {
  DialogHistoryEntry({
    required this.id,
    required this.close,
  });

  final int id;
  final VoidCallback close;
  bool closedByPopState = false;
}

class DialogHistoryCoordinator {
  DialogHistoryCoordinator({
    required void Function(int id) pushHistory,
    required VoidCallback historyBack,
  })  : _pushHistory = pushHistory,
        _historyBack = historyBack;

  final void Function(int id) _pushHistory;
  final VoidCallback _historyBack;

  int _nextId = 1;
  int _syntheticBackIgnoreCount = 0;
  final List<DialogHistoryEntry> _openEntries = [];

  int get openCount => _openEntries.length;
  int get syntheticBackIgnoreCount => _syntheticBackIgnoreCount;

  DialogHistoryEntry openDialog(VoidCallback close) {
    final id = _nextId++;
    final entry = DialogHistoryEntry(id: id, close: close);
    _openEntries.add(entry);
    _pushHistory(id);
    return entry;
  }

  /// Returns `true` when the `popstate` event was consumed by this coordinator
  /// and should not propagate to Flutter Web's router.
  bool handlePopState() {
    if (_syntheticBackIgnoreCount > 0) {
      _syntheticBackIgnoreCount--;
      return true;
    }
    if (_openEntries.isNotEmpty) {
      final top = _openEntries.removeLast();
      top.closedByPopState = true;
      top.close();
      return true;
    }
    return false;
  }

  void completeDialog(DialogHistoryEntry entry) {
    _openEntries.remove(entry);
    if (!entry.closedByPopState) {
      _syntheticBackIgnoreCount++;
      _historyBack();
    }
  }
}

Future<T?> showWebDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useRootNavigator = true,
}) {
  return showDialog<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    useRootNavigator: useRootNavigator,
  );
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
}) {
  return showGeneralDialog<T>(
    context: context,
    pageBuilder: pageBuilder,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: barrierColor,
    transitionDuration: transitionDuration,
    transitionBuilder: transitionBuilder,
    useRootNavigator: useRootNavigator,
  );
}
