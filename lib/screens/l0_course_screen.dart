import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/script_reload.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/dialogue_audio.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/speak_match.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../services/usage.dart';

/// L0 「자주 쓰는 문장」 — 200문장을 상황 17묶음(12문장 안팎)으로(2026-12-03, 베트남어앱 l0_course_screen 구조 — vi 502328f·4667a0c).
/// 묶음마다 새 단어 → 문법 한 장 → 문장 → 플래시카드 → 문장 말하기(건너뛰기 있음) 차례. 둘째 묶음부터 문장 위에 **누적 복습(필수)**.
/// 묶음은 동네 지도의 장소(광장·카페·가게·역…) 핀에 걸려 있다. 누적 복습 = 플래시카드: 한국어 뜻을 보고 말해 본 뒤 뒤집고 아는 문장만 체크.
/// 달성률 = 복습한 문장 가운데 아는 문장의 비율 — 낮아도 그대로 보여 주고 칭찬만 한다.
/// 자료 `assets/data/sentences/l0_sentences_pt.json`(만들기 tools/l0_sentences_pt.py, 서버 원고가 새것이면 그것 — tools/script_publish.py).
/// 문장 id·글은 처음 판 그대로 — 녹음은 글자로 찾는다(DialogueAudio.sentenceLine). 옛 일차 진도(l0_days_v1)는 [L0Progress.migrate] 가 묶음으로 옮긴다.
class L0Item {
  final String id, tl, rd, ko;
  const L0Item(this.id, this.tl, this.rd, this.ko);
}

/// 새 단어 카드 한 장(기본형·뜻·독음).
class L0Word {
  final String w, ko, rd;
  const L0Word(this.w, this.ko, this.rd);
}

/// 문법 한 장의 한 사항 — [ex] = 예문(문장 id), [word] = 예문에서 굵게 할 말.
class L0Grammar {
  final String id, title, ko, ex, word;
  const L0Grammar(this.id, this.title, this.ko, this.ex, this.word);
}

/// 상황 묶음.
class L0Sit {
  final String id, title, place;
  final List<L0Item> items;
  final List<L0Word> words;
  final List<L0Grammar> grammar;
  const L0Sit(this.id, this.title, this.place, this.items, this.words, this.grammar);
}

/// 동네 지도의 장소 — 자리는 지도 폭·높이에 대한 비율(그림 지도용 ix·iy, 없으면 옛 x·y).
class L0Place {
  /// 장소 이름 — 화면 문구로 뽑혀 번역된다(낱말 뜻 「회사 = company」보다 화면 문구가 이긴다). 자료의 name 과 같게 둘 것.
  static const names = ['집', '가게', '카페', '회사', '학교', '지하철역', '트램 정류장', '공원'];

  final String id, name, emoji;
  final double x, y;
  const L0Place(this.id, this.name, this.emoji, this.x, this.y);
}

class L0Course {
  final List<L0Sit> sits;
  final List<L0Place> places;
  /// 옛 판(하루 20문장 × 10일)의 일차별 문장 id — 옛 진도 옮기기용.
  final List<List<String>> v1Days;
  const L0Course(this.sits, this.places, this.v1Days);

  List<L0Item> get all => [for (final s in sits) ...s.items];
  L0Item? byId(String id) {
    for (final s in sits) {
      for (final x in s.items) {
        if (x.id == id) return x;
      }
    }
    return null;
  }

  /// [n] 번째 묶음(1부터)의 누적 복습 = 앞 묶음 전부.
  List<L0Item> reviewOf(int n) => [for (final s in sits.take(n - 1)) ...s.items];

  /// 장소별 묶음 번호(1부터).
  Map<String, List<int>> byPlace() {
    final m = <String, List<int>>{};
    for (var i = 0; i < sits.length; i++) {
      (m[sits[i].place] ??= []).add(i + 1);
    }
    return m;
  }
}

class L0Data {
  static const rel = 'sentences/l0_sentences_pt.json';
  /// 원고 읽기 — 서버 판이 있으면 그것(시험에서는 바꿔 끼운다).
  static Future<String> Function(String rel) read = (r) => ScriptSync.instance.load(r);
  static Future<L0Course>? _f;
  static void clear() => _f = null;
  static int _rev = 0; // 읽어 둔 원고의 번호 — 서버 원고가 새로 들어오면 다시 읽는다
  static Future<L0Course> load() {
    if (_rev != ScriptSync.instance.rev) clear();
    _rev = ScriptSync.instance.rev;
    return _f ??= read(rel).then(parse);
  }

