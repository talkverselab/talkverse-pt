import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/pt_letters.dart';
import '../services/tts_service.dart';

/// 글자와 발음 — 가르치는 차례대로 글자 띠에서 고르는 화면(베트남어 앱 「글자와 발음」 틀, 2026-12-03).
/// 차례: ① 같은 글자, 다른 소리 → ② 특수 글자·두 글자 소리 → ③ 콧소리 모음 → ④ 약해지는 모음 → ⑤ 악센트와 강세.
/// 위에서 아래로: 단계 칸 · 글자 띠(한 줄, 고르면 바로 읽음) · 머리 칸 · 세 칸(큰 글자·작은 글자·한글로) · 「이렇게 읽어요」
/// · 입 단면 그림(소리 나는 곳) · 예시 낱말(L0·L1 먼저, 누르면 읽음) · 맨 아래 고정 한 줄. 처음 열면 1초 뒤 첫 글자를 읽는다.
/// 소리는 기기 음성(TtsService, pt-PT). 데이터 = assets/data/alphabet/pt_letters.json(tools/build_letters_pt.py).
class PtLettersScreen extends StatefulWidget {
  const PtLettersScreen({super.key});

  /// 테스트에서 소리를 끈다(음성 플러그인이 없음).
  @visibleForTesting
  static bool muted = false;

  @override
  State<PtLettersScreen> createState() => _PtLettersScreenState();
}

// 소리 나는 곳 이름(화면 문구 — tr 로 바뀐다)
const _placeKo = {
  'bilabial': '두 입술',
  'labiodental': '윗니 + 아랫입술',
  'dental': '혀끝 + 윗니 뒤',
  'alveolar': '혀끝 + 윗잇몸',
  'postalveolar': '혓날 + 잇몸 뒤',
  'palatal': '혓바닥 + 센입천장',
  'velar': '혀 뒤 + 여린입천장',
  'uvular': '혀 뒤 + 목젖',
};

// 소리 나는 곳 — 그림 좌표(가로 173 × 세로 245, 뒤집기 전 = 오른쪽이 입술)
const _spot = {
  'bilabial': Offset(159, 137),
  'labiodental': Offset(154, 140),
  'dental': Offset(147, 131),
  'alveolar': Offset(143, 127),
  'postalveolar': Offset(136, 122),
  'palatal': Offset(124, 119),
  'velar': Offset(104, 124),
  'uvular': Offset(96, 133),
};

// 모음 그림마다 혀가 가장 높이 올라간 곳(같은 좌표)
const _vowelTop = {
  'a_vowel': Offset(120, 135), 'eh_vowel': Offset(127, 130), 'i_vowel': Offset(131, 125), 'u': Offset(108, 126),
  'ih_vowel': Offset(128, 127), 'uh_vowel': Offset(112, 131), 'neutral': Offset(118, 131),
};

class _PtLettersScreenState extends State<PtLettersScreen> {
  final _future = PtLetters.instance.load();
  int _step = 1;
  int _i = 0; // 그 단계의 글자 띠에서 고른 칸
  bool _touched = false; // 사용자가 이미 무언가 눌렀으면 자동 재생을 하지 않는다
  Timer? _auto;
  final _scroll = ScrollController(); // 글자를 바꾸면 맨 위(머리 칸)부터 보이게

