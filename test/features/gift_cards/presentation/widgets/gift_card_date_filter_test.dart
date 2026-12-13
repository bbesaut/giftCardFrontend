import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/date_input_formatter.dart';
import 'package:gift_card_front/features/gift_cards/presentation/widgets/gift_card_date_filter.dart';

typedef _Change = ({DateTime? createdAfter, DateTime? createdBefore});

const _invalidDate = 'Invalid date';
const _wrongOrder = 'From must be on or before To';

Finder _from() => find.widgetWithText(TextField, 'From');
Finder _to() => find.widgetWithText(TextField, 'To');

String _textOf(WidgetTester tester, Finder field) {
  return tester.widget<TextField>(field).controller!.text;
}

Future<List<_Change>> _pump(
  WidgetTester tester, {
  DateTime? createdAfter,
  DateTime? createdBefore,
}) async {
  final changes = <_Change>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GiftCardDateFilter(
          createdAfter: createdAfter,
          createdBefore: createdBefore,
          onChanged: ({createdAfter, createdBefore}) => changes.add((
            createdAfter: createdAfter,
            createdBefore: createdBefore,
          )),
        ),
      ),
    ),
  );
  return changes;
}

void main() {
  testWidgets('shows the From and To fields', (tester) async {
    await _pump(tester);

    expect(_from(), findsOneWidget);
    expect(_to(), findsOneWidget);
  });

  testWidgets('shows a numeric keyboard and the date mask', (tester) async {
    await _pump(tester);

    for (final finder in [_from(), _to()]) {
      final field = tester.widget<TextField>(finder);
      expect(field.keyboardType, TextInputType.number);
      expect(field.inputFormatters, contains(isA<DateInputFormatter>()));
    }
  });

  testWidgets('shows a dd.mm.yyyy hint and no permanent helper text', (
    tester,
  ) async {
    await _pump(tester);

    for (final entry in {'From': _from(), 'To': _to()}.entries) {
      final decoration = tester.widget<TextField>(entry.value).decoration!;
      expect(decoration.hintText, 'dd.mm.yyyy');
      expect(decoration.helperText, isNull);
      expect(decoration.labelText, entry.key);
    }
  });

  testWidgets('From has TextInputAction.next and To has TextInputAction.done', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      tester.widget<TextField>(_from()).textInputAction,
      TextInputAction.next,
    );
    expect(
      tester.widget<TextField>(_to()).textInputAction,
      TextInputAction.done,
    );
  });

  testWidgets('keeps both fields side by side at 320 px width', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester);

    final from = tester.getTopLeft(_from());
    final to = tester.getTopLeft(_to());

    expect(to.dy, from.dy);
    expect(to.dx, greaterThan(from.dx));
  });

  testWidgets('stacks the fields under 300 px width', (tester) async {
    tester.view.physicalSize = const Size(299, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester);

    final from = tester.getTopLeft(_from());
    final to = tester.getTopLeft(_to());

    expect(to.dx, from.dx);
    expect(to.dy, greaterThan(from.dy));
  });

  testWidgets('shows the initial dates formatted as dd.MM.yyyy', (
    tester,
  ) async {
    await _pump(
      tester,
      createdAfter: DateTime(2026, 3, 5),
      createdBefore: DateTime(2027, 4, 17),
    );

    expect(_textOf(tester, _from()), '05.03.2026');
    expect(_textOf(tester, _to()), '17.04.2027');
  });

  testWidgets('shows empty fields when there are no initial dates', (
    tester,
  ) async {
    await _pump(tester);

    expect(_textOf(tester, _from()), isEmpty);
    expect(_textOf(tester, _to()), isEmpty);
  });

  testWidgets('typing digits shows the masked text', (tester) async {
    await _pump(tester);

    await tester.enterText(_from(), '12032026');

    expect(_textOf(tester, _from()), '12.03.2026');
  });

  testWidgets(
    'a complete valid From calls onChanged with createdAfter and the current To',
    (tester) async {
      final changes = await _pump(tester, createdBefore: DateTime(2026, 4, 1));

      await tester.enterText(_from(), '12032026');

      expect(changes, [
        (
          createdAfter: DateTime(2026, 3, 12),
          createdBefore: DateTime(2026, 4, 1),
        ),
      ]);
    },
  );

  testWidgets('a complete valid To calls onChanged keeping From', (
    tester,
  ) async {
    final changes = await _pump(tester, createdAfter: DateTime(2026, 3, 1));

    await tester.enterText(_to(), '12032026');

    expect(changes, [
      (
        createdAfter: DateTime(2026, 3, 1),
        createdBefore: DateTime(2026, 3, 12),
      ),
    ]);
  });

  testWidgets('clearing a field calls onChanged with that bound null', (
    tester,
  ) async {
    final changes = await _pump(
      tester,
      createdAfter: DateTime(2026, 3, 5),
      createdBefore: DateTime(2026, 4, 17),
    );

    await tester.enterText(_from(), '');

    expect(changes, [
      (createdAfter: null, createdBefore: DateTime(2026, 4, 17)),
    ]);

    await tester.enterText(_to(), '');

    expect(changes.last, (createdAfter: null, createdBefore: null));
  });

  testWidgets('incomplete text calls nothing and shows no error', (
    tester,
  ) async {
    final changes = await _pump(tester);

    await tester.enterText(_from(), '1203');
    await tester.enterText(_to(), '12.0');

    expect(changes, isEmpty);
    expect(find.text(_invalidDate), findsNothing);
    expect(find.text(_wrongOrder), findsNothing);
  });

  testWidgets('a complete date turned incomplete emits that bound as null', (
    tester,
  ) async {
    final changes = await _pump(
      tester,
      createdAfter: DateTime(2026, 1, 1),
      createdBefore: DateTime(2026, 1, 31),
    );

    await tester.enterText(_to(), '31.01.202');
    await tester.enterText(_to(), '31.01.20');

    expect(changes, [
      (createdAfter: DateTime(2026, 1, 1), createdBefore: null),
    ]);
  });

  testWidgets('an invalid other field counts as null when editing this one', (
    tester,
  ) async {
    final changes = await _pump(
      tester,
      createdAfter: DateTime(2026, 1, 1),
      createdBefore: DateTime(2026, 1, 31),
    );

    await tester.enterText(_to(), '31022026');
    await tester.pump();
    expect(find.text(_invalidDate), findsOneWidget);

    await tester.enterText(_from(), '02012026');

    expect(changes.last, (
      createdAfter: DateTime(2026, 1, 2),
      createdBefore: null,
    ));
  });

  testWidgets(
    'typing a valid From after To became incomplete never sends an inverted range',
    (tester) async {
      final changes = await _pump(
        tester,
        createdAfter: DateTime(2026, 1, 1),
        createdBefore: DateTime(2026, 1, 31),
      );

      await tester.enterText(_to(), '31.01.202');
      expect(changes, [
        (createdAfter: DateTime(2026, 1, 1), createdBefore: null),
      ]);

      await tester.enterText(_from(), '15032026');

      expect(changes.last, (
        createdAfter: DateTime(2026, 3, 15),
        createdBefore: null,
      ));
      for (final change in changes) {
        final after = change.createdAfter;
        final before = change.createdBefore;
        if (after != null && before != null) {
          expect(after.isAfter(before), isFalse);
        }
      }
    },
  );

  testWidgets(
    're-entering the same complete date does not call onChanged again',
    (tester) async {
      final changes = await _pump(tester);

      await tester.enterText(_from(), '12032026');
      await tester.enterText(_from(), '12032026');
      // Editing the other field without changing the effective pair.
      await tester.enterText(_to(), '1');
      await tester.enterText(_to(), '');

      expect(changes, [
        (createdAfter: DateTime(2026, 3, 12), createdBefore: null),
      ]);
    },
  );

  testWidgets('typing digits one by one emits only once the date is complete', (
    tester,
  ) async {
    final changes = await _pump(tester);

    const digits = '12032026';
    for (var i = 1; i < digits.length; i++) {
      await tester.enterText(_from(), digits.substring(0, i));
    }
    expect(changes, isEmpty);

    await tester.enterText(_from(), digits);

    expect(changes, [
      (createdAfter: DateTime(2026, 3, 12), createdBefore: null),
    ]);
  });

  testWidgets('a year before 2000 shows "Invalid date" and calls nothing', (
    tester,
  ) async {
    final changes = await _pump(tester);

    await tester.enterText(_from(), '31121999');
    await tester.pump();

    expect(find.text(_invalidDate), findsOneWidget);
    expect(changes, isEmpty);
  });

  testWidgets('an invalid date shows "Invalid date" and calls nothing', (
    tester,
  ) async {
    final changes = await _pump(tester);

    await tester.enterText(_from(), '31022026');
    await tester.pump();

    expect(find.text(_invalidDate), findsOneWidget);
    expect(changes, isEmpty);
  });

  testWidgets('the invalid date error goes away once the text is fixed', (
    tester,
  ) async {
    final changes = await _pump(tester);
    await tester.enterText(_from(), '31022026');
    await tester.pump();

    await tester.enterText(_from(), '28022026');
    await tester.pump();

    expect(find.text(_invalidDate), findsNothing);
    expect(changes.single.createdAfter, DateTime(2026, 2, 28));
  });

  testWidgets(
    'From after To shows "From must be on or before To" and calls nothing',
    (tester) async {
      final changes = await _pump(tester, createdAfter: DateTime(2026, 3, 10));

      await tester.enterText(_to(), '05032026');
      await tester.pump();

      expect(find.text(_wrongOrder), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(InputDecorator).last,
          matching: find.text(_wrongOrder),
        ),
        findsOneWidget,
        reason: 'the error sits under the To field',
      );
      expect(changes, isEmpty);
    },
  );

  testWidgets('a single bound is allowed', (tester) async {
    final changes = await _pump(tester);

    await tester.enterText(_to(), '12032026');
    await tester.pump();

    expect(changes, [
      (createdAfter: null, createdBefore: DateTime(2026, 3, 12)),
    ]);
    expect(find.text(_invalidDate), findsNothing);
    expect(find.text(_wrongOrder), findsNothing);
  });

  testWidgets('typing in one field keeps the text of the other', (
    tester,
  ) async {
    await _pump(tester);

    await tester.enterText(_from(), '1203');
    await tester.enterText(_to(), '0504');

    expect(_textOf(tester, _from()), '12.03');
    expect(_textOf(tester, _to()), '05.04');
  });

  testWidgets('the same day for both bounds is valid', (tester) async {
    final changes = await _pump(tester);

    await tester.enterText(_from(), '10032026');
    await tester.enterText(_to(), '10032026');
    await tester.pump();

    expect(find.text(_wrongOrder), findsNothing);
    expect(changes.last, (
      createdAfter: DateTime(2026, 3, 10),
      createdBefore: DateTime(2026, 3, 10),
    ));
  });

  testWidgets('changing the key resets the fields to the new initial dates', (
    tester,
  ) async {
    Widget build(int resetCount, {DateTime? after}) => MaterialApp(
      home: Scaffold(
        body: GiftCardDateFilter(
          key: ValueKey(resetCount),
          createdAfter: after,
          createdBefore: null,
          onChanged: ({createdAfter, createdBefore}) {},
        ),
      ),
    );

    await tester.pumpWidget(build(0, after: DateTime(2026, 3, 5)));
    expect(_textOf(tester, _from()), '05.03.2026');

    await tester.pumpWidget(build(1));

    expect(_textOf(tester, _from()), isEmpty);
    expect(_textOf(tester, _to()), isEmpty);
  });
}
