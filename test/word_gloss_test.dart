import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/core/prefs.dart';
import 'package:portuguese_universe/core/ui_lang.dart';
import 'package:portuguese_universe/screens/word_quiz_screen.dart';
import 'package:portuguese_universe/services/chunk_index_service.dart';
import 'package:portuguese_universe/services/pt_phonetics.dart';
import 'package:portuguese_universe/widgets/lemma_chips.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 낱말 뜻은 화면 문구 번역이 아니라 낱말 뜻 번역으로 나온다(12-26: 영어 화면에서 este 「이」가 Teeth, companhia 「회사」가 Office 로 나왔다).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('word_gloss');
  final han = RegExp('[가-힣]');
  final langs = [for (final d in Directory('data/i18n/content_tr').listSync().whereType<Directory>()) d.path.split('/').last]..sort();
  final raw = <String, Map<String, String>>{}; // 언어 → 한국어 뜻 → 원고의 번역(뒤 파일이 이긴다 — pack_content.py 와 같은 차례)
  final glosses = <String>{};

  void walk(Object? x) {
    if (x is Map) {
      if (x['ko'] is String && ['w', 'tl', 'tx', 'word'].any((k) => x[k] is String)) glosses.add(x['ko'] as String);
      x.values.forEach(walk);
    } else if (x is List) {
      x.forEach(walk);
    }
  }

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    for (final p in ['cliff/words_pt', 'wordsets/travel_pt', 'vocab/travel_words', 'alphabet/pt_letters']) {
      walk(json.decode(File('assets/data/$p.json').readAsStringSync()));
    }
    final l0 = json.decode(File('assets/data/sentences/l0_sentences_pt.json').readAsStringSync());
    void l0Words(Object? x) {
      if (x is Map) {
        if (x['w'] is String && x['ko'] is String) glosses.add(x['ko'] as String);
        x.values.forEach(l0Words);
      } else if (x is List) {
        x.forEach(l0Words);
      }
    }

    l0Words(l0);
    final intro = json.decode(File('assets/data/pt-PT/episode_intro.json').readAsStringSync()) as Map<String, dynamic>;
    for (final v in (intro['words'] as Map).values) {
      glosses.add((v as List)[0] as String);
    }
    glosses.removeWhere((k) => k.trim().isEmpty);
    for (final c in langs) {
      final m = <String, String>{};
      final fs = Directory('data/i18n/content_tr/$c').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      for (final f in fs) {
        (json.decode(f.readAsStringSync()) as Map).forEach((k, v) {
          if (v is String && v.isNotEmpty) m['$k'] = v;
        });
      }
      raw[c] = m;
    }
  });
  tearDownAll(() {
    UiLang.code = 'ko';
    dir.deleteSync(recursive: true);
  });

  Future<void> use(String c) async {
    SharedPreferences.setMockInitialValues({});
    // 서버 묶음과 같은 꼴: 화면 문구와 겹치는 뜻은 c 칸, 나머지는 s 칸
    final ui = (json.decode(File('assets/data/i18n/$c.json').readAsStringSync())['s'] as Map).keys.toSet();
    final s = <String, String>{}, w = <String, String>{};
    raw[c]!.forEach((k, v) => (ui.contains(k) ? w : s)[k] = v);
    File('${dir.path}/pt/i18n_content_$c.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(json.encode({'s': s, 't': [], 'c': w}));
    await (await Prefs.getInstance()).setString('ui_lang', c);
    await UiLang.init();
    expect(UiLang.code, c);
  }

  test('모든 화면 언어: 낱말 뜻 = 낱말 뜻 번역, 두 번 옮겨도 같다', () async {
    expect(langs, hasLength(20));
    expect(glosses.length, greaterThan(2000));
    for (final c in langs) {
      await use(c);
      for (final k in glosses) {
        final want = raw[c]![k];
        expect(want, isNotNull, reason: '$c 번역 없음: $k');
        final got = trWord(k);
        expect(got, want, reason: '$c $k');
        expect(tr(got), got, reason: '$c 두 번 옮김: $k');
        final chip = chipGloss(k);
        expect(chip, isNotEmpty, reason: '$c 칩: $k');
        expect(chip, isNot(matches(han)), reason: '$c 칩: $k');
      }
    }
  });

  test('낱말 뜻을 보이는 화면은 trWord 를 쓴다', () {
    final bad = <String>[];
    final re = RegExp(r"Text\(\s*(?:hideKo \? '\?\?\?' : )?(?:w|word|e)\.ko\b");
    for (final d in ['lib/screens', 'lib/widgets']) {
      for (final f in Directory(d).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        if (re.hasMatch(f.readAsStringSync())) bad.add(f.path);
      }
    }
    expect(bad, isEmpty);
  });

  test('이어 붙이는 제목·설명이 모든 화면 언어에 있다', () async {
    final titles = <String>{};
    void take(Object? x) {
      if (x is Map) {
        if (x['title'] is String && han.hasMatch(x['title'] as String)) titles.add(x['title'] as String);
        x.values.forEach(take);
      } else if (x is List) {
        x.forEach(take);
      }
    }

    for (final p in ['wordsets/travel_pt', 'dialogues/L1', 'sentences/l0_sentences_pt', 'pt-PT/dialogues/male', 'pt-PT/dialogues/female']) {
      take(json.decode(File('assets/data/$p.json').readAsStringSync()));
    }
    for (final f in Directory('assets/data/grammar').listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      take(json.decode(f.readAsStringSync()));
    }
    for (final g in kPtSoundGroups) {
      for (final x in g.items) {
        titles.addAll([x.korSim, x.korDiff].where(han.hasMatch));
      }
    }
    expect(titles.length, greaterThan(200));
    final miss = <String>[];
    for (final c in langs) {
      await use(c);
      miss.addAll([for (final k in titles) if (tr(k) == k) '$c $k']);
    }
    expect(miss, isEmpty);
  });

  test('회화 메모는 옮긴 뒤 그림 글자를 붙인다 — 모든 화면 언어에 번역이 있다', () async {
    final notes = <String>{};
    void take(Object? x) {
      if (x is Map) {
        if (x['note'] is String && han.hasMatch(x['note'] as String)) notes.add(x['note'] as String);
        x.values.forEach(take);
      } else if (x is List) {
        x.forEach(take);
      }
    }

    for (final p in ['dialogues/L1', 'pt-PT/dialogues/male', 'pt-PT/dialogues/female', 'grammar/sense_course']) {
      take(json.decode(File('assets/data/$p.json').readAsStringSync()));
    }
    expect(notes.length, greaterThan(500));
    for (final c in langs) {
      await use(c);
      expect([for (final k in notes) if (tr(k) == k) k], isEmpty, reason: c);
    }
    final joined = RegExp(r"'[^'\n]*\$(\{\w+\.note!?\}|note\b)");
    expect([
      for (final d in ['lib/screens', 'lib/widgets'])
        for (final f in Directory(d).listSync().whereType<File>())
          if (joined.hasMatch(f.readAsStringSync())) f.path,
    ], isEmpty);
  });

  test('뜻이 일부라도 겹치면 퀴즈 보기에 함께 내지 않는다', () async {
    UiLang.code = 'ko';
    expect(sameMeaning('찾다 · 만나다', '찾다'), isTrue);
    expect(sameMeaning('이야기하다 · 말하다', '말하다'), isTrue);
    expect(sameMeaning('나무 (식물)', '나무 (재료) · 목재'), isTrue);
    expect(sameMeaning('찾다', '먹다'), isFalse);
    await use('en');
    expect(sameMeaning('시작', '구매'), isFalse);
  });

  test('청크 검색: 고른 화면 언어의 뜻으로도 찾는다', () async {
    await use('en');
    final ko = raw['en']!.entries.firstWhere((e) => RegExp(r'\bcoffee\b', caseSensitive: false).hasMatch(e.value)).key;
    final all = [IndexedSentence('Um café.', '', ko, '', 'male'), IndexedSentence('Olá!', '', '이', '', 'male')];
    expect(ChunkIndexService.meaningHits(all, 'Coffee').map((s) => s.tl), ['Um café.']);
    expect(ChunkIndexService.meaningHits(all, 'offee'), isEmpty); // 낱말 가운데는 안 걸린다
  });

  testWidgets('퀴즈: 영어 화면의 문제와 보기가 낱말 뜻으로 나오고, 옮긴 뜻이 같은 보기는 없다', (t) async {
    await t.runAsync(() => use('en'));
    final words = [
      for (final (i, x) in const [('este', '이'), ('companhia', '회사'), ('compra', '구매'), ('início', '시작'), ('eu', '나'), ('falha', '실패')].indexed)
        QWord(i + 1, x.$1, x.$2),
    ];
    for (var seed = 0; seed < 6; seed++) {
      await t.pumpWidget(MaterialApp(home: WordQuizScreen(key: ValueKey(seed), words: words, seed: seed)));
      await t.pumpAndSettle();
      {
        final texts = [for (final e in find.byType(Text).evaluate()) (e.widget as Text).data ?? ''];
        for (final wrong in ['Teeth', 'Office', 'Buy', 'Start', 'Me', 'Failed']) {
          expect(texts, isNot(contains(wrong)));
        }
        final opts = [
          for (var k = 0; k < 4; k++)
            [for (final e in find.descendant(of: find.byKey(ValueKey('wq-opt-$k')), matching: find.byType(Text)).evaluate()) (e.widget as Text).data].last,
        ];
        expect(opts.toSet(), hasLength(4));
      }
    }
  });
}
