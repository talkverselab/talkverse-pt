import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/prefs.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'word_lookup.dart';

/// 문법 사항 하나(「문법 한 장」 카드).
class GrammarPoint {
  final String id, title, ko;
  const GrammarPoint(this.id, this.title, this.ko);
}

/// 그 편에서 뽑은 문법 사항 + 처음 나온 턴·그 말 + 나온 턴 수.
class GrammarHit {
  final GrammarPoint point;
  final DialogueTurn? turn;
  final String word;
  final int count;
  const GrammarHit(this.point, this.turn, this.word, this.count);
}

/// 회화 앞 「새 단어」·「문법 한 장」과 「누적 단어 포함」 밑줄 자료(베트남어앱 12-02 흐름을 옮김, 2026-12-03).
/// 자료는 `tools/build_episode_intro_pt.py` 가 미리 만든 `assets/data/pt-PT/episode_intro.json` —
/// 포르투갈어는 활용이 많아 원형(레마) 잡기를 spaCy 로 미리 해 둔다(`tools/progress_pt.py` 의 `toks()` 와 같은 방법).
/// 새 단어 = 그 편의 원형 가운데 L0(빈도 1~45위)가 아니고 뜻이 있는 것. 누적 단어 = 절벽 낱말(2,063위 이내).
class EpisodeIntro {
  EpisodeIntro._();
  static final EpisodeIntro instance = EpisodeIntro._();

  static const maxGrammar = 5;

  Future<void>? _loading;
  String note = '';
  final Map<String, GrammarPoint> _points = {};
  final List<String> _order = [];
  final Map<String, WordEntry> _words = {}; // 열쇠 「a#c」처럼 # 뒤는 글자가 같은 다른 말의 갈래 — 화면에는 # 앞만
  Map<String, dynamic> _eps = const {};
  final Map<String, List<Lemma>> _cum = {};

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/pt-PT/episode_intro.json'))) as Map<String, dynamic>;
      note = j['note'] as String? ?? '';
      for (final p in (j['points'] as List).cast<Map<String, dynamic>>()) {
        final g = GrammarPoint(p['id'] as String, p['title'] as String, p['ko'] as String);
        _points[g.id] = g;
        _order.add(g.id);
      }
      (j['words'] as Map<String, dynamic>).forEach((k, v) {
        final l = v as List;
        _words[k] = WordEntry(word: k.split('#').first, ko: '${l[0]}', rd: '${l[1]}', rank: (l[2] as int) > 0 ? l[2] as int : null);
      });
      _eps = j['episodes'] as Map<String, dynamic>;
      (j['cum'] as Map<String, dynamic>).forEach((tl, v) {
        _cum[tl] = [for (final x in (v as List)) Lemma('${(x as List)[0]}', '${x[1]}', '')];
      });
    } catch (_) {}
  }

  /// 편 열쇠 — 성별판은 「성별/id」, 옛 L1 이야기는 id 그대로.
  Map<String, dynamic>? _ep(Dialogue d) =>
      (_eps['${LearnerPrefs.gender.value}/${d.id}'] ?? _eps[d.id] ?? _eps['male/${d.id}']) as Map<String, dynamic>?;

  WordEntry? word(String lemma) => _words[lemma];
  List<String> get pointOrder => List.unmodifiable(_order);

  /// 이 편의 새 낱말(나오는 차례, 겹침 없이) — (단어, 회화 속 모양).
  Future<List<(WordEntry, String)>> newWords(Dialogue d) async {
    await ensureLoaded();
    final e = _ep(d);
    if (e == null) return const [];
    return [
      for (final x in (e['new'] as List? ?? const []))
        if (_words['${(x as List)[0]}'] != null) (_words['${x[0]}']!, '${x[1]}'),
    ];
  }

  /// 이 편의 문법 사항 — 많이 나온 것부터 [maxGrammar]개(만들 때 이미 정렬).
  Future<List<GrammarHit>> grammar(Dialogue d) async {
    await ensureLoaded();
    final e = _ep(d);
    if (e == null) return const [];
    final out = <GrammarHit>[];
    for (final h in (e['grammar'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      final p = _points[h['id']];
      if (p == null) continue;
      final num = h['turn'] as int? ?? 0;
      out.add(GrammarHit(p, d.turns.where((t) => t.num == num).firstOrNull, h['word'] as String? ?? '', h['n'] as int? ?? 1));
      if (out.length >= maxGrammar) break;
    }
    return out;
  }

  /// 문장(원문 tl, `{name}` 그대로)의 누적 단어 — [표면형, 원형]. 없으면 빈 목록.
  List<Lemma> cumOf(String tl) => _cum[tl] ?? const [];
}

/// 회화의 「누적 단어 포함」 — 켜면 앞 단계에서 배운 것으로 치는 낱말(절벽 낱말)에도 노란 줄을 긋고 누르면 단어 창을 띄운다.
/// 자주 쓰는 문장(L0)을 건너뛰고 회화부터 보는 사람용(베트남어앱 12-02).
class CumWordsPrefs {
  CumWordsPrefs._();
  static const _key = 'show_cum_words';
  static final ValueNotifier<bool> show = ValueNotifier<bool>(false);
  static Future<void>? _loading;

  static Future<void> ensureLoaded() => _loading ??= () async {
        show.value = (await Prefs.getInstance()).getBool(_key) ?? false;
      }();

  static Future<void> toggle() async {
    show.value = !show.value;
    (await Prefs.getInstance()).setBool(_key, show.value);
  }
}