  static L0Item _item(Map<String, dynamic> x) => L0Item(x['id'] as String, x['tl'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? '');

  static L0Course parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final sits = [
      for (final s in (j['sets'] as List).cast<Map<String, dynamic>>())
        L0Sit(
          s['id'] as String,
          s['title'] as String? ?? '',
          s['place'] as String? ?? '',
          [for (final x in (s['sentences'] as List).cast<Map<String, dynamic>>()) _item(x)],
          [for (final w in (s['words'] as List? ?? const []).cast<Map<String, dynamic>>()) L0Word(w['w'] as String, w['ko'] as String? ?? '', w['rd'] as String? ?? '')],
          [
            for (final g in (s['grammar'] as List? ?? const []).cast<Map<String, dynamic>>())
              L0Grammar(g['id'] as String, g['title'] as String, g['ko'] as String? ?? '', g['ex'] as String? ?? '', g['word'] as String? ?? ''),
          ],
        ),
    ];
    final places = [
      for (final p in (j['places'] as List? ?? const []).cast<Map<String, dynamic>>())
        L0Place(p['id'] as String, p['name'] as String, p['emoji'] as String? ?? '📍', ((p['ix'] ?? p['x']) as num).toDouble(), ((p['iy'] ?? p['y']) as num).toDouble()),
    ];
    final v1 = [for (final d in (j['v1_days'] as List? ?? const [])) (d as List).cast<String>()];
    return L0Course(sits, places, v1);
  }

  static int rate(int known, int total) => total == 0 ? 0 : (known * 100 / total).round();
  static int rateOf(Set<String> known, List<L0Item> items) => rate(items.where((x) => known.contains(x.id)).length, items.length);

  /// 누적 복습 안내 — 묶음이 12문장이 되어 고비를 묶음 수로(8묶음 ≈ 100문장, 17묶음 = 200문장).
  static String message(int n) {
    if (n >= 17) return tr('놀랍지 않나요? 하루 10~20분이면 200문장을 80% 이상 말할 수 있어요.');
    if (n >= 9) return tr('계속 복습하면 80%가 돼요.');
    if (n >= 8) return tr('여덟 묶음을 채웠어요. 달성률이 50% 이상 올라갈 거예요.');
    return tr('달성률이 10%가 나와도 괜찮아요. 믿고 묶음마다 누적 복습해 보세요.');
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

/// 기록 — 아는 문장(문장 id, 옛 판과 같은 키), 배운 문장, 끝낸 묶음, 누적 복습을 마친 묶음, 말하기에 통과한 문장.
class L0Progress {
  static const _known = 'l0_known_v1', _rate = 'l0_rate_v1';
  static const _oldDays = 'l0_days_v1', _migrated = 'l0_migrated_v2';
  static const _seen = 'l0_seen_v2', _done = 'l0_done_v2', _rev = 'l0_rev_v2', _spoken = 'l0_spoken_v2';

  static Future<Set<String>> _get(String k) async => ((await Prefs.getInstance()).getStringList(k) ?? const []).toSet();
  static Future<void> _add(String k, Iterable<String> v) async {
    final p = await Prefs.getInstance();
    await p.setStringList(k, ({...?p.getStringList(k), ...v}).toList());
  }

  static Future<Set<String>> known() => _get(_known);
  static Future<Set<String>> seen() => _get(_seen);
  static Future<Set<String>> done() => _get(_done);
  static Future<Set<String>> reviewed() => _get(_rev);
  static Future<Set<String>> spoken() => _get(_spoken);
  static Future<void> markSeen(Iterable<String> ids) => _add(_seen, ids);
  static Future<void> markDone(String sit) => _add(_done, [sit]);
  static Future<void> markReviewed(String sit) => _add(_rev, [sit]);
  static Future<void> markSpoken(Iterable<String> ids) => _add(_spoken, ids);

  static Future<void> setKnown(Iterable<String> shown, Set<String> ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_known) ?? const []).toSet()
      ..removeAll(shown)
      ..addAll(ok);
    await p.setStringList(_known, s.toList());
  }

  static Future<int?> lastRate() async => (await Prefs.getInstance()).getInt(_rate);
  static Future<void> setRate(int pct) async => (await Prefs.getInstance()).setInt(_rate, pct);

  /// 옛 판(하루 20문장, `l0_days_v1` = 다 본 일차) 진도를 묶음으로 옮긴다 — 한 번만. 옛 키는 지우지 않는다.
  /// 다 본 일차의 문장과 복습에서 「아는 문장」으로 체크한 문장 = 배운 문장. 문장이 전부 배운 문장인 묶음 = 끝낸 묶음(누적 복습도 한 것으로).
  static Future<void> migrate(L0Course c) async {
    final p = await Prefs.getInstance();
    if (p.getBool(_migrated) ?? false) return;
    final days = (p.getStringList(_oldDays) ?? const []).map(int.tryParse).whereType<int>();
    final learned = <String>{
      for (final d in days)
        if (d >= 1 && d <= c.v1Days.length) ...c.v1Days[d - 1],
      ...?p.getStringList(_known),
    };
    if (learned.isNotEmpty) {
      await _add(_seen, learned);
      final full = [for (final s in c.sits) if (s.items.every((x) => learned.contains(x.id))) s.id];
      await _add(_done, full);
      await _add(_rev, full);
    }
    await p.setBool(_migrated, true);
  }
}

const _green = AppColors.matcha;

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
        Text('$pct%', key: const ValueKey('l0-rate'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.sumi)),
      ]);
}

