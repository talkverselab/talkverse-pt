import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/ko_reading.dart';
import 'l0_course_screen.dart';

/// 키보드 연습 — L0 자주 쓰는 문장 따라 쓰기(베트남어앱 keyboard_practice_screen 의 틀, vi 7c3f025·1dc49a3).
/// 첫 화면 = 포르투갈어 글자(ç ã õ á é ê ó ô à í ú) 넣는 법 한 장 + 상황 묶음별 「문장 따라 쓰기」.
/// 따라 쓰기 = 보이는 문장을 그대로 친다(대소문자·문장부호는 보지 않고, 악센트는 본다). 낱말마다 맞으면 초록, 다 맞으면 다음으로.
/// 틀렸다는 표시는 하지 않는다 — 악센트만 다르면 「악센트를 확인해 보세요」만. 문장이 나오면 바로 읽어 준다.
class KeyboardData {
  static final _punct = RegExp(r'[.,!?…;:«»"“”()¿¡]');

  /// 견주기용: 소문자 · 문장부호 뺌 · 공백 하나로.
  static String norm(String s) => s.toLowerCase().replaceAll(_punct, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  static const _fold = {'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ç': 'c', 'é': 'e', 'ê': 'e', 'í': 'i', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ü': 'u'};
  static String fold(String s) => norm(s).split('').map((c) => _fold[c] ?? c).join();

  /// 다 맞게 쳤는가(악센트까지).
  static bool same(String typed, String target) => norm(typed) == norm(target);

  /// 악센트만 다르게 쳤는가.
  static bool accentOnly(String typed, String target) => !same(typed, target) && norm(typed).isNotEmpty && fold(typed) == fold(target);

  /// 문장의 낱말 가운데 앞에서부터 맞게 친 수.
  static int matched(String typed, String target) {
    final t = norm(typed).split(' '), g = norm(target).split(' ');
    var n = 0;
    while (n < t.length && n < g.length && t[n] == g[n]) {
      n++;
    }
    return n;
  }
}

/// 다 쳐 본 묶음(묶음 id).
class KeyboardProgress {
  static const _key = 'kbd_done_v1';
  static Future<Set<String>> done() async => ((await Prefs.getInstance()).getStringList(_key) ?? const []).toSet();
  static Future<void> mark(String id) async {
    final p = await Prefs.getInstance();
    await p.setStringList(_key, ({...?p.getStringList(_key), id}).toList());
  }
}

class KeyboardPracticeScreen extends StatefulWidget {
  const KeyboardPracticeScreen({super.key});
  @override
  State<KeyboardPracticeScreen> createState() => _KeyboardPracticeScreenState();
}

class _KeyboardPracticeScreenState extends State<KeyboardPracticeScreen> {
  L0Course? _c;
  Set<String> _done = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await L0Data.load();
    final d = await KeyboardProgress.done();
    if (mounted) {
      setState(() {
        _c = c;
        _done = d;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('키보드 연습')), actions: const [KoReadingToggleAction()]),
      body: c == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
              const _AccentCard(),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 18, 2, 6),
                child: Text(tr('문장 따라 쓰기'), style: const TextStyle(color: AppColors.sumi, fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              for (var i = 0; i < c.sits.length; i++) _tile(i + 1, c.sits[i]),
            ]),
    );
  }

  Widget _tile(int n, L0Sit s) {
    final done = _done.contains(s.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        child: ListTile(
          key: ValueKey('kbd-${s.id}'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: () async {
            await openFull(context, (_) => TypingScreen(id: s.id, title: tr(s.title), items: s.items));
            _load();
          },
          title: Text('$n. ${tr(s.title)} · ${trf('{0}문장', [s.items.length])}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          subtitle: Text(s.items.first.tl, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          trailing: Icon(done ? Icons.check_circle : Icons.chevron_right, color: done ? AppColors.matcha : AppColors.muted),
        ),
      ),
    );
  }
}

/// 악센트 글자 넣는 법 — 한 장. 설명은 이것뿐.
class _AccentCard extends StatelessWidget {
  const _AccentCard();

  static const groups = [('a', 'á à â ã'), ('e', 'é ê'), ('i', 'í'), ('o', 'ó ô õ'), ('u', 'ú'), ('c', 'ç')];

