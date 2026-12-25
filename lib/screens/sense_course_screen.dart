import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../services/usage.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/script_reload.dart';
import '../core/theme.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import '../data/access.dart';
import '../services/curriculum_service.dart';

/// 언어감각 익히기 — 정규과정(베트남어앱 sense_course_screen 이식, 2026-11-22).
/// 급(L1~L10)마다 회차: kind `memorize` = 영상 → 안내 한 줄 → 외울 문장 10개, kind `ref` = 참고.
/// 문장 키 = tl(포르투갈어, pt-PT)·rd(한글 독음)·ko. `{글자|번호}` = 같은 번호는 포르투갈어·한국어에서 같은 색.
/// 데이터 `assets/data/grammar/sense_course.json`(서버 판이 있으면 ScriptSync 로 그것).
const _kDoneKey = 'sense_course_done';
const _kRel = 'grammar/sense_course.json';

class SenseCourse {
  static Map<String, dynamic>? _cache;

  /// 읽어 둔 원고의 번호 — 서버 원고가 새로 들어오면 다시 읽는다. 새로 올라온 회차가 앱을 다시 켜지 않아도 보이게(vi 23b0008).
  static int _rev = 0;

  static Future<Map<String, dynamic>> load() async {
    final c = _cache, rev = ScriptSync.instance.rev;
    if (c != null && _rev == rev) return c;
    String raw;
    try {
      raw = await ScriptSync.instance.load(_kRel);
    } catch (_) {
      raw = utf8.decode((await rootBundle.load(assetPath('assets/data/$_kRel'))).buffer.asUint8List());
    }
    _rev = rev;
    return _cache = _onlyFilled(json.decode(raw) as Map<String, dynamic>);
  }

  /// 데이터가 있는 회차·급만 보인다 — 빈 「대화 준비 중」 회차는 감춘다(통합 앱 심사 11-22, 지우지 않고 조건으로).
  static Map<String, dynamic> _onlyFilled(Map<String, dynamic> d) {
    bool filled(Map<String, dynamic> ls) =>
        ls['kind'] == 'memorize' ? ((ls['sentences'] as List?) ?? const []).isNotEmpty : true;
    final levels = <Map<String, dynamic>>[];
    for (final lv in ((d['levels'] as List?) ?? const []).cast<Map<String, dynamic>>()) {
      final ls = ((lv['lessons'] as List?) ?? const []).cast<Map<String, dynamic>>().where(filled).toList();
      if (ls.isNotEmpty) levels.add({...lv, 'lessons': ls});
    }
    return {...d, 'levels': levels};
  }

  /// 영상 주소가 하나라도 있는지(없으면 「영상」 안내·칸을 감춘다).
  static bool hasVideo(Map<String, dynamic> d) => flat(d).any((e) => ((e.$2['video'] as String?) ?? '').isNotEmpty);

  static Future<Set<String>> done() async => ((await Prefs.getInstance()).getStringList(_kDoneKey) ?? const []).toSet();

  static Future<void> markDone(String id) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_kDoneKey) ?? <String>[]).toSet()..add(id);
    await p.setStringList(_kDoneKey, s.toList());
  }

  /// 모든 회차를 순서대로 (레벨, 회차) 쌍으로.
  /// 평평한 목록의 [idx] 가 몇 번째 급인지(1부터) — 이용권 잠금(freeSenseLevels)용.
  static int levelOrd(List<(Map<String, dynamic>, Map<String, dynamic>)> all, int idx) {
    final seen = <Map<String, dynamic>>[];
    for (var i = 0; i <= idx && i < all.length; i++) {
      if (!seen.contains(all[i].$1)) seen.add(all[i].$1);
    }
    return seen.length;
  }

  static List<(Map<String, dynamic>, Map<String, dynamic>)> flat(Map<String, dynamic> d) => [
        for (final lv in ((d['levels'] as List?) ?? const []).cast<Map<String, dynamic>>())
          for (final ls in ((lv['lessons'] as List?) ?? const []).cast<Map<String, dynamic>>()) (lv, ls),
      ];
}