/// 과정 첫 화면 — 동네 지도(장소 핀 = 상황 묶음) + 묶음 목록.
class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> with ScriptReload {
  @override
  void onScript() => _load();

  L0Course? _c;
  Set<String> _known = {}, _seen = {}, _done = {}, _rev = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await L0Data.load();
    await L0Progress.migrate(c);
    final k = await L0Progress.known(), s = await L0Progress.seen(), d = await L0Progress.done(), r = await L0Progress.reviewed();
    if (!mounted) return;
    setState(() {
      _c = c;
      _known = k;
      _seen = s;
      _done = d;
      _rev = r;
    });
  }

  bool _isDone(L0Course c, int n) {
    final id = c.sits[n - 1].id;
    return _done.contains(id) && (n == 1 || _rev.contains(id));
  }

  Future<void> _open(int n) async {
    await openPane(context, (_) => L0BundleScreen(index: n));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('자주 쓰는 문장 200')), actions: const [KoReadingToggleAction()]),
      body: c == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Text(tr('하루 10~20분, 상황 17곳에서 200문장'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
              const SizedBox(height: 6),
              Text(tr('한 묶음 12문장. 새 단어 → 문법 한 장 → 문장 → 플래시카드 → 말하기 차례로 배워요. 둘째 묶음부터는 누적 복습이 맨 위에 옵니다. 처음엔 달성률이 10%여도 괜찮아요.'),
                  style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5)),
              const SizedBox(height: 12),
              L0Meter(pct: L0Data.rateOf(_known, c.all)),
              const SizedBox(height: 10),
              Builder(builder: (context) {
                final seen = [for (final x in c.all) if (_seen.contains(x.id)) x];
                return OutlinedButton.icon(
                  key: const ValueKey('l0-review-all'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: seen.isEmpty
                      ? null
                      : () async {
                          await openFull(context, (_) => L0ReviewScreen(items: seen, day: 0));
                          _load();
                        },
                  icon: const Icon(Icons.style, size: 18),
                  label: Text(seen.isEmpty ? tr('복습 — 첫 묶음을 먼저 열어 보세요') : trf('복습 · 플래시카드 {0}문장', [seen.length])),
                );
              }),
              if (c.places.isNotEmpty) ...[
                const SizedBox(height: 14),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: L0PlaceMap(
                      key: const ValueKey('l0-map'),
                      places: [for (final p in c.places) if (c.byPlace().containsKey(p.id)) p],
                      done: {for (final e in c.byPlace().entries) e.key: e.value.where((n) => _isDone(c, n)).length},
                      onTap: (p) => _sheet(c, p),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(tr('장소를 누르면 그곳의 상황이 펼쳐져요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                child: Text(tr('상황 목록 · 위에서부터 차례로'), style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              for (var n = 1; n <= c.sits.length; n++) _row(c, n),
            ]),
    );
  }

  void _sheet(L0Course c, L0Place p) {
    final ns = c.byPlace()[p.id] ?? const <int>[];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.washi,
      builder: (sheet) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Text(p.emoji, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 10),
              Text('${tr(p.name)} · ${trf('상황 {0}개', [ns.length])}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
            ]),
          ),
          for (final n in ns) _row(c, n, before: () => Navigator.pop(sheet)),
        ]),
      ),
    );
  }

  Widget _row(L0Course c, int n, {VoidCallback? before}) {
    final s = c.sits[n - 1], done = _isDone(c, n);
    final place = c.places.where((p) => p.id == s.place).firstOrNull;
    final seen = s.items.where((x) => _seen.contains(x.id)).length;
    final sub = n == 1 ? trf('새 문장 {0}개', [s.items.length]) : trf('누적 복습 {0}문장 → 새 문장 {1}개', [c.reviewOf(n).length, s.items.length]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          key: ValueKey(before == null ? 'l0-day-$n' : 'l0-map-day-$n'),
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            before?.call();
            _open(n);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: done ? _green.withValues(alpha: 0.12) : AppColors.washiDeep, borderRadius: BorderRadius.circular(11)),
                child: done
                    ? const Icon(Icons.check_rounded, color: _green)
                    : Text('$n', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.beni, fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${place?.emoji ?? ''} ${tr(s.title)}'.trim(), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  Text(!done && seen > 0 ? '$sub · ${trf('본 문장 {0}/{1}', [seen, s.items.length])}' : sub,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 동네 지도 — 그림 파일 없이 길·공원·강을 그리고(저작권 있는 그림을 쓰지 않음) 장소 핀을 얹는다. 핀 위 숫자 = 그곳에서 끝낸 묶음 수.
class L0PlaceMap extends StatelessWidget {
  final List<L0Place> places;
  final Map<String, int> done;
  final void Function(L0Place) onTap;
  const L0PlaceMap({super.key, required this.places, required this.done, required this.onTap});

  static const aspect = 1.5;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: aspect,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
          child: LayoutBuilder(builder: (context, c) {
            final pin = (c.maxWidth / 10).clamp(44.0, 56.0);
            return Stack(children: [
              // 그림 지도 = 서버 art/map/pt/l0_town.jpg(모든 나라 같은 배치, 12-13 uk L0_MAP_GUIDE). 못 읽으면 코드로 그린 동네
              Positioned.fill(
                child: Image.asset(assetPath('assets/images/map/l0_town.jpg'), fit: BoxFit.cover, errorBuilder: (_, _, _) => const CustomPaint(painter: _TownPainter())),
              ),
              for (final p in places)
                Positioned(
                  left: p.x * c.maxWidth - pin,
                  top: p.y * c.maxHeight - pin * 0.6,
                  width: pin * 2,
                  child: _Pin(place: p, size: pin, done: done[p.id] ?? 0, onTap: () => onTap(p)),
                ),
            ]);
          }),
        ),
      );
}

