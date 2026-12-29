import 'package:flutter/foundation.dart' show visibleForTesting;

import '../data/access.dart';
import '../embed.dart';
import '../screens/episode_screen.dart';
import '../screens/grammar_lesson_screen.dart';
import 'speak_match.dart';
import '../core/l10n.dart';

/// 검색 대상 문장 — 회화 턴 + 문법 예문.
class IndexedSentence {
  final String tl; // 대상어
  final String rd; // 한글 독음
  final String ko; // 뜻
  final String source; // '회화 · 제목' | '문법 · 강의'
  final String gender; // TTS 음성
  final int? grammarStep; // 문법 예문이면 강의 번호, 회화 줄은 null(DB 에는 무료 옛 이야기만 — test/access_test.dart)
  const IndexedSentence(this.tl, this.rd, this.ko, this.source, this.gender, {this.grammarStep});

  /// 이용권 없이 잠긴 문법 강의의 예문은 찾기에 나오지 않는다(12-29). 결제하면 바로 열리게 찾을 때마다 본다.
  bool get open => grammarStep == null || Access.grammarStepOpen(grammarStep!);
}

/// 청크 = 단어 1개 또는 이어진 단어 2~3개. 검색어가 들어간 청크별로 문장을 모은다.
class ChunkHit {
  final String chunk;
  final List<IndexedSentence> sentences;
  const ChunkHit(this.chunk, this.sentences);
}

/// 전 문장 청크 역인덱스 (언어 중립 — 띄어쓰기 단위).
class ChunkIndexService {
  ChunkIndexService._();
  static final ChunkIndexService instance = ChunkIndexService._();

  final List<IndexedSentence> _all = [];
  final Map<String, Set<int>> _index = {}; // 정규화 청크 → 문장 번호
  final Map<String, Map<String, int>> _surface = {}; // 정규화 청크 → 원형 빈도
  bool _loaded = false;