class SenseCourseScreen extends StatefulWidget {
  const SenseCourseScreen({super.key});

  @override
  State<SenseCourseScreen> createState() => _SenseCourseScreenState();
}

class _SenseCourseScreenState extends State<SenseCourseScreen> with ScriptReload {
  @override
  void onScript() => _load();

  Map<String, dynamic>? _data;
  Set<String> _done = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await CurriculumService.instance.ensureLoaded(); // 무료 급 수(freeSenseLevels)
    final d = await SenseCourse.load();
    final done = await SenseCourse.done();
    if (!mounted) return;
    setState(() {
      _data = d;
      _done = done;
    });
  }

  Future<void> _open(int index) async {
    final d = _data;
    // 무료는 S5 까지, S6부터 이용권(서버 freeSenseLevels, VI_STANDARD §3)
    if (d != null && !await Access.unlock(context, Access.senseLevelOpen(SenseCourse.levelOrd(SenseCourse.flat(d), index)))) {
      if (mounted) setState(() {});
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SenseLessonScreen(index: index)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('언어감각 익히기')), actions: const [KoReadingToggleAction()]),
      body: d == null ? const Center(child: CircularProgressIndicator()) : _body(d),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final all = SenseCourse.flat(d);
    bool isRef(Map<String, dynamic> l) => l['kind'] == 'ref';
    final next = all.indexWhere((e) => !isRef(e.$2) && !_done.contains(e.$2['id']));
    final real = all.where((e) => !isRef(e.$2)).toList();
    final children = <Widget>[
      Text(SenseCourse.hasVideo(d) ? tr('영상을 보고, 대화를 통째로 외워요. 규칙은 참고에만 있어요.') : tr('대화를 통째로 외워요. 규칙은 참고에만 있어요.'),
          style: const TextStyle(fontSize: 13, color: AppColors.sumiLight)),
      const SizedBox(height: 4),
      Text(trf('{0}/{1}회 마침', [real.where((e) => _done.contains(e.$2['id'])).length, real.length]),
          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ];
    var i = 0;
    var lvNo = 0;
    for (final lv in ((d['levels'] as List?) ?? const []).cast<Map<String, dynamic>>()) {
      lvNo++;
      final open = Access.senseLevelOpen(lvNo);
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Row(children: [
          Expanded(
            child: Text('S$lvNo  ${tr('${lv['title'] ?? ''}')}', // 세션 번호 = 원고에 놓인 차례(서버 원고로 차례를 바꾸거나 세션을 끼워도 차례대로, vi 23b0008)
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          ),
          if (!open) const LockIcon(),
        ]),
      ));
      var n = 1;
      for (final ls in ((lv['lessons'] as List?) ?? const []).cast<Map<String, dynamic>>()) {
        final idx = i;
        final isDone = _done.contains(ls['id']);
        final isNext = idx == next;
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: isNext ? AppColors.washiDeep : AppColors.washi,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: isNext ? AppColors.beni : AppColors.line, width: isNext ? 1.4 : 1),
            ),
            child: InkWell(
              key: ValueKey('sense-${ls['id']}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _open(idx),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 44),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(isRef(ls) ? tr('참고') : trf('{0}회', [n]),
                          maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.beni)),
                    ),
                  ),
                  Expanded(
                    child: Text(tr('${ls['title'] ?? ''}'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi)),
                  ),
                  if (isDone)
                    const Icon(Icons.check_circle, color: AppColors.matcha, size: 20)
                  else if (isNext)
                    Text(tr('다음'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.beni)),
                ]),
              ),
            ),
          ),
        ));
        i++;
        if (!isRef(ls)) n++;
      }
    }
    return ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: children);
  }
}

