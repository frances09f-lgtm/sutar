import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutar/state/settings_store.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a fresh install starts at 360 a man', () async {
    final SettingsStore settings = SettingsStore();
    await settings.load();
    expect(settings.ratePerMan, 360);
  });

  test('the rate survives a restart', () async {
    final SettingsStore first = SettingsStore();
    await first.load();
    await first.setRatePerMan(425);
    expect(first.ratePerMan, 425);

    final SettingsStore second = SettingsStore();
    await second.load();
    expect(second.ratePerMan, 425);
  });

  test('a zero or negative rate is refused', () async {
    final SettingsStore settings = SettingsStore();
    await settings.load();
    await settings.setRatePerMan(0);
    expect(settings.ratePerMan, 360);
    await settings.setRatePerMan(-5);
    expect(settings.ratePerMan, 360);
  });

  test('the rate goes into the backup and comes back from it', () async {
    final SettingsStore settings = SettingsStore();
    await settings.load();
    await settings.setRatePerMan(380);
    expect(settings.toBackup()['rate_per_man'], '380');

    // A restored backup writes plain strings, so the loader must read them.
    SharedPreferences.setMockInitialValues(
        <String, Object>{'rate_per_man': '410'});
    final SettingsStore restored = SettingsStore();
    await restored.load();
    expect(restored.ratePerMan, 410);
  });
}
