import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/ko_reading.dart';
import '../services/tts_service.dart';
import '../services/usage.dart';

/// L0 「자주 쓰는 문장」 — 200문장, 하루 20문장 × 10일(베트남어앱 l0_course_screen 의 틀, 2026-12-02 사용자 지시 「L0 는 리뷰 없이 바로 게시」).
/// 2일차부터 **맨 위에 누적 복습(필수)** = 플래시카드: 한국어 뜻을 보고 말해 본 뒤 뒤집고, 아는 문장만 체크. 「달성률 보기」로 언제든 끝낸다.
/// 달성률 = 복습한 문장 가운데 체크한(아는) 문장의 비율 — 낮아도 그대로 보여 주고, 꾸짖는 말 없이 칭찬만 한다.
/// 자료 `assets/data/sentences/l0_sentences_pt.json`(만들기 tools/l0_sentences_pt.py). 무료. 소리는 녹음이 올라오기 전까지 기기 TTS.
class L0Item {
  final String id, tl, rd, ko;
  const L0Item(this.id, this.tl, this.rd, this.ko);
}

class L0Data {
  static const perDay = 20;
  static Future<List<L0Item>>? _f;
  static Future<List<L0Item>> load() =>
      _f ??= rootBundle.loadString(assetPath('assets/data/sentences/l0_sentences_pt.json')).then(parse);

  static List<L0Item> parse(String raw) => [
        for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
          for (final x in (s as Map<String, dynamic>)['sentences'] as List)
            L0Item(x['id'] as String, x['tl'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? ''),
      ];

  static int dayCount(List<L0Item> all) => (all.length / perDay).ceil();
  static List<L0Item> dayItems(List<L0Item> all, int day) => all.skip((day - 1) * perDay).take(perDay).toList();

  /// [day] 일차의 누적 복습 = 그 전날까지 전부.
  static List<L0Item> reviewItems(List<L0Item> all, int day) => all.take((day - 1) * perDay).toList();

  static int rate(int known, int total) => total == 0 ? 0 : (known * 100 / total).round();

  static String message(int day) {
    if (day >= 10) return tr('놀랍지 않나요? 하루 10~20분이면 2주 만에 200문장을 80% 이상 말할 수 있어요.');
    if (day >= 6) return tr('한 주 더 복습하면 80%가 돼요.');
    if (day >= 5) return tr('5일을 채웠어요. 달성률이 50% 이상 올라갈 거예요.');
    return tr('달성률이 10%가 나와도 괜찮아요. 믿고 5일만 누적 복습해 보세요.');
  }
}

/// 칭찬 — 달성률 10% 고지마다, 그리고 얼마 만에 오든. 꾸짖는 말은 없다.
class L0Cheer {
  static int step(int pct) => pct ~/ 10 * 10;

  static String? rate(int best, int pct) {
    final s = step(pct);
    if (s < 10 || s <= best) return null;
    if (s >= 100) return tr('🏆 달성률 100%! 전부 말했어요. 정말 대단해요!');
    if (s >= 80) return trf('🎉 달성률 {0}% 달성! 목표였던 80%를 넘었어요!', [s]);
    if (s >= 50) return trf('🎉 달성률 {0}% 달성! 절반을 넘었어요. 입에 붙기 시작했어요.', [s]);
    if (s >= 20) return trf('👏 달성률 {0}% 달성! 지난번보다 더 많이 말했어요.', [s]);
    return tr('👏 달성률 10% 달성! 첫 고지를 넘었어요. 이대로만 하면 돼요.');
  }

  static String gap(int? gap, int streak) {
    if (gap == null) return tr('🌱 첫 복습을 해냈어요. 시작이 제일 어려운 거예요!');
    if (gap <= 0) return tr('💪 오늘 또 했어요! 한 번 더 한 만큼 입에 더 붙어요.');
    if (gap == 1) return trf('🔥 {0}일째 매일 하고 있어요. 최고예요!', [streak]);
    if (gap <= 3) return tr('👍 3일 안에 돌아왔어요. 잊기 전에 딱 맞춰 왔어요!');
    if (gap <= 7) return tr('😊 일주일 안에 돌아왔어요. 다시 온 게 제일 잘한 거예요!');
    return tr('🤗 다시 돌아왔어요! 돌아온 것만으로 충분히 잘했어요.');
  }