/// 동네 바탕 — 땅·강·공원·길(격자와 대각선 큰길)·건물 블록. 장소 좌표(tools/l0_sentences_pt.py PLACES)와 어울리게 잡았다.
class _TownPainter extends CustomPainter {
  const _TownPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFF4EFE3));
    // 강(아래쪽)
    final river = Path()
      ..moveTo(0, h * 0.90)
      ..quadraticBezierTo(w * 0.35, h * 0.84, w * 0.6, h * 0.92)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.88)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(river, Paint()..color = const Color(0xFFBFDDF2));
    // 공원(왼쪽 아래)
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.14, h * 0.74), width: w * 0.26, height: h * 0.26), Paint()..color = const Color(0xFFCDE7C4));
    // 건물 블록
    final block = Paint()..color = const Color(0xFFE6DCC8);
    for (final r in const [
      [0.03, 0.05, 0.14, 0.17], [0.30, 0.04, 0.17, 0.15], [0.66, 0.05, 0.20, 0.10], [0.30, 0.24, 0.14, 0.12], [0.62, 0.28, 0.14, 0.14],
      [0.40, 0.70, 0.18, 0.12], [0.78, 0.66, 0.18, 0.14], [0.78, 0.36, 0.18, 0.08], [0.03, 0.42, 0.14, 0.14],
    ]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * r[0], h * r[1], w * r[2], h * r[3]), const Radius.circular(6)), block);
    }
    // 길
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = (w / 34).clamp(6.0, 16.0)
      ..strokeCap = StrokeCap.round;
    final edge = Paint()
      ..color = const Color(0xFFD9CFBB)
      ..strokeWidth = road.strokeWidth + 2
      ..strokeCap = StrokeCap.round;
    final lines = [
      [0.0, 0.40, 1.0, 0.40], [0.0, 0.22, 0.6, 0.22], [0.24, 0.0, 0.24, 0.9], [0.56, 0.0, 0.56, 0.86], [0.24, 0.56, 1.0, 0.56], [0.88, 0.0, 0.88, 0.86],
      [0.08, 0.92, 0.50, 0.44], // 대각선 큰길(공원 → 광장)
    ];
    for (final p in [edge, road]) {
      for (final l in lines) {
        canvas.drawLine(Offset(w * l[0], h * l[1]), Offset(w * l[2], h * l[3]), p);
      }
    }
    // 광장(가운데 둥근 마당)
    canvas.drawCircle(Offset(w * 0.5, h * 0.44), (w / 16).clamp(14.0, 34.0), Paint()..color = const Color(0xFFF7F3EA));
    canvas.drawCircle(
        Offset(w * 0.5, h * 0.44),
        (w / 16).clamp(14.0, 34.0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFD9CFBB));
    // 트램 선로(점선)
    final rail = Paint()
      ..color = const Color(0xFFB8A98C)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < w; x += 10) {
      canvas.drawLine(Offset(x, h * 0.40), Offset(x + 5, h * 0.40), rail);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Pin extends StatelessWidget {
  final L0Place place;
  final double size;
  final int done;
  final VoidCallback onTap;
  const _Pin({required this.place, required this.size, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tr(place.name),
        child: GestureDetector(
          key: ValueKey('l0-pin-${place.id}'),
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.beni, width: 2),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 6, offset: const Offset(0, 2))],
                ),
                child: Text(place.emoji, style: TextStyle(fontSize: size * 0.46)),
              ),
              if (done > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.matcha, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
                    child: Text('$done', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
            ]),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(place.name, maxLines: 1, style: TextStyle(fontSize: (size * 0.26).clamp(10.0, 13.0), fontWeight: FontWeight.w800, color: AppColors.beni)),
              ),
            ),
          ]),
        ),
      );
}

/// 묶음 하나 — 새 단어 → 문법 한 장 → 문장(둘째 묶음부터 누적 복습이 맨 위) → 플래시카드 → 문장 말하기.
class L0BundleScreen extends StatefulWidget {
  /// 묶음 번호(1부터).
  final int index;
  const L0BundleScreen({super.key, required this.index});
  @override
  State<L0BundleScreen> createState() => _L0BundleScreenState();
}