  @override
  Widget build(BuildContext context) {
    Widget key(String k) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.sumi.withValues(alpha: 0.25))),
          child: Text(k, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('악센트 글자 넣는 법'), style: const TextStyle(color: AppColors.sumi, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(tr('휴대폰 키보드에 「포르투갈어(포르투갈)」를 추가하세요. 글자 키를 길게 누르면 악센트 글자가 나옵니다. 아래 글자 단추로 넣어도 돼요.'),
            style: const TextStyle(color: AppColors.sumiLight, fontSize: 12.5, height: 1.5)),
        const SizedBox(height: 10),
        Wrap(spacing: 14, runSpacing: 8, children: [
          for (final g in groups)
            Row(mainAxisSize: MainAxisSize.min, children: [
              key(g.$1),
              const SizedBox(width: 6),
              Text(g.$2, style: const TextStyle(color: AppColors.sumi, fontSize: 15, fontWeight: FontWeight.w700)),
            ]),
        ]),
        const SizedBox(height: 10),
        Text(tr('예: não · está · três · obrigação · café'), style: const TextStyle(color: AppColors.beni, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// 따라 쓰기 — 보이는 문장을 그대로 친다. 낱말마다 맞으면 초록. 다 맞으면 다음 문장으로.
class TypingScreen extends StatefulWidget {
  final String id, title;
  final List<L0Item> items;
  const TypingScreen({super.key, required this.id, required this.title, required this.items});
  @override
  State<TypingScreen> createState() => _TypingScreenState();
}

class _TypingScreenState extends State<TypingScreen> {
  static const accents = ['á', 'à', 'â', 'ã', 'ç', 'é', 'ê', 'í', 'ó', 'ô', 'õ', 'ú'];
  final _c = TextEditingController();
  final _focus = FocusNode();
  int _i = 0;
  bool _ok = false, _finished = false;

  L0Item get _it => widget.items[_i];

  @override
  void initState() {
    super.initState();
    _c.addListener(_check);
    // 문장이 나오면 바로 들려준다(vi 1dc49a3) — 첫 문장은 화면이 뜬 뒤에.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) speakSentence(_it.tl);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    DialogueAudio.instance.stop();
    super.dispose();
  }

  void _check() {
    final ok = KeyboardData.same(_c.text, _it.tl);
    if (ok != _ok) {
      setState(() => _ok = ok);
      if (ok) speakSentence(_it.tl);
    } else {
      setState(() {});
    }
  }

  void _insert(String ch) {
    final v = _c.value, sel = v.selection.isValid ? v.selection : TextSelection.collapsed(offset: v.text.length);
    final text = v.text.replaceRange(sel.start, sel.end, ch);
    _c.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: sel.start + ch.length));
    _focus.requestFocus();
  }

  Future<void> _next() async {
    if (_i + 1 >= widget.items.length) {
      await KeyboardProgress.mark(widget.id);
      if (mounted) setState(() => _finished = true);
      return;
    }
    setState(() {
      _i++;
      _ok = false;
    });
    _c.clear();
    _focus.requestFocus();
    speakSentence(_it.tl);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text('${widget.title} · ${_finished ? n : _i + 1}/$n'), actions: const [KoReadingToggleAction()]),
      body: SafeArea(top: false, child: _finished ? _doneView() : _typeView()),
    );
  }

  Widget _doneView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.check_circle, size: 46, color: AppColors.matcha),
            const SizedBox(height: 12),
            Text(trf('{0}문장을 다 쳐 봤어요', [widget.items.length]), style: const TextStyle(color: AppColors.sumi, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.beni),
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(tr('목록으로')),
            ),
          ]),
        ),
      );

  Widget _typeView() {
    final it = _it;
    final words = it.tl.split(' ');
    final good = KeyboardData.matched(_c.text, it.tl);
    final accentOnly = KeyboardData.accentOnly(_c.text, it.tl);
    return ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)), children: [
      LinearProgressIndicator(value: _i / widget.items.length, backgroundColor: AppColors.line, color: AppColors.matcha, minHeight: 4),
      const SizedBox(height: 18),
      Center(
        child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
          for (var k = 0; k < words.length; k++)
            Text(words[k],
                key: ValueKey('kbd-word-$k'),
                style: TextStyle(fontSize: words.length <= 3 ? 34 : 26, fontWeight: FontWeight.w800, color: k < good ? AppColors.matcha : AppColors.sumi)),
        ]),
      ),
      if (it.rd.isNotEmpty) KoReadingText(it.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.beni)),
      Text(it.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: AppColors.sumiLight)),
      const SizedBox(height: 16),
      TextField(
        key: const ValueKey('kbd-input'),
        controller: _c,
        focusNode: _focus,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _ok ? _next() : _focus.requestFocus(),
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.sumi),
        decoration: InputDecoration(
          hintText: tr('여기에 따라 쓰세요'),
          filled: true,
          fillColor: AppColors.washiDeep,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _ok ? AppColors.matcha : AppColors.line, width: _ok ? 2 : 1)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _ok ? AppColors.matcha : AppColors.beni, width: 2)),
          suffixIcon: _ok ? const Icon(Icons.check_circle, color: AppColors.matcha) : null,
        ),
      ),
      if (accentOnly)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr('거의 다 왔어요 — 악센트를 확인해 보세요'), key: const ValueKey('kbd-accent-hint'), style: const TextStyle(fontSize: 12.5, color: AppColors.er, fontWeight: FontWeight.w700)),
        ),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final a in accents)
          SizedBox(
            width: 40,
            height: 38,
            child: OutlinedButton(
              key: ValueKey('kbd-acc-$a'),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: AppColors.line)),
              onPressed: () => _insert(a),
              child: Text(a, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.sumi)),
            ),
          ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        TextButton.icon(onPressed: () => speakSentence(it.tl), icon: const Icon(Icons.volume_up, size: 18), label: Text(tr('듣기'))),
        const Spacer(),
        FilledButton(
          key: const ValueKey('kbd-next'),
          style: FilledButton.styleFrom(backgroundColor: _ok ? AppColors.matcha : AppColors.beni),
          onPressed: _next,
          child: Text(_ok ? tr('다음') : tr('건너뛰기')),
        ),
      ]),
    ]);
  }
}
