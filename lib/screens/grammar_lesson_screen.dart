import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/theme.dart';
import '../services/usage.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/tts_service.dart';
import '../widgets/pt_decor.dart';
import 'grammar_test_screen.dart';
import '../core/platform.dart';
import '../core/l10n.dart';
import '../data/access.dart';
import '../services/curriculum_service.dart';

/// 문법 강의 자산 — `assets/data/grammar/lessonN.json`
/// `{lesson, title, subtitle, stages:[{stage,title}],
///   patterns:[{id,key,label,explanation,stage,examples:[{tl,rd,ko}]}]}`
class GrammarLesson {
  final int number;
  final String title;
  final String subtitle;
  final List<Map<String, dynamic>> stages;
  final List<Map<String, dynamic>> patterns;
  const GrammarLesson(this.number, this.title, this.subtitle, this.stages, this.patterns);

  int get exampleCount =>
      patterns.fold(0, (n, p) => n + ((p['examples'] as List?)?.length ?? 0));

  static GrammarLesson? _parse(Map<String, dynamic> d, int i, String? title) {
    final patterns = [for (final p in (d['patterns'] as List? ?? const [])) Map<String, dynamic>.from(p as Map)];
    if (patterns.isEmpty) return null; // 빈 스텝은 숨김 — 서버에 내용이 올라오면 저절로 나타난다
    final t = (title?.isNotEmpty ?? false) ? title! : (d['title'] as String? ?? '');
    return GrammarLesson(
      (d['lesson'] as num?)?.toInt() ?? i,
      t.isNotEmpty ? t : trf('문법 {0}', [i]),
      d['subtitle'] as String? ?? '',
      [for (final s in (d['stages'] as List? ?? const [])) if (s is Map) Map<String, dynamic>.from(s)],
      patterns,
    );
  }

  /// 스텝 목록(`grammar/lessons.json`)·각 스텝 파일을 서버 원고(ScriptSync — 있으면 서버 판, 없으면 앱 안 것)로 읽는다.
  /// 스텝 구성·제목·순서도 데이터에서 — 앱을 다시 내지 않고 서버 원고만 올려 바꾼다(사용자 지시 2026-11-23).
  /// [load] 는 시험용 주입.
  static Future<List<GrammarLesson>> loadAll({Future<String> Function(String rel)? load}) async {
    final read = load ?? ScriptSync.instance.load;
    final out = <GrammarLesson>[];
    List steps;
    try {
      steps = (json.decode(await read('grammar/lessons.json')) as Map<String, dynamic>)['steps'] as List? ?? const [];
    } catch (_) {
      steps = [for (var i = 1; i <= 15; i++) {'step': i, 'file': 'grammar/lesson$i.json'}]; // 목록 파일이 깨졌을 때만 쓰는 기본 틀
    }
    for (final st in steps) {
      if (st is! Map) continue;
      final i = (st['step'] as num?)?.toInt() ?? out.length + 1;
      final file = st['file'] as String? ?? 'grammar/lesson$i.json';
      try {
        final l = _parse(json.decode(await read(file)) as Map<String, dynamic>, i, st['title'] as String?);
        if (l != null) out.add(l);
      } catch (_) {}
    }
    return out;
  }
}

/// 문법 — 강의 목록.
class GrammarHubScreen extends StatefulWidget {
  const GrammarHubScreen({super.key});

  @override
  State<GrammarHubScreen> createState() => _GrammarHubScreenState();
}

class _GrammarHubScreenState extends State<GrammarHubScreen> {
  List<GrammarLesson>? _lessons;

  @override
  void initState() {
    super.initState();
    final before = ScriptSync.instance.rev;
    _load();
    // 서버에 더 새 원고가 있으면 받아 다시 읽는다(없거나 실패하면 그대로) — 읽는 사이에 받기가 끝났을 수도 있다
    ScriptSync.instance.refresh().then((changed) {
      if (changed || ScriptSync.instance.rev != before) _load();
    });
  }