  /// 복습 한 번을 기록하고 칭찬 줄들을 돌려준다.
  static Future<List<String>> record(int pct, {DateTime? now}) async {
    final p = await Prefs.getInstance();
    final t = now ?? DateTime.now();
    final today = DateTime(t.year, t.month, t.day);
    final lastRaw = p.getString('l0_last_v1');
    final last = lastRaw == null ? null : DateTime.tryParse(lastRaw);
    final g = last == null ? null : today.difference(last).inDays;
    var streak = p.getInt('l0_streak_v1') ?? 0;
    streak = g == null ? 1 : g <= 0 ? (streak < 1 ? 1 : streak) : g == 1 ? streak + 1 : 1;
    final best = p.getInt('l0_best_v1') ?? 0;
    final out = [?rate(best, pct), gap(g, streak)];
    await p.setString('l0_last_v1', today.toIso8601String());
    await p.setInt('l0_streak_v1', streak);
    if (step(pct) > best) await p.setInt('l0_best_v1', step(pct));
    return out;
  }
}

class L0Progress {
  static const _days = 'l0_days_v1', _known = 'l0_known_v1', _rate = 'l0_rate_v1';

  static Future<Set<int>> doneDays() async =>
      ((await Prefs.getInstance()).getStringList(_days) ?? const []).map(int.parse).toSet();

  static Future<void> markDay(int day) async {
    final p = await Prefs.getInstance();
    await p.setStringList(_days, ({...?p.getStringList(_days), '$day'}).toList());
  }

  static Future<Set<String>> known() async => ((await Prefs.getInstance()).getStringList(_known) ?? const []).toSet();

  static Future<void> setKnown(Iterable<String> shown, Set<String> ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_known) ?? const []).toSet()
      ..removeAll(shown)
      ..addAll(ok);
    await p.setStringList(_known, s.toList());
  }

  static Future<int?> lastRate() async => (await Prefs.getInstance()).getInt(_rate);
  static Future<void> setRate(int pct) async => (await Prefs.getInstance()).setInt(_rate, pct);
}

/// 달성률 막대.
class L0Meter extends StatelessWidget {
  final int pct;
  const L0Meter({super.key, required this.pct});
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(tr('달성률'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.sumiLight)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(value: pct / 100, minHeight: 9, backgroundColor: AppColors.line, color: AppColors.matcha),
          ),
        ),
        const SizedBox(width: 10),
        Text('$pct%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.sumi)),
      ]);
}

/// 과정 첫 화면 — 일차 목록.
class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  List<L0Item>? _all;
  Set<int> _done = {};
  int? _rate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final done = await L0Progress.doneDays();
    final rate = await L0Progress.lastRate();
    if (!mounted) return;
    setState(() {
      _all = all;
      _done = done;
      _rate = rate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('L0 자주 쓰는 문장 200')), actions: const [KoReadingToggleAction()]),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Text(tr('하루 10~20분, 2주 만에 200문장'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
              const SizedBox(height: 6),
              Text(tr('하루 20문장. 2일차부터는 누적 복습이 맨 위에 옵니다. 처음엔 달성률이 10%여도 괜찮아요 — 5일이면 50% 이상, 한 주 더 복습하면 80%가 됩니다.'),
                  style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
              if (_rate != null) ...[const SizedBox(height: 12), L0Meter(pct: _rate!)],
              const SizedBox(height: 12),
              for (var d = 1; d <= L0Data.dayCount(all); d++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppColors.washi,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
                    child: InkWell(
                      key: ValueKey('l0-day-$d'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        await openPane(context, (_) => L0DayScreen(day: d));
                        _load();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        child: Row(children: [
                          SizedBox(width: 58, child: Text(trf('{0}일차', [d]), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.beni))),
                          Expanded(
                            child: Text(
                              d == 1 ? trf('새 문장 {0}개', [L0Data.dayItems(all, d).length]) : trf('누적 복습 {0}문장 → 새 문장 {1}개', [(d - 1) * L0Data.perDay, L0Data.dayItems(all, d).length]),
                              style: const TextStyle(fontSize: 13.5, color: AppColors.sumi, fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (_done.contains(d)) const Icon(Icons.check_circle, color: AppColors.matcha, size: 20) else const Icon(Icons.chevron_right, color: AppColors.muted),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
    );
  }
}

/// 하루치 — (2일차부터) 누적 복습 → 새 문장 20개.
class L0DayScreen extends StatefulWidget {
  final int day;
  const L0DayScreen({super.key, required this.day});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;

  @override
  void initState() {
    super.initState();
    Usage.l0Day(widget.day);
    L0Data.load().then((a) {
      if (mounted) setState(() => _all = a);
    });
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = _all, d = widget.day;
    if (all == null) return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    final prev = L0Data.reviewItems(all, d), nw = L0Data.dayItems(all, d);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(trf('{0}일차', [d])), actions: const [KoReadingToggleAction()]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
        if (prev.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.beni)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text(tr('누적 복습'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.sumi)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(color: AppColors.beni, borderRadius: BorderRadius.circular(4)),
                  child: Text(tr('필수'), style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ]),
              const SizedBox(height: 6),
              Text(L0Data.message(d), style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.45)),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('l0-review'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(46)),
                onPressed: () => openFull(context, (_) => L0ReviewScreen(items: prev, day: d)),
                child: Text(trf('지금까지 배운 {0}문장 다시 말해 보기', [prev.length])),
              ),
            ]),
          ),
        Text(trf('새 문장 {0}개 · 누르면 들려요', [nw.length]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.beni)),
        const SizedBox(height: 8),
        for (var i = 0; i < nw.length; i++) L0Card(item: nw[i], no: i + 1),
      ]),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('l0-day-done'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
          onPressed: () async {
            await L0Progress.markDay(d);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(tr('오늘 문장 다 봤어요')),
        ),
      ),
    );
  }
}

