import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/embed_env.dart';
import 'package:portuguese_universe/screens/l0_course_screen.dart';
import 'package:portuguese_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 통합 앱에서 자료 경로, 늦게 온 원고가 열린 목록에 보이는지(uk 12-25 ⑤⑦).
void main() {
  test('자료를 읽는 곳은 모두 assetPath 를 거친다(빠지면 통합 앱에서만 비어 보임)', () {
    final bad = <String>[];
    final re = RegExp(r'(Image\.asset|AssetImage|rootBundle\.load\w*)\(\s*(?!assetPath\()');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final s = f.readAsStringSync();
      for (final m in re.allMatches(s)) {
        bad.add('${f.path}:${s.substring(0, m.start).split('\n').length}');
      }
    }
    expect(bad, isEmpty);
  });

  testWidgets('통합 앱 L0 지도 = 패키지 경로, 늦게 온 원고가 열린 화면에 보인다', (t) async {
    SharedPreferences.setMockInitialValues({'pt__migrated_v1': true});
    t.view.physicalSize = const Size(400, 2400);
    t.view.devicePixelRatio = 1;
    embedded = true;
    final raw = File('assets/data/${L0Data.rel}').readAsStringSync();
    final oldRead = L0Data.read;
    final title = L0Data.parse(raw).sits.first.title;
    L0Data.read = (_) async => raw;
    L0Data.clear();
    addTearDown(() {
      t.view.reset();
      embedded = false;
      L0Data.read = oldRead;
      L0Data.clear();
      ScriptSync.instance.rev = 0;
    });
    await t.pumpWidget(const MaterialApp(home: L0CourseScreen()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump();
    final names = t.widgetList<Image>(find.byType(Image)).map((i) => i.image).whereType<AssetImage>().map((a) => a.assetName);
    expect(names, contains('packages/portuguese_universe/assets/images/map/l0_town.jpg'));

    L0Data.read = (_) async => raw.replaceAll('"$title"', '"늦게 온 제목"');
    ScriptSync.instance.rev = 999;
    ScriptSync.arrived.value++;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump();
    expect(find.textContaining('늦게 온 제목'), findsWidgets);
  });
}