/// 한 회차 — 외울 대화(또는 참고). 아래 「마침 · 다음 회」 버튼.
class SenseLessonScreen extends StatefulWidget {
  final int index;
  const SenseLessonScreen({super.key, required this.index});

  @override
  State<SenseLessonScreen> createState() => _SenseLessonScreenState();
}

class _SenseLessonScreenState extends State<SenseLessonScreen> {
  List<(Map<String, dynamic>, Map<String, dynamic>)>? _all;

  @override
  void initState() {
    super.initState();
    SenseCourse.load().then((d) {
      if (!mounted) return;
      final all = SenseCourse.flat(d);
      setState(() => _all = all);
      if (widget.index < all.length) Usage.sense('${all[widget.index].$2['id']}'); // 열람 기록
    });
  }

  Future<void> _finish() async {
    final all = _all!;
    if (all[widget.index].$2['kind'] == 'ref') {
      Navigator.of(context).pop(); // 참고는 기록하지 않는다
      return;
    }
    await SenseCourse.markDone(all[widget.index].$2['id'] as String);
    if (!mounted) return;
    var nextIdx = widget.index + 1;
    while (nextIdx < all.length && all[nextIdx].$2['kind'] == 'ref') {
      nextIdx++;
    }
    if (nextIdx < all.length && Access.senseLevelOpen(SenseCourse.levelOrd(all, nextIdx))) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => SenseLessonScreen(index: nextIdx)));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) {
      return const Scaffold(backgroundColor: AppColors.washi, body: Center(child: CircularProgressIndicator()));
    }
    final (lv, ls) = all[widget.index];
    final lessons = (lv['lessons'] as List);
    final isRef = ls['kind'] == 'ref';
    final n = lessons.take(lessons.indexOf(ls) + 1).where((l) => (l as Map)['kind'] != 'ref').length;
    final points = ((ls['points'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final memorize = ls['kind'] == 'memorize';
    final last = !all.skip(widget.index + 1).any((e) => e.$2['kind'] != 'ref');
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text('S${sensePos(all, lv)} · ${isRef ? tr('참고') : trf('{0}회', [n])}  ${tr('${ls['title'] ?? ''}')}', overflow: TextOverflow.ellipsis),
        actions: const [KoReadingToggleAction()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: memorize
            ? [_Memorize(lesson: ls)]
            : points.isEmpty
                ? [const _Empty()]
                : [for (final p in points) _Point(point: p)],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('sense-finish'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, minimumSize: const Size.fromHeight(48)),
          onPressed: _finish,
          child: Text(isRef ? tr('닫기') : (last ? tr('마침') : tr('마침 · 다음 회'))),
        ),
      ),
    );
  }
}

/// 문장이 아직 없는 회차.
class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('sense-empty'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        alignment: Alignment.center,
        child: Text(tr('대화 준비 중'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.sumiLight)),
      );
}

class _Point extends StatelessWidget {
  final Map<String, dynamic> point;
  const _Point({required this.point});

  @override
  Widget build(BuildContext context) {
    final sentences = ((point['sentences'] as List?) ?? const []).cast<Map<String, dynamic>>();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('${point['head'] ?? ''}'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.beni)),
        if ((point['tip'] as String?)?.isNotEmpty ?? false) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(8)),
            child: Text('💡 ${tr('${point['tip'] ?? ''}')}', style: const TextStyle(fontSize: 13, color: AppColors.sumi, height: 1.45)),
          ),
        ],
        const SizedBox(height: 6),
        for (final s in sentences)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(plainMarked('${s['tl'] ?? ''}'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.35)),
                  if ((s['rd'] as String?)?.isNotEmpty ?? false)
                    KoReadingText(s['rd'] as String, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
                  Text(plainMarked(tr('${s['ko'] ?? ''}')), style: const TextStyle(fontSize: 13, color: AppColors.beni, fontWeight: FontWeight.w600)),
                ]),
              ),
              IconButton(
                tooltip: tr('듣기'),
                icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22),
                onPressed: () => TtsService.instance.speak(plainMarked('${s['tl'] ?? ''}')),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// 문장 표시 `{글자|번호}` — 같은 번호는 포르투갈어·한국어에서 같은 색(두 말에서 같은 자리를 견줘 보게).