  /// 지금 찾을 수 있는 문장(잠긴 것 제외).
  List<IndexedSentence> get all => [for (final s in _all) if (s.open) s];

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    await EpisodeCatalog.instance.ensureLoaded();
    final titles = {
      for (final m in EpisodeCatalog.instance.all) '${m.level}/${m.id}': m.title,
    };
    final turns = await appDb.select(appDb.turns).get();
    for (final t in turns) {
      add(IndexedSentence(
        t.es,
        t.rd ?? '',
        t.ko ?? '',
        trf('회화 · {0}', [tr(titles['${t.level}/${t.episodeId}'] ?? t.level)]),
        EpisodeCatalog.instance.speaker(t.level, t.speaker).gender,
      ));
    }
    for (final l in await GrammarLesson.loadAll()) {
      for (final p in l.patterns) {
        for (final ex in (p['examples'] as List? ?? const []).whereType<Map>()) {
          final tl = '${ex['tl'] ?? ''}';
          if (tl.isEmpty) continue;
          add(IndexedSentence(tl, '${ex['rd'] ?? ''}', '${ex['ko'] ?? ''}',
              trf('문법 · {0}', [tr(l.title)]), 'female', grammarStep: l.number));
        }
      }
    }
    _loaded = true;
  }

  static final _wordRe = RegExp(r"[\p{L}\p{M}\p{N}'’-]+", unicode: true);

  @visibleForTesting
  void add(IndexedSentence s) {
    final idx = _all.length;
    _all.add(s);
    final raw = _wordRe.allMatches(s.tl).map((m) => m.group(0)!).toList();
    for (var n = 1; n <= 3; n++) {
      for (var i = 0; i + n <= raw.length; i++) {
        final surface = raw.sublist(i, i + n).join(' ');
        final key = _norm(surface);
        if (key.isEmpty) continue;
        _index.putIfAbsent(key, () => {}).add(idx);
        final sf = _surface.putIfAbsent(key, () => {});
        sf[surface] = (sf[surface] ?? 0) + 1;
      }
    }
  }

  static String _norm(String s) => SpeakMatch.words(s).join(' ');

  static bool _hasHangul(String s) => RegExp(r'[가-힣]').hasMatch(s);

  String _display(String key) {
    final sf = _surface[key];
    if (sf == null || sf.isEmpty) return key;
    return (sf.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// 자주 나오는 단어 (검색 전 추천 칩).
  /// 등장인물 이름 — 추천 칩에서 뺀다(12-08 uk 화면 리뷰 ⑨: Minjun·Inês 가 「자주 나오는 단어」에 보였다).
  static final _names = {
    for (final n in const ['Minjun', 'Alex', 'Stella', 'Afonso', 'Ana', 'André', 'Beatriz', 'Bruno', 'Carlos', 'Carolina', 'Catarina', 'Clara', 'Daniel', 'Diogo',
      'Duarte', 'Fernanda', 'Fernando', 'Filipa', 'Filipe', 'Francisco', 'Gonçalo', 'Graça', 'Helena', 'Henrique', 'Hugo', 'Inês', 'Isabel', 'Joana', 'Joaquim',
      'João', 'Laura', 'Leonor', 'Luís', 'Margarida', 'Mariana', 'Marta', 'Martim', 'Matilde', 'Miguel', 'Nuno', 'Patrícia', 'Pedro', 'Raquel', 'Ricardo', 'Rita',
      'Rui', 'Sofia', 'Sónia', 'Teresa', 'Tiago', 'Vasco', 'Vera']) _norm(n),
  };

  List<String> topWords(int n) {
    int n0(Set<int> ids) => ids.where((i) => _all[i].open).length;
    final singles = [for (final e in _index.entries) if (n0(e.value) case final c when c > 0) MapEntry(e.key, c)].where((e) => !e.key.contains(' ') && e.key.length > 1 && !_names.contains(e.key)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in singles.take(n)) _display(e.key)];
  }

  /// 고른 화면 언어로 옮긴 뜻에 [q] 가 든 문장. 로마자는 낱말 첫머리부터 맞을 때만(「art」가 「start」에 걸리지 않게).
  static List<IndexedSentence> meaningHits(List<IndexedSentence> all, String q) {
    final l = q.trim().toLowerCase();
    if (l.isEmpty) return const [];
    final latin = RegExp(r'^[\p{Script=Latin}\p{Script=Cyrillic}]', unicode: true).hasMatch(l);
    if (latin && l.length < 2) return const [];
    final re = RegExp('${latin ? r'(?<![\p{L}])' : ''}${RegExp.escape(l)}', unicode: true);
    return [for (final s in all) if (re.hasMatch(UiLang.tr(s.ko).toLowerCase())) s];
  }

  List<ChunkHit> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final visible = all;
    // 한글 → 뜻·독음에서 찾는다.
    if (_hasHangul(q)) {
      final hits = [
        for (final s in visible)
          if (s.ko.contains(q) || s.rd.contains(q)) s,
      ];
      return hits.isEmpty ? const [] : [ChunkHit(q, hits)];
    }
    final nq = _norm(q);
    if (nq.isEmpty) return const [];
    final keys = _index.keys.where((k) => k.contains(nq) && _index[k]!.any((i) => _all[i].open)).toList()
      ..sort((a, b) {
        final ea = a == nq ? 0 : (a.startsWith(nq) ? 1 : 2);
        final eb = b == nq ? 0 : (b.startsWith(nq) ? 1 : 2);
        if (ea != eb) return ea.compareTo(eb);
        final c = _index[b]!.length.compareTo(_index[a]!.length);
        return c != 0 ? c : a.length.compareTo(b.length);
      });
    final out = [
      for (final k in keys.take(40))
        ChunkHit(_display(k), [for (final i in _index[k]!) if (_all[i].open) _all[i]]),
    ];
    // 다른 화면 언어에서는 화면에 보이는 뜻에서도 찾는다(12-26) — 포르투갈어로 찾은 것 뒤에 붙인다
    if (UiLang.code != 'ko') {
      final byMeaning = meaningHits(visible, q);
      if (byMeaning.isNotEmpty) out.add(ChunkHit(q, byMeaning));
    }
    return out;
  }
}
