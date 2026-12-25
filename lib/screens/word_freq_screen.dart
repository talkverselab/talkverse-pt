import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/level_label.dart';
import '../core/platform.dart';
import '../core/script_reload.dart';
import '../core/theme.dart';
import '../core/word_filter.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import '../services/word_lookup.dart' as lookup;

/// 절벽 단어 — 유럽판 자주 쓰는 낱말 1~2,063위를 절벽구간 L0~L4(2026-12-03 확정)로 나누고,
/// 단계 안에서는 분야별(뼈대 말·사람·시간·음식…)로 20낱말 안팎 묶음으로 보여 준다(베트남어앱 458595c 이식). 낱말은 네모 타일, 탭하면 발음.
/// 자료 = `assets/data/cliff/words_pt.json`(뜻·독음·제외 까닭)·`domains_pt.json`(순위 → 분야) — `tools/build_cliff_app_pt.py`, 서버 원고(ScriptSync)로도 받는다.
/// 제외 낱말(음향 자막·외국어 표기·비속어 등)은 지우지 않고 회색으로 까닭을 적는다.
/// 「회화 단어 포함」이면 회화에 나오지만 2,063위 밖인 낱말(`assets/data/freq/conv_words_pt.json`)이 「회화」로 뒤에 붙는다.
class WordFreqScreen extends StatefulWidget {
  const WordFreqScreen({super.key});

  @override
  State<WordFreqScreen> createState() => _WordFreqScreenState();
}

/// 절벽구간 끝 순위(2026-12-03 확정, 모집단 위 2,500개 · vi 방식): L0 45 · L1 260 · L2 454 · L3 863 · L4 2,063(학습 범위 끝).
const List<int> kCliffEnds = [45, 260, 454, 863, 2063];
const int kWordCap = 2063;
const int kUnit = 20;

/// 단계 색 — 앱 톤(파랑·초록 계열)에서 단계마다 하나. 키 = 내부 키(level_label.dart kCliffKeys).
const Map<String, Color> kCliffColors = {
  'R1': AppColors.beni,
  'R3': AppColors.lusa,
  'R4': AppColors.mar,
  'R5': AppColors.oliva,
  'R6': AppColors.irregular,
  'C': AppColors.ai,
};

/// 순위 → 내부 키(R1 = L0, R3 = L1, R4 = L2, R5 = L3, R6 = L4).
String cliffKeyOf(int rank) {
  for (var i = 0; i < kCliffEnds.length; i++) {
    if (rank <= kCliffEnds[i]) return kCliffKeys[i];
  }
  return kCliffKeys.last;
}

/// 낱말 분야(사용자 2026-12-03 「도메인별로 묶자」, vi 와 같은 키) — 자료 assets/data/cliff/domains_pt.json(순위 → 분야 키).
const Map<String, (String, String)> kDomains = {
  'glue': ('🧩', '뼈대 말'),
  'people': ('🙋', '사람·호칭'),
  'time': ('⏰', '시간·수'),
  'talk': ('💬', '말·생각'),
  'feel': ('💗', '마음·성격'),
  'action': ('🏃', '동작'),
  'state': ('✨', '모양·상태'),
  'food': ('🍽️', '음식'),
  'place': ('🚋', '장소·이동'),
  'home': ('🏠', '집·생활'),
  'things': ('🛍️', '물건·쇼핑·돈'),
  'body': ('💪', '몸·건강'),
  'work': ('💼', '일·공부'),
  'nature': ('🌿', '자연·날씨'),
  'society': ('🏛️', '사회·세상'),
  'etc': ('🔖', '그 밖의 말'),
};

class CliffWord {
  final int rank;
  final String word;
  final String region; // R1·R3·R4·R5·R6 · C(회화 단어)
  final String ko;
  final String domain;
  final String? excluded; // 가르치지 않는 까닭 — 있으면 제외 낱말(지우지 않고 보여 준다)
  String rd;
  CliffWord({required this.rank, required this.word, required this.region, required this.ko, this.domain = 'etc', this.excluded, this.rd = ''});
}

