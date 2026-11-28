import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'state/app_state.dart';
import 'state/scope.dart';

class MasrofiApp extends StatelessWidget {
  final AppState app;
  const MasrofiApp({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      app: app,
      child: ListenableBuilder(
        listenable: app,
        builder: (context, _) => MaterialApp(
          title: 'مصروفي',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: app.themeMode,
          home: !app.loaded
              ? const Scaffold(body: SizedBox.shrink())
              : (app.inSession ? const Shell() : const WelcomeScreen()),
        ),
      ),
    );
  }
}
