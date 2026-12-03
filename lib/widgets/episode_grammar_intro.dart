import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/dialogue_service.dart';
import '../services/episode_intro.dart';
import '../services/learner_prefs.dart';

/// 회화 앞의 「문법 한 장」(베트남어앱 12-02 를 옮김, 사용자 「단어 - 문법설명 한장 - 회화」) — 이 편 대사에 나오는 문법 사항을 짧게 보여 준다.
/// 많이 나오는 것부터 [EpisodeIntro.maxGrammar]개 + 「외우지 마세요」 안내. 같은 사항이 편마다 되풀이해 나오는 것이 뜻한 바다.
/// 문법 사항은 `tools/build_episode_intro_pt.py` 가 규칙으로 찾아 둔 것. 없으면 바로 [onDone].
class EpisodeGrammarIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  const EpisodeGrammarIntro({super.key, required this.dialogue, required this.onDone});

  @override
  State<EpisodeGrammarIntro> createState() => _EpisodeGrammarIntroState();
}

class _EpisodeGrammarIntroState extends State<EpisodeGrammarIntro> {
  List<GrammarHit>? _hits;

  @override
  void initState() {
    super.initState();
    EpisodeIntro.instance.grammar(widget.dialogue).then((h) {
      if (!mounted) return;
      if (h.isEmpty) return widget.onDone();
      setState(() => _hits = h);
    }).catchError((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    if (hits == null) return const Center(child: CircularProgressIndicator(color: AppColors.beni));
    final d = widget.dialogue;
    final note = EpisodeIntro.instance.note;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
          Text(tr('이 회화의 문법'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
          const SizedBox(height: 10),
          for (final h in hits)
            Container(
              key: ValueKey('grammar-${h.point.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.washi, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line), boxShadow: kCardShadow),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.point.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.beniDeep)),
                const SizedBox(height: 4),
                Text(h.point.ko, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.sumiLight)),
                if (h.turn != null) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      DialogueAudio.instance.stop();
                      speakTurn(d, h.turn!);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10)),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(padding: EdgeInsets.only(top: 2, right: 6), child: Icon(Icons.volume_up, size: 16, color: AppColors.beni)),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            _marked(LearnerPrefs.fill(h.turn!.tl), h.word),
                            Text(LearnerPrefs.fill(h.turn!.ko, ko: true), style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          if (note.isNotEmpty)
            Container(
              key: const ValueKey('grammar-note'),
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF3C4), borderRadius: BorderRadius.circular(12)),
              child: Text(tr(note), style: const TextStyle(fontSize: 13.5, height: 1.55, fontWeight: FontWeight.w700, color: AppColors.sumi)),
            ),
        ]),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, 6, 16, 12 + bottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('grammar-next'),
            onPressed: widget.onDone,
            style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: Text(tr('회화 보기'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }

  /// 예문에서 그 말만 굵게·색으로.
  Widget _marked(String tl, String word) {
    const base = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.4);
    final m = word.isEmpty ? null : RegExp('(?<![\\p{L}])${RegExp.escape(word)}(?![\\p{L}])', unicode: true, caseSensitive: false).firstMatch(tl);
    if (m == null) return Text(tl, style: base);
    return Text.rich(TextSpan(style: base, children: [
      TextSpan(text: tl.substring(0, m.start)),
      TextSpan(text: tl.substring(m.start, m.end), style: TextStyle(color: AppColors.beni, fontWeight: FontWeight.w900, backgroundColor: AppColors.beni.withValues(alpha: 0.10))),
      TextSpan(text: tl.substring(m.end)),
    ]));
  }
}