const _kMarkColors = [
  Color(0xFFD83A3A), Color(0xFF2F6FDB), Color(0xFF1E9E5A), Color(0xFFE08A00), Color(0xFF8E44AD),
  Color(0xFF00897B), Color(0xFFC2185B), Color(0xFF5D4037), Color(0xFF3949AB), Color(0xFF7CB342),
];

final _kMark = RegExp(r'\{([^|}]+)\|(\d+)\}');

/// 표시 없앤 본문(듣기용).
String plainMarked(String s) => s.replaceAllMapped(_kMark, (m) => m.group(1)!);

List<InlineSpan> markedSpans(String s, TextStyle base) {
  final out = <InlineSpan>[];
  var i = 0;
  for (final m in _kMark.allMatches(s)) {
    if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
    final c = _kMarkColors[(int.parse(m.group(2)!) - 1) % _kMarkColors.length];
    out.add(TextSpan(
        text: m.group(1),
        style: TextStyle(color: c, fontWeight: FontWeight.w900, decoration: TextDecoration.underline, decorationColor: c.withValues(alpha: 0.5), decorationThickness: 2)));
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: s.substring(i)));
  return out;
}

class _Memorize extends StatelessWidget {
  final Map<String, dynamic> lesson;
  const _Memorize({required this.lesson});

  @override
  Widget build(BuildContext context) {
    final sentences = ((lesson['sentences'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final video = (lesson['video'] as String?) ?? '';
    final note = (lesson['note'] as String?) ?? '';
    final footnotes = ((lesson['footnotes'] as List?) ?? const []).cast<String>();
    const tlStyle = TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.45);
    const koStyle = TextStyle(fontSize: 14, color: AppColors.sumi, height: 1.45);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // 영상 자리 = 원고의 video(서버 파일 이름 「sense_L3」 또는 전체 주소)가 먼저, 없으면 회차 id 에서(video/pt/sense_L<급>.mp4).
      // 서버에 올리기만 하면 새 빌드 없이 보이고, 없으면 칸째 숨긴다(심사 2.1). 주소에 파일 지문을 붙여 바꿔 올린 영상이 바로 나온다(vi c6d3623).
      ServerLessonVideo(key: ValueKey('sense-video-${lesson['id']}-$video'), lessonId: (lesson['id'] as String?) ?? '', video: video),
      if (note.isNotEmpty) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
          child: Text('💡 ${tr(note)}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.45)),
        ),
      ],
      const SizedBox(height: 6),
      if (sentences.isEmpty) const _Empty(),
      for (var i = 0; i < sentences.length; i++)
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppColors.beni)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (sentences[i]['who'] != null)
                  Text(tr('${sentences[i]['who']}'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
                Text.rich(TextSpan(style: tlStyle, children: markedSpans('${sentences[i]['tl'] ?? ''}', tlStyle))),
                if ((sentences[i]['rd'] as String?)?.isNotEmpty ?? false)
                  KoReadingText(sentences[i]['rd'] as String, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
                const SizedBox(height: 4),
                Text.rich(TextSpan(style: koStyle, children: markedSpans(tr('${sentences[i]['ko'] ?? ''}'), koStyle))),
              ]),
            ),
            IconButton(
              tooltip: tr('듣기'),
              icon: const Icon(Icons.volume_up, color: AppColors.beni, size: 22),
              onPressed: () => TtsService.instance.speak(plainMarked('${sentences[i]['tl'] ?? ''}')),
            ),
          ]),
        ),
      if (footnotes.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(UiLang.code == 'ko' ? '한국어와 다른 곳만 잠깐' : tr('내 언어와 다른 곳만 잠깐'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.sumiLight)),
        const SizedBox(height: 4),
        for (final f in footnotes)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('· ${tr(f)}', style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight, height: 1.45)),
          ),
      ],
    ]);
  }
}