  @override
  void initState() {
    super.initState();
    // 처음 열면 1초 뒤 첫 글자를 읽어 준다
    _future.then((d) {
      if (!mounted) return;
      _auto = Timer(const Duration(seconds: 1), () {
        if (!mounted || _touched) return;
        final first = d.$2.where((u) => u.step == _step).firstOrNull;
        if (first != null) _speak(first.say);
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _auto?.cancel();
    _scroll.dispose();
    if (!PtLettersScreen.muted) TtsService.instance.stop();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _speak(String text, {bool user = false}) {
    if (user) _touched = true;
    if (PtLettersScreen.muted || text.isEmpty) return;
    TtsService.instance.speak(text).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('글자와 발음'), style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4))),
      body: FutureBuilder<(List<LetterStep>, List<LetterUnit>)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Center(child: snap.hasError ? Text('${tr('데이터를 불러오지 못했어요')}\n${snap.error}') : const CircularProgressIndicator());
          }
          final (steps, all) = snap.data!;
          final units = all.where((u) => u.step == _step).toList();
          final u = units[_i.clamp(0, units.length - 1)];
          final step = steps.where((s) => s.id == _step).firstOrNull;
          return Column(children: [
            _stepBar(steps),
            _letterBar(units),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: ListView(
                    key: const ValueKey('letters-body'),
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    children: [
                      _header(u),
                      const SizedBox(height: 12),
                      _cells(u),
                      const SizedBox(height: 12),
                      _usage(u),
                      if (u.svg.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _picture(u),
                      ],
                      if (u.examples.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _examples(u),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (step != null) _note(step.lead),
          ]);
        },
      ),
    );
  }

  /// 단계 칸 — 다섯 단계를 한 줄에 나눠 담는다(좁은 폰에서도 다 보이게 이름은 두 줄까지).
  Widget _stepBar(List<LetterStep> steps) => Container(
        color: AppColors.washiDeep,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final s in steps)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    key: ValueKey('letters-step-${s.id}'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        _step = s.id;
                        _i = 0;
                        _touched = true;
                      });
                      _toTop();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
                      decoration: BoxDecoration(
                        color: _step == s.id ? AppColors.beni.withValues(alpha: 0.1) : AppColors.washi,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _step == s.id ? AppColors.beni : AppColors.line, width: _step == s.id ? 1.6 : 1),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(trf('{0}단계', [s.id]),
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: _step == s.id ? AppColors.beniDeep : AppColors.muted)),
                        Text(s.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, height: 1.25, fontWeight: FontWeight.w700, color: _step == s.id ? AppColors.beniDeep : AppColors.sumiLight)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );

  /// 글자 띠 — 그 단계의 글자를 가르치는 차례대로 한 줄. 고르면 아래가 바뀌고 바로 읽는다.
  Widget _letterBar(List<LetterUnit> units) => Container(
        height: 80,
        color: AppColors.washiDeep,
        child: ListView.separated(
          key: ValueKey('letters-strip-$_step'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          itemCount: units.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final on = i == _i;
            return GestureDetector(
              key: ValueKey('letters-pick-${units[i].key}'),
              onTap: () {
                setState(() => _i = i);
                _toTop();
                _speak(units[i].say, user: true);
              },
              child: Container(
                constraints: const BoxConstraints(minWidth: 56),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: on ? AppColors.beni : AppColors.washi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.beni.withValues(alpha: on ? 1 : 0.35), width: on ? 2 : 1.2),
                ),
                child: Text(units[i].glyph,
                    style: TextStyle(fontSize: units[i].glyph.length > 3 ? 18 : 26, fontWeight: FontWeight.bold, color: on ? Colors.white : AppColors.beni)),
              ),
            );
          },
        ),
      );

  Widget _header(LetterUnit u) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.beni.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.beni.withValues(alpha: 0.3), width: 1.2),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(UiLang.code == 'ko' ? '${u.glyph} · ${u.name}' : u.glyph, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.beniDeep)),
              const SizedBox(height: 2),
              Text('IPA [${u.ipa}] · ${tr('유럽 포르투갈어')}', style: const TextStyle(fontSize: 12, color: AppColors.sumiLight)),
            ]),
          ),
          IconButton(
            key: const ValueKey('letters-speak'),
            icon: const Icon(Icons.volume_up_rounded),
            color: AppColors.beni,
            tooltip: tr('발음 듣기'),
            onPressed: () => _speak(u.say, user: true),
          ),
        ]),
      );

  /// 세 칸 — 큰 글자 · 작은 글자 · 한글로(글자가 아닌 칸은 글자 · IPA · 한글로).
  Widget _cells(LetterUnit u) {
    const h = 104.0;
    final letter = u.cap.isNotEmpty;
    return Row(children: [
      Expanded(child: _cell(letter ? tr('큰 글자') : tr('글자'), letter ? u.cap : u.glyph, h)),
      const SizedBox(width: 8),
      Expanded(child: _cell(letter ? tr('작은 글자') : 'IPA', letter ? u.glyph : u.ipa, h)),
      if (UiLang.code == 'ko' || letter) const SizedBox(width: 8),
      // 한글 소리 칸은 한국어 화면 전용 — 다른 화면 언어에서는 글자면 IPA, 아니면 칸 없음(NOTICES 12-08 22:50 ②)
      if (UiLang.code == 'ko')
        Expanded(child: _cell(tr('한글로'), u.ko, h, small: u.ko.length > 3))
      else if (letter)
        Expanded(child: _cell('IPA', u.ipa, h, small: u.ipa.length > 3)),
    ]);
  }

  Widget _cell(String label, String text, double height, {bool small = false}) => Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.washi,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.muted.withValues(alpha: 0.3), width: 1.2),
        ),
        child: Stack(children: [
          Positioned(top: 6, right: 8, child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted))),
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text, style: TextStyle(fontSize: small ? 24 : 40, fontWeight: FontWeight.bold, color: AppColors.sumi, height: 1.1)),
              ),
            ),
          ),
        ]),
      );

  Widget _usage(LetterUnit u) {
    final lines = [if (u.why.isNotEmpty) u.why, ...u.lines];
    return _box(Icons.lightbulb_outline, tr('이렇게 읽어요'), [
      for (final l in lines)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('• ', style: TextStyle(fontSize: 13, color: AppColors.sumi)),
            Expanded(
              child: Text(l, style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.sumi, fontWeight: l == u.why ? FontWeight.w700 : FontWeight.w400)),
            ),
          ]),
        ),
    ]);
  }

  /// 옆얼굴 그림 — 얼굴이 왼쪽을 보게 뒤집고, 분홍 = 혀, 빨간 점 = 소리 나는 곳(모음은 혀가 가장 높은 곳).
  Widget _face(LetterUnit u) {
    final spot = u.place == 'vowel' ? _vowelTop[u.svg] : _spot[u.place];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 170),
      child: AspectRatio(
        aspectRatio: 173 / 245,
        child: Transform.flip(
          flipX: true,
          child: LayoutBuilder(
            builder: (context, c) => Stack(children: [
              Positioned.fill(
                child: SvgPicture.asset(assetPath('assets/images/articulation/${u.svg}.svg'), key: ValueKey('artic-${u.svg}'), fit: BoxFit.contain),
              ),
              if (spot != null)
                Positioned(
                  left: spot.dx / 173 * c.maxWidth - 8,
                  top: spot.dy / 245 * c.maxHeight - 8,
                  child: Container(
                    key: const ValueKey('artic-spot'),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE5282D),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [BoxShadow(color: Color(0x66E5282D), blurRadius: 6, spreadRadius: 2)],
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _picture(LetterUnit u) {
    final vowel = u.place == 'vowel';
    const cap = TextStyle(fontSize: 11.5, color: AppColors.muted);
    final title = vowel ? tr('입 모양과 혀의 자리') : trf('소리 나는 곳 · {0}', [tr(_placeKo[u.place] ?? '')]);
    return _box(Icons.place_outlined, title, [
      Center(child: _face(u)),
      const SizedBox(height: 4),
      Center(
        child: Text(vowel ? tr('분홍 = 혀 · 빨간 점 = 혀가 가장 높은 곳') : tr('분홍 = 혀 · 빨간 점 = 소리 나는 곳'), style: cap, textAlign: TextAlign.center),
      ),
      if (u.approx) Center(child: Text(tr('딱 맞는 그림이 없어 가장 가까운 소리의 그림이에요'), style: cap, textAlign: TextAlign.center)),
      if (u.step == 3) Center(child: Text(tr('콧소리: 실제로는 여린입천장이 내려가 코로도 숨이 나가요'), style: cap, textAlign: TextAlign.center)),
    ]);
  }

  /// 그 글자·소리가 든 낱말(L0·L1 먼저, 최대 12개) — 누르면 읽어 준다.
  Widget _examples(LetterUnit u) => _box(Icons.volume_up_outlined, trf('예시 낱말 {0}개 · 누르면 읽어 줘요', [u.examples.length]), [
        Wrap(spacing: 8, runSpacing: 8, children: [for (final w in u.examples) _chip(w)]),
      ]);

  Widget _chip(LetterWord w) => InkWell(
        key: ValueKey('letters-word-${w.w}'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => _speak(w.w, user: true),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(w.w, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            Text(w.rd, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.beni)),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(trWord(w.ko), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.sumiLight)),
            ),
          ]),
        ),
      );

  Widget _box(IconData icon, String title, List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.washi,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.beni.withValues(alpha: 0.25), width: 1.2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 16, color: AppColors.beni),
            const SizedBox(width: 6),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.beniDeep))),
          ]),
          const SizedBox(height: 8),
          ...children,
        ]),
      );

  /// 맨 아래 고정 한 줄 — 그 단계의 안내. 아이폰 홈 인디케이터·갤럭시 제스처 바만큼 띄운다.
  Widget _note(String text) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, 10, 16, 10 + bottomInset(context)),
        color: AppColors.gualdaBright.withValues(alpha: 0.6),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.sumi, fontWeight: FontWeight.w600, height: 1.4)),
      );
}