/// 한 묶음 — 같은 단계·같은 분야의 낱말 20개 안팎.
class CliffUnit {
  final String id, region, domain;
  final int part, parts;
  final List<CliffWord> words;
  const CliffUnit(this.id, this.region, this.domain, this.part, this.parts, this.words);

  String get emoji => region == 'C' ? '💬' : kDomains[domain]!.$1;
  String get title {
    final name = region == 'C' ? tr('회화 단어') : tr(kDomains[domain]!.$2);
    return parts > 1 ? '$name $part' : name;
  }
}

/// 낱말을 단계 → 분야 → 20개 안팎 묶음으로 나눈다. 한 단계에서 6개가 안 되는 분야는 「그 밖의 말」로 모은다.
List<CliffUnit> cliffUnits(List<CliffWord> words) {
  final out = <CliffUnit>[];
  final regions = <String>[];
  for (final w in words) {
    if (!regions.contains(w.region)) regions.add(w.region);
  }
  for (final r in regions) {
    final by = <String, List<CliffWord>>{};
    for (final w in words.where((w) => w.region == r)) {
      (by[r == 'C' ? 'etc' : (kDomains.containsKey(w.domain) ? w.domain : 'etc')] ??= []).add(w);
    }
    if (r != 'C') {
      for (final k in by.keys.toList()) {
        if (k != 'etc' && by[k]!.length < 6) (by['etc'] ??= []).addAll(by.remove(k)!);
      }
    }
    for (final k in kDomains.keys) {
      final list = by[k];
      if (list == null || list.isEmpty) continue;
      list.sort((a, b) => a.rank.compareTo(b.rank));
      final n = (list.length / kUnit).ceil(), per = (list.length / n).ceil();
      for (var i = 0; i < n; i++) {
        final part = list.sublist(i * per, ((i + 1) * per).clamp(0, list.length));
        if (part.isNotEmpty) out.add(CliffUnit('$r-$k-${i + 1}', r, k, i + 1, n, part));
      }
    }
  }
  return out;
}

/// 절벽 낱말 2,063개(제외 낱말 포함) — 서버 원고가 있으면 그것.
Future<List<CliffWord>> loadCliffWords() async {
  final raw = ((jsonDecode(await ScriptSync.instance.load('cliff/words_pt.json')) as Map<String, dynamic>)['words'] as List).cast<Map<String, dynamic>>();
  var dom = const <String, dynamic>{};
  try {
    dom = (jsonDecode(await ScriptSync.instance.load('cliff/domains_pt.json')) as Map<String, dynamic>)['domains'] as Map<String, dynamic>;
  } catch (_) {}
  return [
    // 12+ 기준(uk 판정 12-08): 비속어·성적 낱말·취함은 회색 「제외」 타일로도 보이지 않게 아예 뺀다(순위 번호는 그대로).
    for (final w in raw)
      if (!isOffensiveWord(w['word'] as String, (w['ko'] as String?) ?? ''))
      CliffWord(
        rank: w['rank'] as int,
        word: w['word'] as String,
        region: cliffKeyOf(w['rank'] as int),
        ko: (w['ko'] as String?) ?? '',
        rd: (w['reading'] as String?) ?? '',
        domain: (dom['${w['rank']}'] as String?) ?? 'etc',
        excluded: w['x'] as String?,
      ),
  ];
}

class _WordFreqScreenState extends State<WordFreqScreen> with ScriptReload {
  @override
  void onScript() => _load();

