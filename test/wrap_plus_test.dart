import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrap_plus/wrap_plus.dart';

Widget box(String key, {double width = 40}) =>
    SizedBox(key: Key(key), width: width, height: 20);

Future<void> pumpWrap(WidgetTester tester, WrapPlus wrap) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: 100, child: wrap),
    ),
  ),
);

Offset topLeft(WidgetTester tester, String key) =>
    tester.getTopLeft(find.byKey(Key(key)));

void main() {
  testWidgets('wraps all children without maxLines', (tester) async {
    await pumpWrap(
      tester,
      WrapPlus(
        overflowWidget: box('more'),
        children: [for (var i = 0; i < 5; i++) box('$i')],
      ),
    );

    expect(find.byKey(const Key('more')), findsNothing);
    expect(topLeft(tester, '2'), const Offset(0, 20));
    expect(topLeft(tester, '4'), const Offset(0, 40));
    expect(tester.getSize(find.byType(WrapPlus)).height, 60);
  });

  testWidgets('maxLines makes room for the overflow widget', (tester) async {
    await pumpWrap(
      tester,
      WrapPlus(
        maxLines: 1,
        overflowWidget: box('more', width: 30),
        children: [for (var i = 0; i < 5; i++) box('$i')],
      ),
    );

    // 40 + 40 + 30 > 100, so child 1 is dropped to fit the overflow widget.
    expect(topLeft(tester, '0'), Offset.zero);
    expect(topLeft(tester, 'more'), const Offset(40, 0));
    for (var i = 1; i < 5; i++) {
      expect(topLeft(tester, '$i').dx, greaterThan(100), reason: 'child $i');
    }
    expect(tester.getSize(find.byType(WrapPlus)).height, 20);
  });

  testWidgets('hides the overflow widget when everything fits', (tester) async {
    await pumpWrap(
      tester,
      WrapPlus(
        maxLines: 1,
        overflowWidget: box('more', width: 30),
        children: [box('0'), box('1')],
      ),
    );

    expect(topLeft(tester, '1'), const Offset(40, 0));
    expect(topLeft(tester, 'more').dx, greaterThan(100));
  });
}
