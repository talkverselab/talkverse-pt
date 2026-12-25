import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/script_reload.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import 'keyboard_practice_screen.dart';

/// 부록 — 정규 과정 밖의 자료 모음(베트남어앱 appendix_screen 의 틀, vi 37b8b23·1dc49a3). 배우기 맨 아래에서 연다.
/// (가) 키보드 연습 — L0 문장 따라 쓰기(ç ã õ é …), (나) 여행 포르투갈어 — 여행 낱말 200개를 20낱말 묶음 그림 카드 + 플래시카드로.
class AppendixScreen extends StatelessWidget {
  const AppendixScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(tr('부록'))),
        body: ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
          _tile(context, '⌨️', tr('키보드 연습'), tr('자주 쓰는 문장 따라 쓰기 · ç ã õ é 넣는 법'), const ValueKey('appendix-keyboard'), (_) => const KeyboardPracticeScreen()),
          const SizedBox(height: 10),
          _tile(context, '🧳', tr('여행 포르투갈어'), tr('포르투갈 여행 낱말 200개 · 20낱말 묶음 · 그림 카드와 플래시카드'), const ValueKey('appendix-travel'), (_) => const TravelWordsScreen()),
        ]),
      );

  Widget _tile(BuildContext context, String emoji, String title, String sub, Key key, WidgetBuilder to) => Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
        child: ListTile(
          key: key,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12)),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          title: Text(title, style: const TextStyle(color: AppColors.sumi, fontSize: 15.5, fontWeight: FontWeight.w800)),
          subtitle: Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: () => openPane(context, to),
        ),
      );
}

/// 여행 낱말 한 개 — [tl] = 보이는 말(관사 포함), [w] = 그림 찾기 낱말, [ic] = 그림이 없을 때 이모지.
class TravelWord {
  final String tl, w, ko, rd, ic;
  const TravelWord(this.tl, this.w, this.ko, this.rd, this.ic);
}

class TravelUnit {
  final String id, title, emoji;
  final List<TravelWord> words;
  const TravelUnit(this.id, this.title, this.emoji, this.words);
}

/// 자료 `assets/data/wordsets/travel_pt.json`(만들기 tools/travel_words_pt.py, 서버 원고가 새것이면 그것).
class TravelData {
  static const rel = 'wordsets/travel_pt.json';
  static Future<String> Function(String rel) read = (r) => ScriptSync.instance.load(r);
  static Future<List<TravelUnit>>? _f;
  static int _rev = 0; // 읽어 둔 원고의 번호 — 서버 원고가 새로 들어오면 다시 읽는다
  static Future<List<TravelUnit>> load() {
    if (_rev != ScriptSync.instance.rev) _f = null;
    _rev = ScriptSync.instance.rev;
    return _f ??= read(rel).then(parse);
  }

  static List<TravelUnit> parse(String raw) => [
        for (final u in ((jsonDecode(raw) as Map<String, dynamic>)['units'] as List).cast<Map<String, dynamic>>())
          TravelUnit(u['id'] as String, u['title'] as String, u['emoji'] as String? ?? '', [
            for (final w in (u['words'] as List).cast<Map<String, dynamic>>())
              TravelWord(w['tl'] as String, w['w'] as String? ?? '', w['ko'] as String? ?? '', w['rd'] as String? ?? '', w['ic'] as String? ?? ''),
          ]),
      ];

  static const _known = 'travel_known_v1';
  static Future<Set<String>> known() async => ((await Prefs.getInstance()).getStringList(_known) ?? const []).toSet();
  static Future<void> setKnown(Iterable<String> shown, Set<String> ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_known) ?? const []).toSet()
      ..removeAll(shown)
      ..addAll(ok);
    await p.setStringList(_known, s.toList());
  }
}

/// 여행 포르투갈어 — 묶음 목록(공항·교통·길 찾기·숙소·카페·식당·쇼핑·관광·시간·도움).
class TravelWordsScreen extends StatefulWidget {
  const TravelWordsScreen({super.key});
  @override
  State<TravelWordsScreen> createState() => _TravelWordsScreenState();
}

class _TravelWordsScreenState extends State<TravelWordsScreen> with ScriptReload {
  @override
  void onScript() => _load();

  List<TravelUnit>? _units;
  Set<String> _known = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await TravelData.load();
    final k = await TravelData.known();
    if (mounted) {
      setState(() {
        _units = u;
        _known = k;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final units = _units;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('여행 포르투갈어')), actions: const [KoReadingToggleAction()]),
      body: units == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Text(tr('포르투갈(유럽)에서 쓰는 말이에요. 명사 앞의 o·a 는 남성·여성을 나타내는 관사예요. 묶음마다 그림 카드로 보고 플래시카드로 익혀요.'),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.5)),
              ),
              for (var i = 0; i < units.length; i++) _row(i + 1, units[i]),
            ]),
    );
  }

  Widget _row(int n, TravelUnit u) {
    final k = u.words.where((w) => _known.contains(w.tl)).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
        child: ListTile(
          key: ValueKey('travel-unit-$n'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12)),
            child: Text(u.emoji, style: const TextStyle(fontSize: 22)),
          ),
          title: Text('$n. ${tr(u.title)}', style: const TextStyle(color: AppColors.sumi, fontSize: 15, fontWeight: FontWeight.w800)),
          subtitle: Text('${u.words.take(3).map((w) => w.tl).join(' · ')} …  ${trf('{0}낱말 · 아는 낱말 {1}', [u.words.length, k])}',
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
          onTap: () async {
            await openPane(context, (_) => TravelUnitScreen(title: '${u.emoji} ${tr(u.title)}', words: u.words));
            _load();
          },
        ),
      ),
    );
  }
}