class _L0BundleScreenState extends State<L0BundleScreen> {
  L0Course? _c;
  Set<String> _known = {}, _rev = {};
  int _stage = 0; // 0 새 단어 → 1 문법 한 장 → 2 문장

  @override
  void initState() {
    super.initState();
    Usage.l0Day(widget.index); // 화면 ID l0/day1~17 = 상황 묶음 번호(1부터, 옛 일차 ID 자리)
    _load();
  }

  Future<void> _load() async {
    final c = await L0Data.load();
    final k = await L0Progress.known(), r = await L0Progress.reviewed();
    if (!mounted) return;
    setState(() {
      _c = c;
      _known = k;
      _rev = r;
    });
  }

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    TtsService.instance.stop();
    super.dispose();
  }

  void _toSentences(L0Sit s) {
    L0Progress.markSeen(s.items.map((e) => e.id));
    setState(() => _stage = 2);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c, n = widget.index;
    if (c == null || n < 1 || n > c.sits.length) {
      return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    }
    final s = c.sits[n - 1];
    if (_stage == 0 && s.words.isEmpty) _stage = 1;
    if (_stage == 1 && s.grammar.isEmpty) {
      L0Progress.markSeen(s.items.map((e) => e.id));
      _stage = 2;
    }
    if (_stage < 2) {
      return Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text('${tr(s.title)} · ${_stage == 0 ? tr('새 단어') : tr('문법')}'), actions: const [KoReadingToggleAction()]),
        body: _stage == 0
            ? L0WordIntro(key: const ValueKey('l0-words'), words: s.words, onDone: () => setState(() => _stage = 1))
            : L0GrammarCard(key: const ValueKey('l0-grammar'), course: c, points: s.grammar, onDone: () => _toSentences(s)),
      );
    }
    final prev = c.reviewOf(n);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(s.title), actions: const [KoReadingToggleAction()]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
        if (prev.isNotEmpty)
          Container(
            key: const ValueKey('l0-review-box'),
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
                const Spacer(),
                if (_rev.contains(s.id)) const Icon(Icons.check_circle, color: AppColors.matcha, size: 20),
              ]),
              const SizedBox(height: 6),
              Text(L0Data.message(n), style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.45)),
              const SizedBox(height: 10),
              L0Meter(pct: L0Data.rateOf(_known, prev)),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('l0-review'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(46)),
                onPressed: () async {
                  await openFull(context, (_) => L0ReviewScreen(items: prev, day: n, reviewOf: s.id));
                  _load();
                },
                child: Text(trf('지금까지 배운 {0}문장 다시 말해 보기', [prev.length])),
              ),
            ]),
          ),
        Text(trf('새 문장 {0}개 · 누르면 들려요', [s.items.length]), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.beni)),
        const SizedBox(height: 8),
        for (var i = 0; i < s.items.length; i++) L0Card(item: s.items[i], no: prev.length + i + 1),
      ]),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton.icon(
          key: const ValueKey('l0-day-flash'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.style, size: 18),
          onPressed: () async {
            await openFull(context, (_) => L0ReviewScreen(items: s.items, day: n, doneOf: s.id));
            _load();
          },
          label: Text(tr('다음: 플래시카드')),
        ),
      ),
    );
  }
}

/// 새 단어 — 한 칸씩 보여 주고 소리를 자동으로 들려준다(소리는 끌 수 있음). 그림이 있으면 그림도.
class L0WordIntro extends StatefulWidget {
  final List<L0Word> words;
  final VoidCallback onDone;
  const L0WordIntro({super.key, required this.words, required this.onDone});
  @override
  State<L0WordIntro> createState() => _L0WordIntroState();
}

class _L0WordIntroState extends State<L0WordIntro> {
  static const _soundKey = 'l0_word_sound';
  final _page = PageController();
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    Prefs.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _sound = p.getBool(_soundKey) ?? true);
      _say(0);
    });
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _say(int i) {
    if (_sound && i < widget.words.length) TtsService.instance.speak(widget.words[i].w);
  }

  Future<void> _toggle() async {
    setState(() => _sound = !_sound);
    (await Prefs.getInstance()).setBool(_soundKey, _sound);
    _sound ? _say(_i) : TtsService.instance.stop();
  }

  void _finish() {
    TtsService.instance.stop();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.words, last = _i >= words.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
        child: Row(children: [
          Text(trf('새 단어 {0} / {1}', [_i + 1, words.length]), key: const ValueKey('word-intro-count'),
              style: const TextStyle(color: AppColors.sumi, fontSize: 14, fontWeight: FontWeight.w800)),
          const Spacer(),
          IconButton(
            tooltip: _sound ? tr('소리 끄기') : tr('소리 켜기'),
            onPressed: _toggle,
            icon: Icon(_sound ? Icons.volume_up : Icons.volume_off, color: _sound ? AppColors.beni : AppColors.muted),
          ),
          TextButton(key: const ValueKey('word-intro-skip'), onPressed: _finish, child: Text(tr('건너뛰기'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: (_i + 1) / words.length, minHeight: 5, backgroundColor: AppColors.line, color: AppColors.beni),
        ),
      ),
      Expanded(
        child: PageView.builder(
          controller: _page,
          itemCount: words.length,
          onPageChanged: (i) {
            setState(() => _i = i);
            _say(i);
          },
          itemBuilder: (_, i) => _WordCard(words[i]),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('word-intro-next'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(50)),
          onPressed: () => last ? _finish() : _page.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut),
          child: Text(last ? tr('문법 보기') : tr('다음'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ),
      ),
    ]);
  }
}

