import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/level_label.dart';
import 'package:portuguese_universe/core/word_renames.dart';
import 'package:portuguese_universe/screens/word_freq_screen.dart';

/// 절벽구간 확정(2026-12-03): L0 1~45 · L1 46~260 · L2 261~454 · L3 455~863 · L4 864~2,063, L0A·L0B 없음.
void main() {
  test('화면 이름 — 옛 키 R1·R2 는 L0, R3~R5 는 L1~L3, 새 R6 는 L4', () {
    expect(kCliffNames, ['L0', 'L1', 'L2', 'L3', 'L4']);
    expect([for (final k in ['R1', 'R2', 'R3', 'R4', 'R5', 'R6']) cliffLabel(k)], ['L0', 'L0', 'L1', 'L2', 'L3', 'L4']);
    expect(cliffLabel('C'), 'C');
    expect([for (final k in kCliffKeys) cliffLabel(k)], kCliffNames);
  });

  test('순위 → 단계', () {
    expect([for (final r in [1, 45, 46, 260, 261, 454, 455, 863, 864, 2063]) cliffLabel(cliffKeyOf(r))],
        ['L0', 'L0', 'L1', 'L1', 'L2', 'L2', 'L3', 'L3', 'L4', 'L4']);
  });

  test('자료 — 2,063낱말 모두 남기고, 학습 낱말은 뜻·독음이 있고, 분야가 있다', () {
    final words = ((jsonDecode(File('assets/data/cliff/words_pt.json').readAsStringSync()) as Map)['words'] as List).cast<Map>();
    final dom = (jsonDecode(File('assets/data/cliff/domains_pt.json').readAsStringSync()) as Map)['domains'] as Map;
    final lv = (jsonDecode(File('assets/data/cliff/levels_pt.json').readAsStringSync()) as Map)['levels'] as List;
    expect(words.length, kWordCap);
    expect([for (final l in lv) (l as Map)['to']], kCliffEnds);
    expect([for (final l in lv) (l as Map)['key']], kCliffNames);
    for (final w in words) {
      expect(dom.containsKey('${w['rank']}'), isTrue, reason: '${w['word']}');
      if (w['x'] != null) continue;
      expect((w['ko'] as String).isNotEmpty, isTrue, reason: '${w['word']}');
      expect((w['reading'] as String).isNotEmpty, isTrue, reason: '${w['word']}');
    }
    expect(words.where((w) => w['x'] != null).map((w) => w['word']), containsAll(['merda', 'ok', 'som', 'mijar', 'ponhar', 'tragar']));
    // 배우는 낱말은 겹치지 않고, 옛 철자가 남아 있지 않다(uk 12-26)
    final learn = [for (final w in words) if (w['x'] == null) w['word'] as String];
    expect(learn.toSet().length, learn.length);
    expect(learn.where(kWordRenames.containsKey), isEmpty);
    expect(learn, containsAll(kWordRenames.values));
  });

  test('분야 묶음 — 단계마다 묶음, 묶음은 20낱말 안팎', () {
    final words = [
      for (var r = 1; r <= 300; r++) CliffWord(rank: r, word: 'w$r', region: cliffKeyOf(r), ko: 'k', domain: r.isEven ? 'glue' : 'people'),
    ];
    final units = cliffUnits(words);
    expect(units.every((u) => u.words.length <= 20), isTrue);
    expect(units.every((u) => u.words.every((w) => w.region == u.region)), isTrue);
    expect(units.fold<int>(0, (a, u) => a + u.words.length), 300);
  });
}
