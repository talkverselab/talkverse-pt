import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/screens/appendix_screen.dart';
import 'package:portuguese_universe/screens/keyboard_practice_screen.dart';
import 'package:portuguese_universe/screens/l0_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L0 자주 쓰는 문장 — 상황 묶음(12문장 안팎), 누적 복습, 달성률·칭찬, 옛 일차 진도 옮기기 + 부록(키보드 연습·여행 낱말).
void main() {
  const asset = 'assets/data/sentences/l0_sentences_pt.json';
  final c = L0Data.parse(File(asset).readAsStringSync());
  final all = c.all;
  setUp(() => L0Data.read = (rel) async => File('assets/data/$rel').readAsStringSync());

  test('200문장 = 상황 17묶음(12문장 안팎), id·글은 처음 판 그대로, 문장마다 독음·뜻', () {
    expect(all.length, 200);
    expect(c.sits.length, 17);
    expect(c.sits.every((s) => s.items.length >= 9 && s.items.length <= 13), isTrue);
    expect(all.map((e) => e.id).toSet(), {for (var i = 1; i <= 200; i++) 's${i.toString().padLeft(3, '0')}'});
    expect(all.every((e) => e.tl.isNotEmpty && e.rd.isNotEmpty && e.ko.isNotEmpty), isTrue);
    expect(jsonEncode([for (final e in all) e.tl]).contains('{'), isFalse);
    // 녹음은 글자로 찾는다 — 처음 판의 글이 그대로여야 한다
    expect(c.byId('s001')!.tl, 'Olá!');
    expect(c.byId('s043')!.tl, 'Quero um café, por favor.');
    expect(c.byId('s200')!.tl, 'Foi um dia muito bom, não foi?');
    expect(c.sits.first.title, '첫 인사');
    expect(c.reviewOf(1), isEmpty);
    expect(c.reviewOf(3).length, c.sits[0].items.length + c.sits[1].items.length);
  });

  test('상황 표: 장소가 지도에 있고, 묶음마다 문법 한 장, 새 낱말은 앞 묶음과 겹치지 않음, 옛 일차표 10일 × 20', () {
    final places = {for (final p in c.places) p.id};
    expect(c.sits.every((s) => places.contains(s.place)), isTrue);
    expect(c.places.every((p) => p.x > 0 && p.x < 1 && p.y > 0 && p.y < 1), isTrue);
    expect(c.sits.every((s) => s.grammar.isNotEmpty && s.grammar.length <= 4), isTrue);
    for (final s in c.sits) {
      for (final g in s.grammar) {
        final ex = s.items.where((x) => x.id == g.ex).firstOrNull;
        expect(ex, isNotNull, reason: '${s.id} ${g.id}');
        expect(ex!.tl.toLowerCase().contains(g.word.toLowerCase()), isTrue, reason: '${g.word} / ${ex.tl}');
      }
    }
    final words = [for (final s in c.sits) ...s.words.map((w) => w.w)];
    expect(words.toSet().length, words.length);
    expect(c.sits.first.words.map((w) => w.w), containsAll(['ser', 'estar', 'não']));
    expect(words.every((w) => w.isNotEmpty), isTrue);
    expect(c.v1Days.length, 10);
    expect(c.v1Days.every((d) => d.length == 20), isTrue);
    expect(c.v1Days[1].first, 's021');
  });

  test('달성률과 칭찬 — 10% 고지마다, 얼마 만에 오든', () async {
    SharedPreferences.setMockInitialValues({});
    expect(L0Data.rate(3, 20), 15);
    expect(L0Data.rate(0, 0), 0);
    expect(L0Data.rateOf({'s001', 's002'}, c.sits.first.items), 17);
    expect(L0Cheer.rate(0, 10), contains('10% 달성'));
    expect(L0Cheer.rate(10, 14), isNull);
    expect(L0Cheer.rate(40, 55), contains('50% 달성'));
    expect(L0Cheer.gap(null, 1), contains('첫 복습'));
    expect(L0Cheer.gap(30, 1), contains('다시 돌아왔어요'));
    final d = DateTime(2026, 12, 2);
    expect((await L0Cheer.record(12, now: d)).first, contains('10% 달성'));
    expect((await L0Cheer.record(12, now: d.add(const Duration(days: 1)))).single, contains('2일째 매일'));
  });

  test('옛 일차 진도(l0_days_v1) → 묶음: 다 본 일차의 문장은 배운 문장, 문장이 전부 배운 묶음은 끝낸 묶음, 한 번만', () async {
    SharedPreferences.setMockInitialValues({
      'pt_l0_days_v1': ['1', '2'],
      'pt_l0_known_v1': ['s150'],
      'pt__migrated_v1': true,
    });
    await L0Progress.migrate(c);
    final seen = await L0Progress.seen(), done = await L0Progress.done(), rev = await L0Progress.reviewed();
    expect(seen, containsAll(['s001', 's020', 's021', 's040', 's150']));
    expect(seen.contains('s041'), isFalse);
    // sit01 = s001~s009·s018~s020 → 1일차 안 → 끝낸 묶음(누적 복습도 한 것으로)
    expect(done, contains('sit01'));
    expect(rev, contains('sit01'));
    // sit02 에는 s096·s125·s156… 이 있어 아직 끝나지 않았다
    expect(done.contains('sit02'), isFalse);
    expect(await L0Progress.known(), {'s150'});
    // 두 번째는 아무것도 바꾸지 않는다
    await L0Progress.markDone('sit09');
    await L0Progress.migrate(c);
    expect(await L0Progress.done(), {'sit01', 'sit09'});
  });

  testWidgets('과정 첫 화면 — 지도 핀과 묶음 목록, 옛 진도는 체크로', (t) async {
    SharedPreferences.setMockInitialValues({'pt_l0_days_v1': ['1'], 'pt__migrated_v1': true});
    t.view.physicalSize = const Size(400, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    L0Data.clear();
    await t.pumpWidget(const MaterialApp(home: L0CourseScreen()));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.byKey(const ValueKey('l0-map')), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-pin-cafe')), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-day-1')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('l0-day-1')), matching: find.byIcon(Icons.check_rounded)), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('묶음 — 새 단어(건너뛰기) → 문법 한 장 → 문장(누적 복습 상자) · 360폭 넘침 없음', (t) async {
    SharedPreferences.setMockInitialValues({'pt__migrated_v1': true});
    // 기기 음성(flutter_tts)·녹음 재생 채널은 시험에 없다 — 조용히 받는다
    for (final ch in ['flutter_tts', 'xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (_) async => 1);
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), null));
    }
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    L0Data.clear();
    await t.pumpWidget(const MaterialApp(home: L0BundleScreen(index: 2)));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.byKey(const ValueKey('word-intro-count')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('word-intro-skip')));
    await t.pump();
    expect(find.byKey(const ValueKey('grammar-next')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('grammar-next')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    expect(find.byKey(const ValueKey('l0-review-box')), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-day-flash')), findsOneWidget);
    expect(await L0Progress.seen(), containsAll(c.sits[1].items.map((e) => e.id)));
    expect(t.takeException(), isNull);
  });

  testWidgets('누적 복습 — 아는 문장만 체크하고 달성률 보기, 그다음 문장 말하기', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: L0ReviewScreen(items: all.take(20).toList(), day: 2, reviewOf: 'sit02')));
    await t.tap(find.byKey(const ValueKey('l0-know')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-stop')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.text('2문장 중 1문장을 알아요'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-review-speak')), findsOneWidget);
    expect(await L0Progress.reviewed(), {'sit02'});
    expect(t.takeException(), isNull);
  });

  testWidgets('문장 말하기 — 건너뛰기로 끝까지 가면 결과', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: L0SpeakScreen(items: all.take(2).toList(), title: '시험')));
    await t.tap(find.byKey(const ValueKey('l0-speak-skip')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-speak-skip')));
    await t.pump();
    expect(find.text('2문장 중 0문장을 말했어요'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('키보드 연습 — 문장부호·대소문자는 보지 않고 악센트는 본다', () {
    expect(KeyboardData.same('ola', 'Olá!'), isFalse);
    expect(KeyboardData.accentOnly('ola', 'Olá!'), isTrue);
    expect(KeyboardData.same('olá', 'Olá!'), isTrue);
    expect(KeyboardData.same('quero um cafe por favor', 'Quero um café, por favor.'), isFalse);
    expect(KeyboardData.matched('quero um cafe', 'Quero um café, por favor.'), 2);
    expect(KeyboardData.same('Quero um café por favor', 'Quero um café, por favor.'), isTrue);
  });

  test('부록 여행 포르투갈어 — 200낱말 = 20낱말 × 10묶음, 뜻·독음·그림(이모지) 다 있음, 겹침 없음', () {
    final units = TravelData.parse(File('assets/data/wordsets/travel_pt.json').readAsStringSync());
    expect(units.length, 10);
    expect(units.every((u) => u.words.length == 20), isTrue);
    final ws = [for (final u in units) ...u.words];
    expect(ws.map((w) => w.tl).toSet().length, 200);
    expect(ws.every((w) => w.ko.isNotEmpty && w.rd.isNotEmpty && w.ic.isNotEmpty && !w.rd.contains(RegExp('[a-z]'))), isTrue);
    // 유럽 포르투갈어(브라질 말이 아님)
    final tls = ws.map((w) => w.tl).toSet();
    expect(tls, containsAll(['o comboio', 'o autocarro', 'o pequeno-almoço', 'a casa de banho', 'o telemóvel']));
  });

  testWidgets('부록 — 키보드 연습과 여행 포르투갈어 두 줄', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: AppendixScreen()));
    expect(find.byKey(const ValueKey('appendix-keyboard')), findsOneWidget);
    expect(find.byKey(const ValueKey('appendix-travel')), findsOneWidget);
  });
}
