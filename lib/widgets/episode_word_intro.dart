import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';
import '../services/dialogue_service.dart';
import '../services/episode_intro.dart';
import '../services/ko_reading.dart';
import '../services/tts_service.dart';
import '../services/word_lookup.dart';

/// 회화 앞의 「새 단어」 — 이 편에 나오는 새 낱말을 한 칸씩 보여 주고 소리를 자동으로 들려준다(베트남어앱 12-02 를 옮김,
/// 사용자 지시 「모든 회화전에 회화에 나오는 새단어들은 한칸씩 보여주고 음성도 자동으로 나오게 … 음성은 끌 수 있음」).
/// 새 낱말 = 편의 원형 가운데 L0(빈도 1~45위)가 아니고 뜻이 있는 것([EpisodeIntro.newWords]). 없으면 바로 [onDone].
class EpisodeWordIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  const EpisodeWordIntro({super.key, required this.dialogue, required this.onDone});

  static const soundKey = 'word_intro_sound';

  @override
  State<EpisodeWordIntro> createState() => _EpisodeWordIntroState();
}

class _EpisodeWordIntroState extends State<EpisodeWordIntro> {
  List<(WordEntry, String)>? _words;
  final _page = PageController();
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Prefs.getInstance();
    final words = await EpisodeIntro.instance.newWords(widget.dialogue);
    if (!mounted) return;
    if (words.isEmpty) {
      widget.onDone();
      return;
    }
    setState(() {
      _sound = p.getBool(EpisodeWordIntro.soundKey) ?? true;
      _words = words;
    });
    _say(0);
  }

  void _say(int i) {
    final w = _words;
    if (_sound && w != null && i < w.length) TtsService.instance.speak(w[i].$1.word);
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    (await Prefs.getInstance()).setBool(EpisodeWordIntro.soundKey, _sound);
    if (_sound) {
      _say(_i);
    } else {
      TtsService.instance.stop();
    }
  }

  void _next() {
    if (_i >= _words!.length - 1) {
      _finish();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    }
  }

  void _finish() {
    TtsService.instance.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator(color: AppColors.beni));
    final last = _i >= words.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
        child: Row(children: [
          Text(trf('새 단어 {0} / {1}', [_i + 1, words.length]),
              key: const ValueKey('word-intro-count'), style: const TextStyle(color: AppColors.sumi, fontSize: 14, fontWeight: FontWeight.w800)),
          const Spacer(),
          IconButton(
            key: const ValueKey('word-intro-sound'),
            tooltip: _sound ? tr('소리 끄기') : tr('소리 켜기'),
            onPressed: _toggleSound,
            icon: Icon(_sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: _sound ? AppColors.beni : AppColors.muted),
          ),
          TextButton(
            key: const ValueKey('word-intro-skip'),
            onPressed: _finish,
            child: Text(tr('건너뛰기'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          ),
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
          itemBuilder: (context, i) => _WordCard(words[i].$1, seen: words[i].$2, onTap: () => TtsService.instance.speak(words[i].$1.word)),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + bottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('word-intro-next'),
            onPressed: _next,
            style: FilledButton.styleFrom(backgroundColor: AppColors.sumi, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            child: Text(last ? tr('다음: 문법 한 장') : tr('다음'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }
}

class _WordCard extends StatelessWidget {
  final WordEntry w;
  final String seen; // 회화 속 모양(원형과 다르면 함께 보인다)
  final VoidCallback onTap;
  const _WordCard(this.w, {required this.seen, required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(18), boxShadow: kCardShadow),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FutureBuilder<String?>(
                  future: ArtService.instance.urlFor(w.word),
                  builder: (context, s) => s.data == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image(image: artProvider(s.data!), height: 190, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                          ),
                        ),
                ),
                Text(w.word, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumi, fontSize: 34, fontWeight: FontWeight.w800, height: 1.2)),
                if (w.rd.isNotEmpty) KoReadingText(w.rd, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.beniDeep, fontSize: 16, fontWeight: FontWeight.w700)),
                if (seen.isNotEmpty && seen.toLowerCase() != w.word.toLowerCase())
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(trf('회화에서는 {0}', [seen]), style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  ),
                const SizedBox(height: 12),
                Text(trWord(w.ko), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.sumiLight, fontSize: 18, fontWeight: FontWeight.w700, height: 1.35)),
                if (w.rank != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(trf('빈도 {0}위', [w.rank]), style: const TextStyle(fontSize: 11, color: AppColors.muted))),
                const SizedBox(height: 14),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.touch_app_rounded, size: 14, color: AppColors.muted),
                  const SizedBox(width: 4),
                  Text(tr('누르면 다시 들려줘요'), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              ]),
            ),
          ),
        ),
      );
}
