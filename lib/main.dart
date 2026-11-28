import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db.dart';
import 'data/repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final app = AppState(Repository(db));
  await app.load();
  runApp(MasrofiApp(app: app));
}
