import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled fonts so widget tests measure text like a real device.
Future<void> loadAppFonts() async {
  final FontLoader inter = FontLoader('Inter');
  for (final String weight in <String>['400', '500', '600', '700', '800']) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
  }
  await inter.load();

  try {
    final FontLoader icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  } catch (_) {
    // icon font is optional; icons fall back to boxes when it is unavailable
  }

  final FontLoader noto = FontLoader('NotoSansDevanagari');
  for (final String weight in <String>['400', '600', '700']) {
    noto.addFont(rootBundle.load('assets/fonts/NotoSansDevanagari-$weight.ttf'));
  }
  await noto.load();
}
