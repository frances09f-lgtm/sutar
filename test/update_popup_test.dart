import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutar/app.dart';
import 'package:sutar/data/updater.dart';
import 'package:sutar/models/customer.dart';
import 'package:sutar/models/ledger_transaction.dart';
import 'package:sutar/state/ledger_store.dart';
import 'package:sutar/state/settings_store.dart';
import 'package:sutar/widgets/update_dialog.dart';

import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('update popup shows the published version', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    Updater.debugSetCurrentVersion('1.0.0');

    // The body below is the file published at Updater.feedUrl; the sandbox
    // proxy blocks raw.githubusercontent from inside the test runner.
    Updater.debugFeedBody = '''{
  "version": "1.0.1",
  "notes": "- In-app updates: Check for updates in Settings, and a popup when a newer build exists.\\n- Fresh start: no demo customers, the app opens empty on the phone and in the cloud.\\n- Empty states on Home, Pending and Summary until the first customer is added.\\n- Supabase sync with a quiet Synced indicator under the shop name.",
  "url": "https://raw.githubusercontent.com/frances09f-lgtm/sutar-releases/main/SUTAR.apk",
  "size": 9818450
}''';
    UpdateInfo? info;
    await tester.runAsync(() async {
      info = await Updater.check(ignoreThrottle: true);
    });
    expect(info, isNotNull, reason: 'the published feed must offer a newer build');
    expect(info!.version, '1.0.1');
    expect(info!.downloadUrl.endsWith('SUTAR.apk'), isTrue);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final LedgerStore empty = LedgerStore(
      customers: <Customer>[],
      transactions: <LedgerTransaction>[],
    );
    await tester.pumpWidget(SutarApp(store: empty, settings: SettingsStore()));
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(find.byType(Scaffold).first);
    showUpdateDialog(context, info!);
    await tester.pumpAndSettle();

    expect(find.textContaining('1.0.1'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/26_update_popup.png'),
    );
  });
}