/// 화면에 보이는 세션 번호 = 원고에 놓인 차례(1부터).
int sensePos(List<(Map<String, dynamic>, Map<String, dynamic>)> all, Map<String, dynamic> lv) {
  final ids = <String>[];
  for (final e in all) {
    final id = e.$1['id'] as String;
    if (!ids.contains(id)) ids.add(id);
  }
  return ids.indexOf(lv['id'] as String) + 1;
}

/// 서버의 영상 자리에 파일이 있으면 보여 준다 — 없으면 아무것도 안 그린다.
class ServerLessonVideo extends StatefulWidget {
  final String lessonId; // 'L3-talk'
  final String video; // 원고의 video — 서버 파일 이름 또는 전체 주소(비면 id 에서)
  const ServerLessonVideo({super.key, required this.lessonId, this.video = ''});

  static const _root = 'https://auth.talkverse.uk/art/video/pt/';

  static String? urlFor(String lessonId, [String video = '']) {
    if (video.startsWith('http')) return video;
    if (video.isNotEmpty) return '$_root${video.endsWith('.mp4') ? video : '$video.mp4'}';
    final m = RegExp(r'^L(\d+)-talk$').firstMatch(lessonId);
    return m == null ? null : '${_root}sense_L${m.group(1)}.mp4';
  }

  @override
  State<ServerLessonVideo> createState() => _ServerLessonVideoState();
}

class _ServerLessonVideoState extends State<ServerLessonVideo> {
  String? _url;

  @override
  void initState() {
    super.initState();
    final u = ServerLessonVideo.urlFor(widget.lessonId, widget.video);
    if (u == null) return;
    () async {
      try {
        // 서버가 영상을 오래 캐시하므로 물을 때는 시각을 붙이고, 재생 주소에는 파일 지문(etag)을 붙인다.
        final r = await http.head(Uri.parse('$u?t=${DateTime.now().millisecondsSinceEpoch ~/ 60000}')).timeout(const Duration(seconds: 6));
        if (r.statusCode == 200) {
          final tag = (r.headers['etag'] ?? r.headers['content-length'] ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
          if (mounted) setState(() => _url = tag.isEmpty ? u : '$u?v=${tag.length > 12 ? tag.substring(0, 12) : tag}');
        }
      } catch (_) {}
    }();
  }

  @override
  Widget build(BuildContext context) {
    final u = _url;
    if (u == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: LessonVideo(url: u));
  }
}

/// 회차 영상 칸 — 주소가 비었으면 「영상 준비 중」, 있으면 탭해서 바깥 플레이어로 연다
/// (이 앱에는 video_player 가 없어 앱 안 재생은 하지 않는다).
class LessonVideo extends StatelessWidget {
  final String url;
  const LessonVideo({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    final has = url.isNotEmpty;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Material(
        key: const ValueKey('memorize-video'),
        color: AppColors.washiDeep,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          onTap: has ? () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication) : null,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              has ? const Icon(Icons.play_circle_fill, size: 56, color: AppColors.beni) : const Text('🎬', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 6),
              Text(has ? tr('눌러서 영상 보기') : tr('영상 준비 중'), style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
              // 영상은 한국어 자막·설명이라 다른 화면 언어에서는 한 줄 알림(uk 12-10, it 방식)
              if (has && UiLang.code != 'ko') Text(tr('영상은 한국어로 되어 있어요'), style: const TextStyle(fontSize: 11, color: AppColors.sumiLight)),
            ]),
          ),
        ),
      ),
    );
  }
}
