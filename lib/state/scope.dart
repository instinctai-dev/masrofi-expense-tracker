import 'package:flutter/widgets.dart';

import 'app_state.dart';

class AppScope extends InheritedWidget {
  final AppState app;
  const AppScope({super.key, required this.app, required super.child});

  static AppState of(BuildContext context) {
    final s = context.getInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'AppScope missing');
    return s!.app;
  }

  @override
  bool updateShouldNotify(AppScope old) => old.app != app;
}

extension AppCtx on BuildContext {
  AppState get app => AppScope.of(this);
}
