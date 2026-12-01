import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:judah/core/i18n/strings.dart';
import 'package:judah/core/theme/app_theme.dart';

void main() {
  setUp(() => L10n.amharic = false);
  tearDown(() => L10n.amharic = false);

  test('tr returns English when Amharic is off', () {
    L10n.amharic = false;
    expect(tr('Sales'), 'Sales');
  });

  test('tr returns Amharic when on, falls back for unknown keys', () {
    L10n.amharic = true;
    expect(tr('Sales'), 'ሽያጭ');
    expect(tr('Reports'), 'ሪፖርቶች');
    // A string with no translation falls back to the English source.
    expect(tr('Some untranslated product name'), 'Some untranslated product name');
  });

  testWidgets('a widget re-reads tr() when the flag flips', (tester) async {
    Widget frame() => MaterialApp(
          home: Scaffold(body: Text(tr('Settings'))),
        );

    L10n.amharic = false;
    await tester.pumpWidget(frame());
    expect(find.text('Settings'), findsOneWidget);

    L10n.amharic = true;
    await tester.pumpWidget(frame());
    expect(find.text('ቅንብሮች'), findsOneWidget);
  });

  test('theme text styles carry the Ethiopic font fallback', () {
    // Without this, Amharic glyphs would render as tofu on Latin fonts.
    expect(AppTheme.light.textTheme.bodyMedium!.fontFamilyFallback,
        contains('NotoSerifEthiopic'));
  });
}