class _WordCard extends StatelessWidget {
  final L0Word w;
  const _WordCard(this.w);
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: GestureDetector(
            onTap: () => TtsService.instance.speak(w.w),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FutureBuilder<String?>(
                  future: ArtService.instance.urlFor(w.w),
                  builder: (_, s) => s.data == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(s.data!, height: 180, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                          ),
                        ),
                ),
                Text(w.w, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumi, fontSize: 34, fontWeight: FontWeight.w800, height: 1.2)),
                if (w.rd.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  KoReadingText(w.rd, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.beni, fontSize: 16, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 12),
                Text(trWord(w.ko), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight, fontSize: 18, fontWeight: FontWeight.w700, height: 1.35)),
                const SizedBox(height: 14),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.touch_app, size: 14, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Text(tr('누르면 다시 들려줘요'), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              ]),
            ),
          ),
        ),
      );
}

/// 문법 한 장 — 이 묶음 문장에 많이 나오는 문법 사항(최대 4개)과 그 말이 든 예문.
class L0GrammarCard extends StatelessWidget {
  final L0Course course;
  final List<L0Grammar> points;
  final VoidCallback onDone;
  const L0GrammarCard({super.key, required this.course, required this.points, required this.onDone});

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
            Text(tr('이 묶음의 문법'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
            const SizedBox(height: 10),
            for (final g in points) _point(g, course.byId(g.ex)),
          ]),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 6, 16, 12 + bottomInset(context)),
          child: FilledButton(
            key: const ValueKey('grammar-next'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(50)),
            onPressed: onDone,
            child: Text(tr('문장 보기'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ]);

  Widget _point(L0Grammar g, L0Item? ex) => Container(
        key: ValueKey('grammar-${g.id}'),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(g.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.beni)),
          const SizedBox(height: 4),
          Text(g.ko, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.sumiLight)),
          if (ex != null) ...[
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => speakSentence(ex.tl),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 2, right: 6), child: Icon(Icons.volume_up, size: 16, color: AppColors.beni)),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      marked(ex.tl, g.word),
                      Text(ex.ko, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    ]),
                  ),
                ]),
              ),
            ),
          ],
        ]),
      );

  /// 예문에서 그 말만 굵게·색으로.
  static Widget marked(String tl, String word) {
    const base = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.4);
    final i = word.isEmpty ? -1 : tl.toLowerCase().indexOf(word.toLowerCase());
    if (i < 0) return Text(tl, style: base);
    return Text.rich(TextSpan(style: base, children: [
      TextSpan(text: tl.substring(0, i)),
      TextSpan(text: tl.substring(i, i + word.length), style: const TextStyle(color: AppColors.beni, fontWeight: FontWeight.w900, backgroundColor: Color(0x22285E9A))),
      TextSpan(text: tl.substring(i + word.length)),
    ]));
  }
}

/// 문장 카드 — 가로로 긴 꼴(왼쪽 그림, 오른쪽 문장·독음·뜻). 그림 = 문장 안 낱말의 그림, 없으면 옅은 바탕에 말풍선.
class L0Card extends StatelessWidget {
  final L0Item item;
  final int no;
  const L0Card({super.key, required this.item, required this.no});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: AppColors.washi,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => speakSentence(item.tl),
            child: SizedBox(
              height: 104,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(width: 96, child: L0Picture(item.tl)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(item.tl, maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.25)),
                      if (item.rd.isNotEmpty) KoReadingText(item.rd, maxLines: 1, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
                      Text(item.ko, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.beni, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 5, top: 6),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Icon(Icons.volume_up, color: AppColors.beni, size: 18),
                    Text('$no', style: TextStyle(fontSize: 10, color: AppColors.muted.withValues(alpha: 0.7))),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

class L0Picture extends StatelessWidget {
  final String text;
  const L0Picture(this.text, {super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<MapEntry<String, String>?>(
        future: ArtService.instance.urlInText(text),
        builder: (_, s) => s.data == null
            ? const ColoredBox(color: AppColors.washiDeep, child: Center(child: Text('💬', style: TextStyle(fontSize: 30))))
            : Image.network(s.data!.value, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.washiDeep)),
      );
}

/// 플래시카드 — 한국어 뜻을 보고 말해 본 뒤 뒤집고, 아는 문장만 체크한다. 끝나면 달성률·칭찬, 그다음 문장 말하기.
/// [reviewOf] = 누적 복습을 마친 묶음으로 적을 묶음 id, [doneOf] = 끝낸 묶음으로 적을 묶음 id(그 묶음 새 문장 플래시카드).
class L0ReviewScreen extends StatefulWidget {
  final List<L0Item> items;
  /// 묶음 번호(1부터, 안내 문구용). 0 = 묶음 밖(전체 복습).
  final int day;
  final String? reviewOf, doneOf;
  const L0ReviewScreen({super.key, required this.items, required this.day, this.reviewOf, this.doneOf});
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

  String get _name => widget.reviewOf != null ? tr('누적 복습') : tr('플래시카드');

  Future<void> _finish() async {
    final shown = _q.take(_shown).toList();
    final pct = L0Data.rate(_ok.length, shown.length);
    await L0Progress.setKnown(shown.map((e) => e.id), _ok);
    await L0Progress.setRate(pct);
    if (widget.reviewOf != null) await L0Progress.markReviewed(widget.reviewOf!);
    if (widget.doneOf != null) await L0Progress.markDone(widget.doneOf!);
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
    DialogueAudio.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(_done ? '$_name ${tr('끝')}' : '$_name ${_i + 1} / ${_q.length}')),
        body: SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset(context)), child: _done ? _result() : _card())),
      );

