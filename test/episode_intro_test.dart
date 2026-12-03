import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/services/dialogue_service.dart';
import 'package:portuguese_universe/services/episode_intro.dart';
import 'package:portuguese_universe/services/learner_prefs.dart';
import 'package:portuguese_universe/widgets/episode_grammar_intro.dart';
import 'package:portuguese_universe/widgets/lemma_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 회화 앞 「새 단어」·「문법 한 장」과 「누적 단어 포함」(2026-12-03, 베트남어앱 흐름을 옮김).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('편마다 새 단어(L0 제외)와 문법 사항(1~5개)이 있고 안내 문구가 있다', () async {
    final svc = DialogueService.instance;
    final intro = EpisodeIntro.instance;
    for (final g in ['male', 'female']) {
      await LearnerPrefs.setGender(g);
      await svc.ensureLoaded();
      expect(svc.all, isNotEmpty);
      for (final d in svc.all) {
        final words = await intro.newWords(d);
        expect(words, isNotEmpty, reason: '${d.id} 새 단어');
        for (final (w, _) in words) {
          expect(w.ko, isNotEmpty);
          expect(w.rank == null || w.rank! > 45, isTrue, reason: '${d.id} ${w.word} 는 L0');
        }
        final g = await intro.grammar(d);
        expect(g, isNotEmpty, reason: '${d.id} 문법');
        expect(g.length, lessThanOrEqualTo(EpisodeIntro.maxGrammar));
      }
    }
    expect(intro.note, contains('외우지 마세요'));
    await LearnerPrefs.setGender('male');
  });

  testWidgets('문법 한 장: 사항 카드와 「외우지 마세요」 안내, 버튼을 누르면 회화로', (t) async {
    await LearnerPrefs.setGender('male');
    await t.runAsync(() => DialogueService.instance.ensureLoaded());
    final d = DialogueService.instance.byId('r0_culture_a1')!;
    var done = false;
    await t.runAsync(() => EpisodeIntro.instance.grammar(d));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: EpisodeGrammarIntro(dialogue: d, onDone: () => done = true))));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
    expect(find.byKey(const ValueKey('grammar-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('grammar-tu')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('grammar-next')));
    expect(done, isTrue);
  });

  testWidgets('누적 단어 포함: 켜면 절벽 낱말에 노란 줄', (t) async {
    await t.runAsync(() => EpisodeIntro.instance.ensureLoaded());
    const turn = DialogueTurn(num: 1, speaker: 'B', tl: 'Aqui, dois beijinhos.', gloss: '', rd: '', ko: '', note: '', tags: []);
    List<String> marked() {
      final out = <String>[];
      for (final r in t.widgetList<RichText>(find.byType(RichText))) {
        r.text.visitChildren((s) {
          if (s is TextSpan && s.style?.decorationColor == kCumUnderline) out.add(s.text!);
          return true;
        });
      }
      return out;
    }

    CumWordsPrefs.show.value = false;
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: LemmaText(turn, style: TextStyle(fontSize: 16)))));
    await t.pump();
    expect(marked(), isEmpty);
    CumWordsPrefs.show.value = true;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump();
    expect(marked(), ['Aqui', 'dois', 'beijinhos']);
    CumWordsPrefs.show.value = false;
  });
}
