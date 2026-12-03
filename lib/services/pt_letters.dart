import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';

/// 「글자와 발음」 데이터(assets/data/alphabet/pt_letters.json — tools/build_letters_pt.py 가 만든다).
/// 예시 낱말 하나: w 낱말 · ko 뜻 · rd 한글 독음(rd_pt) · r 절벽 순위(0 = 단어표 밖).
class LetterWord {
  final String w, ko, rd;
  final int r;
  const LetterWord(this.w, this.ko, this.rd, this.r);
  factory LetterWord.fromJson(Map<String, dynamic> j) =>
      LetterWord(j['w'] as String? ?? '', j['ko'] as String? ?? '', j['rd'] as String? ?? '', (j['r'] as num?)?.toInt() ?? 0);
}

/// 글자 띠의 한 칸 — 가르치는 차례(step) 안에서 한 글자·소리.
/// place = 소리 나는 곳(bilabial·labiodental·dental·alveolar·postalveolar·palatal·velar·uvular·vowel·none),
/// svg = assets/images/articulation/(svg).svg (빈 값이면 그림 없음), approx = 딱 그 소리의 그림이 없어 가장 가까운 소리의 그림.
class LetterUnit {
  final String key, glyph, cap, name, ipa, ko, why, place, svg, say;
  final int step;
  final bool approx;
  final List<String> lines;
  final List<LetterWord> examples;
  const LetterUnit({required this.key, required this.step, required this.glyph, required this.cap, required this.name, required this.ipa, required this.ko,
      required this.why, required this.lines, required this.place, required this.svg, required this.approx, required this.say, required this.examples});

  factory LetterUnit.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k] as String? ?? '';
    return LetterUnit(
      key: s('key'), step: (j['step'] as num?)?.toInt() ?? 1, glyph: s('glyph'), cap: s('cap'), name: s('name'), ipa: s('ipa'), ko: s('ko'),
      why: s('why'), lines: [for (final l in (j['lines'] as List? ?? const [])) l as String], place: s('place'), svg: s('svg'),
      approx: j['approx'] == true, say: s('say'),
      examples: [for (final e in (j['examples'] as List? ?? const [])) LetterWord.fromJson(e as Map<String, dynamic>)],
    );
  }
}

/// 가르치는 차례 한 단계(번호 · 이름 · 맨 아래 고정 한 줄).
class LetterStep {
  final int id;
  final String label, lead;
  const LetterStep(this.id, this.label, this.lead);
}

class PtLetters {
  PtLetters._();
  static final PtLetters instance = PtLetters._();

  Future<(List<LetterStep>, List<LetterUnit>)>? _f;

  Future<(List<LetterStep>, List<LetterUnit>)> load() => _f ??= () async {
        final m = json.decode(await rootBundle.loadString(assetPath('assets/data/alphabet/pt_letters.json'))) as Map<String, dynamic>;
        final steps = [
          for (final s in (m['meta']['steps'] as List)) LetterStep((s as Map)['id'] as int, s['label'] as String, s['lead'] as String),
        ];
        final units = [for (final u in (m['units'] as List)) LetterUnit.fromJson(u as Map<String, dynamic>)];
        return (steps, units);
      }();
}