  Widget _result() {
    final shown = _shown, pct = L0Data.rate(_ok.length, shown);
    return ListView(children: [
      const SizedBox(height: 12),
      L0Meter(pct: pct),
      const SizedBox(height: 10),
      Text(trf('{0}문장 중 {1}문장을 알아요', [shown, _ok.length]), key: const ValueKey('l0-result'), textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.sumi)),
      const SizedBox(height: 14),
      for (final c in _cheer)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
          child: Text(c, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.4)),
        ),
      Text(L0Data.message(widget.day > 0 ? widget.day : 2), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.sumiLight, height: 1.45)),
      const SizedBox(height: 24),
      FilledButton.icon(
        key: const ValueKey('l0-review-speak'),
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
        icon: const Icon(Icons.mic, size: 18),
        label: Text(tr('다음: 문장 말하기')),
        onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => L0SpeakScreen(items: widget.items, title: widget.day > 0 ? trf('{0}묶음 말하기', [widget.day]) : tr('자주 쓰는 문장 말하기')),
        )),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        key: const ValueKey('l0-review-done'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.reviewOf != null ? tr('새 문장 보러 가기') : tr('닫기')),
      ),
    ]);
  }

  Widget _card() {
    final x = _q[_i], on = _ok.contains(x.id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LinearProgressIndicator(value: _i / _q.length, minHeight: 4, color: AppColors.matcha, backgroundColor: AppColors.line),
      const SizedBox(height: 12),
      Expanded(
        child: InkWell(
          key: const ValueKey('l0-flip'),
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() => _open = !_open);
            if (_open) speakSentence(x.tl);
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(x.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
                const SizedBox(height: 16),
                if (_open) ...[
                  Text(x.tl, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.beni, height: 1.35)),
                  if (x.rd.isNotEmpty)
                    Padding(padding: const EdgeInsets.only(top: 6), child: KoReadingText(x.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight))),
                  IconButton(tooltip: tr('다시 듣기'), icon: const Icon(Icons.volume_up, color: AppColors.beni), onPressed: () => speakSentence(x.tl)),
                ] else ...[
                  Text(tr('포르투갈어로 말해 보세요'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.beni)),
                  const SizedBox(height: 6),
                  Text(tr('카드를 누르면 뒤집혀요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      // 아는 문장만 체크한다 — 체크하지 않은 문장은 그냥 넘어간다
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            key: const ValueKey('l0-know'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: on ? AppColors.matcha.withValues(alpha: 0.12) : null,
                side: BorderSide(color: on ? AppColors.matcha : AppColors.line)),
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

/// 문장 말하기 — 한국어 뜻을 보고 포르투갈어로 말한다. 단어 단위로 70% 이상 맞으면 통과(SpeakMatch).
/// 「말해 보세요」 아래 **건너뛰기**(그 문장은 못 한 것으로 적고 바로 다음 문장, vi b9280d8). 통과한 문장은 [L0Progress.markSpoken].
class L0SpeakScreen extends StatefulWidget {
  final List<L0Item> items;
  final String title;
  const L0SpeakScreen({super.key, required this.items, required this.title});
  @override
  State<L0SpeakScreen> createState() => _L0SpeakScreenState();
}

enum _Sp { ready, listening, judged, done, error }

class _L0SpeakScreenState extends State<L0SpeakScreen> {
  static const _seconds = 8;
  int _i = 0;
  _Sp _phase = _Sp.ready;
  String _heard = '';
  bool _pass = false, _hint = false, _disposed = false;
  final List<bool> _results = [];
  Timer? _timer;

  L0Item get _it => widget.items[_i];

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    SpeechService.instance.cancel();
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _listen() async {
    final target = _it.tl;
    setState(() {
      _heard = '';
      _phase = _Sp.listening;
    });
    final ok = await SpeechService.instance.listen(
      maxFor: const Duration(seconds: _seconds),
      onResult: (words, isFinal) {
        if (_disposed || _phase != _Sp.listening) return;
        setState(() => _heard = words);
        if (SpeakMatch.pass(target, words)) _judge(true);
      },
    );
    if (_disposed) return;
    if (!ok) {
      setState(() => _phase = _Sp.error);
      return;
    }
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: _seconds), () async {
      if (_disposed || _phase != _Sp.listening) return;
      await SpeechService.instance.stop();
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (_phase == _Sp.listening) _judge(SpeakMatch.pass(target, _heard));
    });
  }

  Future<void> _judge(bool pass) async {
    if (_phase != _Sp.listening) return;
    _timer?.cancel();
    await SpeechService.instance.cancel();
    if (pass) await L0Progress.markSpoken([_it.id]);
    if (_disposed) return;
    setState(() {
      _pass = pass;
      _phase = _Sp.judged;
    });
    speakSentence(_it.tl);
  }

  /// 다음 문장으로. [skip] = 말하지 않고 넘김(못 한 것으로 적는다).
  void _next({bool skip = false}) {
    _timer?.cancel();
    SpeechService.instance.cancel();
    _results.add(skip ? false : _pass);
    if (_i + 1 >= widget.items.length) {
      setState(() => _phase = _Sp.done);
      return;
    }
    setState(() {
      _i++;
      _phase = _Sp.ready;
      _heard = '';
      _pass = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(
          title: Text(_phase == _Sp.done ? widget.title : '${widget.title} ${_i + 1} / ${widget.items.length}'),
          actions: const [KoReadingToggleAction()],
        ),
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset(context)),
            child: _phase == _Sp.done ? _summary() : _turn(),
          ),
        ),
      );

  Widget _summary() {
    final ok = _results.where((e) => e).length;
    final missed = [for (var i = 0; i < _results.length; i++) if (!_results[i]) widget.items[i]];
    return ListView(children: [
      const SizedBox(height: 16),
      Text(trf('{0}문장 중 {1}문장을 말했어요', [_results.length, ok]), key: const ValueKey('l0-speak-result'), textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
      const SizedBox(height: 6),
      Text(tr('못 한 문장은 다음 복습 때 다시 나와요. 괜찮아요!'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
      const SizedBox(height: 16),
      for (final x in missed)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.volume_up, color: AppColors.beni, size: 20),
          title: Text(x.tl, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi)),
          subtitle: Text(x.ko),
          onTap: () => speakSentence(x.tl),
        ),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('l0-speak-close'),
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(tr('닫기')),
      ),
    ]);
  }

  Widget _turn() {
    final x = _it, judged = _phase == _Sp.judged;
    final color = judged ? (_pass ? AppColors.matcha : AppColors.rojo) : AppColors.sumi;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LinearProgressIndicator(value: _i / widget.items.length, minHeight: 4, color: AppColors.beni, backgroundColor: AppColors.line),
      const SizedBox(height: 28),
      Text(x.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
      const SizedBox(height: 10),
      if (_hint || judged) ...[
        Text(x.tl, key: const ValueKey('l0-speak-answer'), textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color, height: 1.35)),
        if (x.rd.isNotEmpty) KoReadingText(x.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
      ],
      const SizedBox(height: 18),
      if (_heard.isNotEmpty)
        Text('🎤 $_heard', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight)),
      if (judged)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_pass ? tr('잘했어요!') : tr('아깝다! 한 번 들어 보고 넘어가요.'), textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
        ),
      if (_phase == _Sp.error)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(tr('음성 인식을 쓸 수 없습니다. 마이크 권한과 Google 음성 인식 설치를 확인해 주세요.'), textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.rojo, height: 1.5)),
        ),
      const Spacer(),
      if (judged)
        FilledButton(
          key: const ValueKey('l0-speak-next'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(52)),
          onPressed: () => _next(),
          child: Text(_i + 1 >= widget.items.length ? tr('결과 보기') : tr('다음')),
        )
      else ...[
        FilledButton.icon(
          key: const ValueKey('l0-speak-mic'),
          style: FilledButton.styleFrom(backgroundColor: _phase == _Sp.listening ? AppColors.rojo : AppColors.beni, minimumSize: const Size.fromHeight(52)),
          onPressed: _phase == _Sp.listening ? null : _listen,
          icon: Icon(_phase == _Sp.listening ? Icons.graphic_eq : Icons.mic),
          label: Text(_phase == _Sp.listening ? tr('듣고 있어요…') : tr('말해 보세요')),
        ),
        Row(children: [
          TextButton.icon(
            onPressed: () => setState(() => _hint = !_hint),
            icon: Icon(_hint ? Icons.lightbulb : Icons.lightbulb_outline, size: 18),
            label: Text(tr('힌트')),
          ),
          TextButton.icon(onPressed: () => speakSentence(x.tl), icon: const Icon(Icons.volume_up, size: 18), label: Text(tr('듣기'))),
          const Spacer(),
          TextButton(key: const ValueKey('l0-speak-skip'), onPressed: () => _next(skip: true), child: Text(tr('건너뛰기'))),
        ]),
      ],
    ]);
  }
}
