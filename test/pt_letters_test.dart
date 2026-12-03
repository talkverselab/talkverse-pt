import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/screens/pt_letters_screen.dart';
import 'package:portuguese_universe/services/pt_letters.dart';

/// 글자와 발음 — 가르치는 차례·데이터 모양·화면(폰·아이패드 폭).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('차례: 같은 글자 다른 소리 → 특수 글자 → 콧소리 → 약해지는 모음 → 악센트, 칸마다 까닭 한 줄·예시 낱말', () async {
    final (steps, units) = await PtLetters.instance.load();
    expect(steps.map((s) => s.id), [1, 2, 3, 4, 5]);
    expect(units.where((u) => u.step == 1).map((u) => u.glyph).take(3), ['p', 't', 'c']);
    expect(units.where((u) => u.step == 2).map((u) => u.glyph), containsAll(['ç', 'ch', 'lh', 'nh', 'rr', 'x']));
    expect(units.where((u) => u.step == 3).map((u) => u.glyph), containsAll(['ã', 'ão', 'õe', 'em·en']));
    for (final u in units) {
      expect(u.why, isNotEmpty, reason: u.key);
      expect(u.examples.length, inInclusiveRange(1, 12), reason: u.key);
      expect(u.examples.every((w) => w.rd.isNotEmpty && w.ko.isNotEmpty), isTrue, reason: u.key);
      if (u.svg.isNotEmpty) {
        expect(File('assets/images/articulation/${u.svg}.svg').existsSync(), isTrue, reason: u.svg);
      }
    }
    // L0·L1(1~260위) 낱말을 먼저 둔다
    final p = units.firstWhere((u) => u.key == 'p');
    expect(p.examples.every((w) => w.r > 0 && w.r <= 260), isTrue);
    expect(units.firstWhere((u) => u.key == 'sh').examples.first.rd, '마이쉬'); // 끝 s = 쉬(rd_pt)
    expect(units.firstWhere((u) => u.key == 'rr').svg, 'uvular_r');
  });

  for (final size in const [Size(360, 740), Size(834, 1194)]) {
    testWidgets('글자와 발음 화면 ${size.width}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      PtLettersScreen.muted = true;
      // 번들 읽기가 실제로 끝나도록 진짜 시간 안에서 띄운다
      await t.runAsync(() async {
        await t.pumpWidget(const MaterialApp(home: PtLettersScreen()));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 1200)); // 1초 뒤 자동 읽기(소리는 꺼 둠)
      expect(find.text('p · 페'), findsOneWidget); // 첫 칸 머리
      expect(find.text('P'), findsOneWidget); // 큰 글자 칸
      expect(find.text('ㅃ'), findsOneWidget); // 한글로 칸
      expect(find.text('이렇게 읽어요'), findsOneWidget);
      final body = find.byKey(const ValueKey('letters-body'));
      await t.scrollUntilVisible(find.byType(SvgPicture), 200, scrollable: find.descendant(of: body, matching: find.byType(Scrollable)));
      expect(find.byKey(const ValueKey('artic-p')), findsOneWidget);
      expect(find.byKey(const ValueKey('artic-spot')), findsOneWidget);
      await t.scrollUntilVisible(find.textContaining('누르면 읽어 줘요'), 200, scrollable: find.descendant(of: body, matching: find.byType(Scrollable)));
      await t.tap(find.byKey(const ValueKey('letters-word-para')));
      await t.pump();

      // 글자 띠에서 고르면 아래가 바뀐다
      await t.dragUntilVisible(find.byKey(const ValueKey('letters-pick-h')), find.byKey(const ValueKey('letters-strip-1')), const Offset(-150, 0));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('letters-pick-h')));
      await t.pump();
      expect(find.text('(소리 없음)', skipOffstage: false), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing); // 소리 없는 h 는 그림 없음

      // 단계를 모두 돌며 넘침·오류가 없는지
      for (final s in [2, 3, 4, 5]) {
        await t.tap(find.byKey(ValueKey('letters-step-$s')));
        await t.pump();
        expect(t.takeException(), isNull);
      }
      await t.tap(find.byKey(const ValueKey('letters-step-2')));
      await t.pump();
      await t.dragUntilVisible(find.byKey(const ValueKey('letters-pick-rr')), find.byKey(const ValueKey('letters-strip-2')), const Offset(-150, 0));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('letters-pick-rr')));
      await t.pump();
      expect(find.text('IPA [ʁ] · 유럽 포르투갈어', skipOffstage: false), findsOneWidget);
      expect(find.byKey(const ValueKey('artic-uvular_r'), skipOffstage: false), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
