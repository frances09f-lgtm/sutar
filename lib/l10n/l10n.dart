import 'mr.dart';

/// English is the default. Marathi is opt-in and persisted by [LanguageStore].
/// Every visible string is looked up through [t]; anything missing from the
/// Marathi table falls back to English, so a gap never breaks the UI.
class L10n {
  L10n._();

  static String lang = 'en';

  static bool get isMarathi => lang == 'mr';

  static void set(String value) => lang = value == 'mr' ? 'mr' : 'en';

  static String t(String en, [Map<String, String>? args]) {
    String out = (lang == 'mr' && mr.containsKey(en)) ? mr[en]! : en;
    if (args != null) {
      args.forEach((String key, String value) {
        out = out.replaceAll('{$key}', value);
      });
    }
    return out;
  }

  static bool has(String en) => mr.containsKey(en);
}