  List<CliffWord> _words = [];
  List<CliffWord> _conv = [];
  bool _loading = true;
  bool _withConv = false;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final words = await loadCliffWords();
    final have = {for (final w in words) w.word};
    final conv = <CliffWord>[];
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/freq/conv_words_pt.json'))) as Map<String, dynamic>;
      var n = 0;
      for (final w in (j['words'] as List).cast<Map<String, dynamic>>()) {
        final word = w['word'] as String, ko = (w['ko'] as String?) ?? '';
        if (have.contains(word) || isOffensiveWord(word, ko)) continue; // 절벽 낱말과 겹치면 빼고, 12+ 비속어도 뺀다
        conv.add(CliffWord(rank: ++n, word: word, region: 'C', ko: ko));
      }
      // 회화 단어의 독음은 단어장에 있는 말만(표면형 일치)
      final found = await lookup.WordLookup.instance.byLemmas(conv.map((e) => e.word));
      for (final e in conv) {
        e.rd = found[e.word]?.rd ?? '';
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _words = words;
      _conv = conv;
      _loading = false;
    });
  }

  Map<String, String> get _chips {
    final m = <String, String>{'ALL': tr('전체')};
    var prev = 0;
    for (var i = 0; i < kCliffEnds.length; i++) {
      m[kCliffKeys[i]] = '${kCliffNames[i]} · ${prev + 1}-${kCliffEnds[i]}';
      prev = kCliffEnds[i];
    }
    if (_withConv) m['C'] = tr('회화');
    return m;
  }

  @override
  Widget build(BuildContext context) {
    final pool = _withConv ? [..._words, ..._conv] : _words;
    final shown = _filter == 'ALL' ? pool : pool.where((w) => w.region == _filter).toList();
    final units = cliffUnits(shown);
    final chips = _chips;

    return Scaffold(
      backgroundColor: kCliffPageBg,
      appBar: AppBar(
        backgroundColor: kCliffPageBg,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('자주 쓰는 단어'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(trf('자주 쓰는 낱말 {0}개 · 분야별 묶음 · 탭하면 발음', ['2,063']), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 0.5)),
          ],
        ),
        actions: const [KoReadingToggleAction()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.beni))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(
                    children: [
                      _ModeButton(
                        label: tr('절벽구간 단어만'),
                        selected: !_withConv,
                        onTap: () => setState(() {
                          _withConv = false;
                          if (_filter == 'C') _filter = 'ALL';
                        }),
                      ),
                      const SizedBox(width: 8),
                      _ModeButton(label: trf('회화 단어 포함 (+{0})', [_conv.length]), selected: _withConv, onTap: () => setState(() => _withConv = true)),
                    ],
                  ),
                ),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final e in chips.entries)
                        _Chip(label: e.value, color: kCliffColors[e.key] ?? AppColors.sumi, selected: _filter == e.key, onTap: () => setState(() => _filter = e.key)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final cols = ((c.maxWidth - 24) / 112).floor().clamp(3, 8);
                      return ListView.builder(
                        padding: EdgeInsets.fromLTRB(12, 4, 12, 16 + bottomInset(context)),
                        itemCount: units.length,
                        itemBuilder: (context, i) {
                          final u = units[i];
                          final block = _UnitBlock(unit: u, cols: cols);
                          if (i > 0 && units[i - 1].region == u.region) return block;
                          final inR = shown.where((w) => w.region == u.region).toList();
                          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _LevelHead(region: u.region, words: inR, first: i == 0),
                            block,
                          ]);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

/// 화면 바탕 — 앱 색(초록 lusa)을 아주 옅게.
final Color kCliffPageBg = Color.alphaBlend(AppColors.lusa.withValues(alpha: 0.06), AppColors.washi);

/// 단계 머리 — 「L0 · 1~45위 · 45낱말」.
class _LevelHead extends StatelessWidget {
  final String region;
  final List<CliffWord> words;
  final bool first;
  const _LevelHead({required this.region, required this.words, required this.first});

  @override
  Widget build(BuildContext context) {
    final color = kCliffColors[region] ?? AppColors.sumi;
    final conv = region == 'C';
    return Padding(
      padding: EdgeInsets.fromLTRB(2, first ? 4 : 16, 2, 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
          child: Text(conv ? tr('회화') : cliffLabel(region), style: const TextStyle(color: AppColors.washi, fontSize: 12.5, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            conv ? trf('{0}낱말', [words.length]) : trf('{0}~{1}위 · {2}낱말', [words.first.rank, words.last.rank, words.length]),
            style: const TextStyle(color: AppColors.sumiLight, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.sumi : AppColors.washi,
              border: Border.all(color: selected ? AppColors.sumi : AppColors.line),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(label, style: TextStyle(color: selected ? AppColors.washi : AppColors.sumi, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.14) : AppColors.washi,
              border: Border.all(color: selected ? color : AppColors.line, width: selected ? 1.4 : 0.8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(label, style: TextStyle(color: selected ? color : AppColors.sumiLight, fontWeight: selected ? FontWeight.w800 : FontWeight.w700, fontSize: 12)),
          ),
        ),
      );
}

/// 한 묶음 — 단계 색의 옅은 바탕 카드: 머리줄(분야 그림·이름·낱말 수·단계) + 네모 타일 격자.
class _UnitBlock extends StatelessWidget {
  final CliffUnit unit;
  final int cols;
  const _UnitBlock({required this.unit, required this.cols});

  @override
  Widget build(BuildContext context) {
    final color = kCliffColors[unit.region] ?? AppColors.sumi;
    final teach = unit.words.where((w) => w.excluded == null).length;
    return Container(
      key: ValueKey('cliff-unit-${unit.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.06), AppColors.washi),
        border: Border.all(color: color.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
                  child: Text(unit.emoji, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(unit.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.sumi, fontSize: 14.5, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
                Text(trf('{0}낱말', [teach]), style: const TextStyle(color: AppColors.sumiLight, fontSize: 11.5, fontWeight: FontWeight.w700)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                  child: Text(unit.region == 'C' ? tr('회화') : cliffLabel(unit.region), style: const TextStyle(color: AppColors.washi, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 6, crossAxisSpacing: 6),
            itemCount: unit.words.length,
            itemBuilder: (context, i) => _WordTile(w: unit.words[i], color: color),
          ),
        ],
      ),
    );
  }
}

/// 네모 타일 — 순위·독음 · 그림(있으면) · 단어 · 뜻 한 줄. 탭하면 발음. 제외 낱말은 회색에 까닭.
class _WordTile extends StatelessWidget {
  final CliffWord w;
  final Color color;
  const _WordTile({required this.w, required this.color});

  @override
  Widget build(BuildContext context) {
    final x = w.excluded;
    final gloss = x == null ? trWord(w.ko) : '${tr('제외')} · ${tr(x)}';
    return InkWell(
      onTap: () => TtsService.instance.speak(w.word),
      child: Container(
        decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8), boxShadow: x == null ? kCardShadow : null),
        padding: const EdgeInsets.all(6),
        child: LayoutBuilder(
          builder: (context, c) {
            final art = (c.maxHeight * 0.34).clamp(24.0, 72.0);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Text(w.region == 'C' ? tr('회화') : '#${w.rank}', style: TextStyle(fontSize: 9, color: color.withValues(alpha: 0.7), fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    if (w.rd.isNotEmpty)
                      Expanded(child: KoReadingText(w.rd, maxLines: 1, textAlign: TextAlign.right, style: const TextStyle(fontSize: 9, color: AppColors.sumiLight))),
                  ],
                ),
                const SizedBox(height: 2),
                if (x == null) _Art(word: w.word, size: art) else SizedBox(height: art * 0.5),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(w.word, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: x == null ? AppColors.sumi : AppColors.muted)),
                ),
                if (gloss.isNotEmpty)
                  Text(gloss,
                      maxLines: x == null ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: x == null ? 10 : 9, color: x == null ? AppColors.sumiLight : AppColors.muted)),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 단어 그림(있으면). 공유 그림 목록의 순위는 절벽 순위와 달라 단어로만 찾는다.
class _Art extends StatelessWidget {
  final String word;
  final double size;
  const _Art({required this.word, required this.size});

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: ArtService.instance.urlFor(word),
        builder: (context, snap) {
          final url = snap.data;
          if (url == null) return SizedBox(width: size, height: size);
          return ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.25),
            child: Container(
              width: size,
              height: size,
              color: AppColors.washiDeep,
              child: Image(image: artProvider(url), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
            ),
          );
        },
      );
}
