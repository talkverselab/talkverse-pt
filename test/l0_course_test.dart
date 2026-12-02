import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/screens/l0_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L0 자주 쓰는 문장 — 하루 20문장 10일, 2일차부터 누적 복습, 달성률·칭찬.
void main() {
  final all = L0Data.parse(File('assets/data/sentences/l0_sentences_pt.json').readAsStringSync());

  test('200문장 = 10일, 하루 20문장, 누적 복습은 그 전날까지 전부, 문장마다 독음·뜻', () {
    expect(all.length, 200);
    expect(L0Data.dayCount(all), 10);
    expect(L0Data.dayItems(all, 10).length, 20);
    expect(L0Data.reviewItems(all, 1), isEmpty);
    expect(L0Data.reviewItems(all, 4).length, 60);
    expect(all.map((e) => e.id).toSet().length, 200);
    expect(all.every((e) => e.tl.isNotEmpty && e.rd.isNotEmpty && e.ko.isNotEmpty), isTrue);
    expect(jsonEncode([for (final e in all) e.tl]).contains('{'), isFalse);
  });

  test('달성률과 칭찬 — 10% 고지마다, 얼마 만에 오든', () async {
    SharedPreferences.setMockInitialValues({});
    expect(L0Data.rate(3, 20), 15);
    expect(L0Data.rate(0, 0), 0);
    expect(L0Cheer.rate(0, 10), contains('10% 달성'));
    expect(L0Cheer.rate(10, 14), isNull);
    expect(L0Cheer.rate(40, 55), contains('50% 달성'));
    expect(L0Cheer.gap(null, 1), contains('첫 복습'));
    expect(L0Cheer.gap(30, 1), contains('다시 돌아왔어요'));
    final d = DateTime(2026, 12, 2);
    expect((await L0Cheer.record(12, now: d)).first, contains('10% 달성'));
    expect((await L0Cheer.record(12, now: d.add(const Duration(days: 1)))).single, contains('2일째 매일'));
  });

  testWidgets('누적 복습 — 아는 문장만 체크하고 달성률 보기', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: L0ReviewScreen(items: all.take(20).toList(), day: 2)));
    await t.tap(find.byKey(const ValueKey('l0-know')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-stop')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.text('2문장 중 1문장을 알아요'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