/// 낱말 묶음 하나 — 그림 낱말 카드(누르면 발음) + 아래 플래시카드 단추.
class TravelUnitScreen extends StatelessWidget {
  final String title;
  final List<TravelWord> words;
  const TravelUnitScreen({super.key, required this.title, required this.words});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(title), actions: const [KoReadingToggleAction()]),
        body: LayoutBuilder(
          builder: (context, c) => GridView.builder(
            key: const ValueKey('travel-cards'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: (c.maxWidth / 170).floor().clamp(2, 5), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 0.82),
            itemCount: words.length,
            itemBuilder: (_, i) => _TravelCard(words[i]),
          ),
        ),
        bottomNavigationBar: Padding(
          padding: EdgeInsets.fromLTRB(16, 6, 16, 12 + bottomInset(context)),
          child: FilledButton.icon(
            key: const ValueKey('travel-flash'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(50)),
            icon: const Icon(Icons.style, size: 18),
            label: Text(trf('플래시카드 {0}낱말', [words.length])),
            onPressed: () => openFull(context, (_) => TravelFlashcardScreen(title: title, words: words)),
          ),
        ),
      );
}

/// 낱말 그림 — 그림 저장소에 그 낱말 그림이 있으면 그것, 없으면 이모지.
class TravelPicture extends StatelessWidget {
  final TravelWord word;
  final double emojiSize;
  const TravelPicture(this.word, {super.key, this.emojiSize = 40});
  @override
  Widget build(BuildContext context) {
    final emoji = Center(child: Text(word.ic, style: TextStyle(fontSize: emojiSize)));
    if (word.w.isEmpty || word.w.contains(' ')) return emoji;
    return FutureBuilder<String?>(
      future: ArtService.instance.urlFor(word.w),
      builder: (_, s) => s.data == null ? emoji : Image.network(s.data!, fit: BoxFit.contain, errorBuilder: (_, _, _) => emoji),
    );
  }
}

class _TravelCard extends StatelessWidget {
  final TravelWord w;
  const _TravelCard(this.w);
  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => TtsService.instance.speak(w.tl),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
            child: Column(children: [
              Expanded(child: TravelPicture(w)),
              const SizedBox(height: 6),
              Text(w.tl, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.2)),
              if (w.rd.isNotEmpty) KoReadingText(w.rd, textAlign: TextAlign.center, maxLines: 1, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
              Text(trWord(w.ko), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.beni, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

/// 플래시카드 — 그림·한국어를 보고 포르투갈어를 떠올린 뒤 뒤집는다. 아는 낱말만 체크.
class TravelFlashcardScreen extends StatefulWidget {
  final String title;
  final List<TravelWord> words;
  const TravelFlashcardScreen({super.key, required this.title, required this.words});
  @override
  State<TravelFlashcardScreen> createState() => _TravelFlashcardScreenState();
}

class _TravelFlashcardScreenState extends State<TravelFlashcardScreen> {
  late final List<TravelWord> _q = [...widget.words]..shuffle();
  final Set<String> _ok = {};
  int _i = 0, _shown = 0;
  bool _open = false, _done = false;

  Future<void> _finish() async {
    await TravelData.setKnown(_q.take(_shown).map((w) => w.tl), _ok);
    if (mounted) setState(() => _done = true);
  }

  void _next() {
    _shown = _i + 1;
    if (_i + 1 >= _q.length) {
      _finish();
    } else {
      setState(() {
        _i++;
        _open = false;
      });
    }
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(_done ? widget.title : '${widget.title} ${_i + 1} / ${_q.length}'), actions: const [KoReadingToggleAction()]),
        body: SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset(context)), child: _done ? _result() : _card())),
      );

  Widget _result() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_circle, size: 46, color: AppColors.matcha),
          const SizedBox(height: 12),
          Text(trf('{0}낱말 중 {1}낱말을 알아요', [_shown, _ok.length]), key: const ValueKey('travel-result'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.beni),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr('닫기')),
          ),
        ]),
      );

  Widget _card() {
    final w = _q[_i], on = _ok.contains(w.tl);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LinearProgressIndicator(value: _i / _q.length, minHeight: 4, color: AppColors.matcha, backgroundColor: AppColors.line),
      const SizedBox(height: 12),
      Expanded(
        child: InkWell(
          key: const ValueKey('travel-flip'),
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() => _open = !_open);
            if (_open) TtsService.instance.speak(w.tl);
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 160, height: 160, child: TravelPicture(w, emojiSize: 84)),
                const SizedBox(height: 14),
                Text(trWord(w.ko), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 14),
                if (_open) ...[
                  Text(w.tl, key: const ValueKey('travel-answer'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.beni)),
                  if (w.rd.isNotEmpty) KoReadingText(w.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight)),
                  IconButton(tooltip: tr('다시 듣기'), icon: const Icon(Icons.volume_up, color: AppColors.beni), onPressed: () => TtsService.instance.speak(w.tl)),
                ] else
                  Text(tr('카드를 누르면 뒤집혀요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('travel-know'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: on ? AppColors.matcha.withValues(alpha: 0.12) : null,
                side: BorderSide(color: on ? AppColors.matcha : AppColors.line)),
            onPressed: () => setState(() => on ? _ok.remove(w.tl) : _ok.add(w.tl)),
            icon: Icon(on ? Icons.check_circle : Icons.circle_outlined, color: on ? AppColors.matcha : AppColors.muted, size: 20),
            label: Text(tr('아는 낱말'), style: TextStyle(color: on ? AppColors.matcha : AppColors.sumi, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            key: const ValueKey('travel-next'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
            onPressed: _next,
            child: Text(_i + 1 >= _q.length ? tr('결과 보기') : tr('다음')),
          ),
        ),
      ]),
    ]);
  }
}