  Future<void> _load() async {
    await CurriculumService.instance.ensureLoaded(); // 무료 스텝 수(freeSteps)
    final l = await GrammarLesson.loadAll();
    if (mounted) setState(() => _lessons = l);
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _lessons;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('문법'))),
      body: lessons == null
          ? const Center(child: CircularProgressIndicator())
          : lessons.isEmpty
              ? Center(
                  child: Text(tr('아직 문법 강의가 없습니다.'),
                      style: TextStyle(color: AppColors.tintaLight)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final l in lessons)
                      Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                          leading: TileBadge(text: '${l.number}', size: 40),
                          title: Text(l.title,
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(
                              '${l.subtitle.isEmpty ? '' : '${tr(l.subtitle)}\n'}${trf('패턴 {0} · 예문 {1}', [l.patterns.length, l.exampleCount])}',
                              style: const TextStyle(fontSize: 12, height: 1.4)),
                          trailing: !Access.grammarStepOpen(l.number)
                              ? const Padding(padding: EdgeInsets.all(12), child: LockIcon())
                              : IconButton(
                                  tooltip: tr('테스트'),
                                  icon: const Icon(Icons.quiz, color: AppColors.rojo),
                                  onPressed: () {
                                    Usage.grammar(l.number);
                                    Navigator.push(context, MaterialPageRoute(builder: (_) => GrammarTestScreen(lesson: l)));
                                  },
                                ),
                          // 3스텝부터 이용권(PAYWALL_SPEC §2, 서버 freeSteps)
                          onTap: () async {
                            if (!await Access.unlock(context, Access.grammarStepOpen(l.number))) {
                              if (mounted) setState(() {});
                              return;
                            }
                            if (!context.mounted) return;
                            Usage.grammar(l.number);
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => GrammarLessonScreen(lesson: l)));
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                  ],
                ),
    );
  }
}

/// 문법 강의 — 단계별 패턴 카드 + 예문(대상어·독음·뜻, 탭하면 발음).
class GrammarLessonScreen extends StatelessWidget {
  final GrammarLesson lesson;
  const GrammarLessonScreen({super.key, required this.lesson});

  @override
  Widget build(BuildContext context) {
    final stages = lesson.stages.isEmpty
        ? [<String, dynamic>{'stage': null, 'title': ''}]
        : lesson.stages;
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(
        title: Text(lesson.title),
        actions: [
          const KoReadingToggleAction(),
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GrammarTestScreen(lesson: lesson)),
            ),
            icon: const Icon(Icons.quiz, color: Colors.white),
            label: Text(tr('테스트'),
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 32 + bottomInset(context)),
        children: [
          for (final st in stages) ...[
            if ((st['title'] as String? ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  TileBadge(text: '${st['stage']}', size: 26, color: AppColors.gualdaDeep),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(st['title'] as String,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: AppColors.tinta)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            for (final p in lesson.patterns)
              if (st['stage'] == null || p['stage'] == st['stage']) _PatternCard(p: p),
          ],
        ],
      ),
    );
  }
}

class _PatternCard extends StatelessWidget {
  final Map<String, dynamic> p;
  const _PatternCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final examples = (p['examples'] as List? ?? const []).whereType<Map>().toList();
    final expl = p['explanation'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gualda.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p['key'] as String? ?? '',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.rojoDeep)),
          if ((p['label'] as String? ?? '').isNotEmpty)
            Text(p['label'] as String,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.tinta)),
          if (expl != null && expl.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(expl,
                style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.tintaLight)),
          ],
          const SizedBox(height: 8),
          const BandDivider(height: 3),
          for (final ex in examples)
            InkWell(
              onTap: () => TtsService.instance.speak('${ex['tl'] ?? ''}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 8),
                      child: Icon(Icons.volume_up, size: 18, color: AppColors.rojo),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText('${ex['tl'] ?? ''}',
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tinta)),
                          if ('${ex['rd'] ?? ''}'.isNotEmpty)
                            KoReadingText('${ex['rd']}',
                                style: const TextStyle(fontSize: 13, color: AppColors.rojoDeep)),
                          Text('${ex['ko'] ?? ''}',
                              style: const TextStyle(fontSize: 13, color: AppColors.tintaLight)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
