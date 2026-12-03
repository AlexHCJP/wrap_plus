// Renders the README screenshots into screenshots/.
//
//   make screenshots
//
// Lives outside test/ so CI doesn't compare platform-dependent pixels.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../example/main.dart';

Future<void> _loadRoboto() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final file in ['Roboto-Regular', 'Roboto-Medium', 'Roboto-Bold']) {
    final bytes = File('$dir/$file.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);

  const samples = {
    'interests': SampleCard(title: 'Interests', child: InterestsSample()),
    'show_all': SampleCard(title: 'Show all', child: ShowAllSample()),
    'comparison': SampleCard(
      title: 'Wrap vs WrapPlus',
      child: ComparisonSample(),
    ),
    'avatars': SampleCard(title: 'Avatars', child: AvatarsSample()),
  };

  for (final MapEntry(key: name, value: sample) in samples.entries) {
    testWidgets(name, (tester) async {
      tester.view
        ..devicePixelRatio = 3
        ..physicalSize = const Size(380 * 3, 1000 * 3);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: const TextStyle(
              fontFamily: 'Roboto',
              color: Color(0xFF111827),
              fontSize: 14,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: RepaintBoundary(
                key: const Key('shot'),
                child: Container(
                  width: 380,
                  color: const Color(0xFFF3F4F6),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: sample,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await expectLater(
        find.byKey(const Key('shot')),
        matchesGoldenFile('../screenshots/$name.png'),
      );
    });
  }
}
