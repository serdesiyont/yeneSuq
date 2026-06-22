// Deterministic tests for the UI primitives that don't require platform
// plugins (a full app boot needs sqflite/path_provider, unavailable here).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:judah/core/utils/money.dart';
import 'package:judah/core/widgets/status_chip.dart';

void main() {
  test('Money formats as Br with grouping and no decimals', () {
    expect(Money.format(1240), 'Br 1,240');
    expect(Money.format(5), 'Br 5');
    expect(Money.format(0), 'Br 0');
  });

  testWidgets('StatusChip renders its label', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: StatusChip.inStock(12))),
    );
    expect(find.text('12 in stock'), findsOneWidget);
  });
}