class L0Card extends StatelessWidget {
  final L0Item item;
  final int no;
  const L0Card({super.key, required this.item, required this.no});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.washi,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => TtsService.instance.speak(item.tl),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 26, child: Text('$no', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.beni))),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.tl, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.35)),
                    if (item.rd.isNotEmpty) KoReadingText(item.rd, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
                    const SizedBox(height: 2),
                    Text(item.ko, style: const TextStyle(fontSize: 13.5, color: AppColors.beni, fontWeight: FontWeight.w600)),
                  ]),
                ),
                const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.volume_up, color: AppColors.beni, size: 20)),
              ]),
            ),
          ),
        ),
      );
}

/// 누적 복습 — 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고, 아는 문장만 체크한다. 끝나면 달성률과 칭찬.
class L0ReviewScreen extends StatefulWidget {
  final List<L0Item> items;
  final int day;
  const L0ReviewScreen({super.key, required this.items, required this.day});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  late final List<L0Item> _q = [...widget.items]..shuffle();
  final Set<String> _ok = {};
  int _i = 0;
  bool _open = false, _done = false;
  int _shown = 0;
  List<String> _cheer = const [];

  Future<void> _finish() async {
    final shown = _q.take(_shown).toList();
    final pct = L0Data.rate(_ok.length, shown.length);
    await L0Progress.setKnown(shown.map((e) => e.id), _ok);
    await L0Progress.setRate(pct);
    final cheer = await L0Cheer.record(pct);
    if (!mounted) return;
    setState(() {
      _done = true;
      _cheer = cheer;
    });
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
        appBar: AppBar(title: Text(_done ? tr('누적 복습 끝') : '${tr('누적 복습')} ${_i + 1} / ${_q.length}')),
        body: SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset(context)), child: _done ? _result() : _card())),
      );

  Widget _result() {
    final shown = _shown, pct = L0Data.rate(_ok.length, shown);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 12),
      L0Meter(pct: pct),
      const SizedBox(height: 10),
      Text(trf('{0}문장 중 {1}문장을 알아요', [shown, _ok.length]), key: const ValueKey('l0-result'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.sumi)),
      const SizedBox(height: 14),
      for (final c in _cheer)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
          child: Text(c, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.4)),
        ),
      Text(L0Data.message(widget.day), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.45)),
      const Spacer(),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(tr('새 문장 보러 가기')),
      ),
    ]);
  }

  Widget _card() {
    final x = _q[_i], on = _ok.contains(x.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: InkWell(
          key: const ValueKey('l0-flip'),
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() => _open = !_open);
            if (_open) TtsService.instance.speak(x.tl);
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
            alignment: Alignment.center,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(x.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
              const SizedBox(height: 16),
              if (_open) ...[
                Text(x.tl, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.beni, height: 1.35)),
                if (x.rd.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: KoReadingText(x.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight))),
                IconButton(tooltip: tr('다시 듣기'), icon: const Icon(Icons.volume_up, color: AppColors.beni), onPressed: () => TtsService.instance.speak(x.tl)),
              ] else ...[
                Text(tr('포르투갈어로 말해 보세요'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.beni)),
                const SizedBox(height: 6),
                Text(tr('카드를 누르면 뒤집혀요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      // 아는 문장만 체크한다 — 체크하지 않은 문장은 그냥 넘어간다
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('l0-know'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: on ? AppColors.matcha.withValues(alpha: 0.12) : null, side: BorderSide(color: on ? AppColors.matcha : AppColors.line)),
            onPressed: () => setState(() => on ? _ok.remove(x.id) : _ok.add(x.id)),
            icon: Icon(on ? Icons.check_circle : Icons.circle_outlined, color: on ? AppColors.matcha : AppColors.muted, size: 20),
            label: Text(tr('아는 문장'), style: TextStyle(color: on ? AppColors.matcha : AppColors.sumi, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            key: const ValueKey('l0-next'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
            onPressed: _next,
            child: Text(_i + 1 >= _q.length ? tr('달성률 보기') : tr('다음')),
          ),
        ),
      ]),
      TextButton(
        key: const ValueKey('l0-stop'),
        onPressed: () {
          _shown = _i + 1;
          _finish();
        },
        child: Text(tr('여기까지 하고 달성률 보기')),
      ),
    ]);
  }
}
