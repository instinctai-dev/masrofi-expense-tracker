import 'dart:io';

import 'package:flutter/services.dart' show ByteData, FontLoader;

Future<void> loadFonts() async {
  Future<ByteData> bytes(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  final ar = FontLoader('NotoSansArabic');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    ar.addFont(bytes('assets/fonts/NotoSansArabic-$f.ttf'));
  }
  await ar.load();
  final la = FontLoader('NotoSans')
    ..addFont(bytes('assets/fonts/NotoSans-Regular.ttf'))
    ..addFont(bytes('assets/fonts/NotoSans-Bold.ttf'));
  await la.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? '${Platform.environment['HOME']}/flutter';
  final icons = FontLoader('MaterialIcons')
    ..addFont(bytes('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

