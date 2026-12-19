import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sutar/theme/app_theme.dart';
import 'package:sutar/widgets/tree_mark.dart';

import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Widget tile(TreeStyle style, double size, {required Gradient gradient}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      child: Center(
        child: TreeMark(
          size: size * 0.58,
          color: Colors.white,
          style: style,
          strokeWidth: 1.8,
        ),
      ),
    );
  }

  testWidgets('logo sheet', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 520);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final LinearGradient blue = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[AppPalette.light.blue, AppPalette.light.blueDark],
    );
    const LinearGradient navy = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFF16233A), Color(0xFF0B1220)],
    );
    const LinearGradient green = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[Color(0xFF0F766E), Color(0xFF134E4A)],
    );

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('SUTAR - logo options',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF101828))),
              const SizedBox(height: 4),
              const Text('Same mark in the app header and as the launcher icon. Pick one.',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Color(0xFF667085))),
              const SizedBox(height: 22),
              Row(
                children: <Widget>[
                  for (final List<Object> opt in <List<Object>>[
                    <Object>['A', TreeStyle.branch, blue],
                    <Object>['B', TreeStyle.canopy, navy],
                    <Object>['C', TreeStyle.rings, green],
                  ])
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          tile(opt[1] as TreeStyle, 96, gradient: opt[2] as Gradient),
                          const SizedBox(height: 8),
                          Text(opt[0] as String,
                              style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF101828))),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Text('At real icon size',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF667085))),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  for (final List<Object> opt in <List<Object>>[
                    <Object>[TreeStyle.branch, blue],
                    <Object>[TreeStyle.canopy, navy],
                    <Object>[TreeStyle.rings, green],
                  ]) ...<Widget>[
                    tile(opt[0] as TreeStyle, 56, gradient: opt[1] as Gradient),
                    tile(opt[0] as TreeStyle, 40, gradient: opt[1] as Gradient),
                    tile(opt[0] as TreeStyle, 28, gradient: opt[1] as Gradient),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/logo_options.png'));
  });

  testWidgets('icon master', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(512, 512);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final LinearGradient blue = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[AppPalette.light.blue, AppPalette.light.blueDark],
    );
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: tile(TreeStyle.branch, 512, gradient: blue),
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/icon_master.png'));
  });
}
