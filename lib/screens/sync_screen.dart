import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/pt_decor.dart';

/// 그림(장면 컷·단어 그림) 내려받기 화면 — 먼저 장수·크기를 보이고 묻는다. 「지금 받기」를 누르기 전에는 받지 않는다(외부 리뷰 12-13).
/// 「나중에」·「그만 받기」 = 정말 멈춘다. 같은 그림 버전은 켤 때 다시 묻지 않고, 이어 받기는 프로필 → 설정(uk 12-25 23:00, ko 71f5ca1 와 같게).
/// [next] 가 있으면 켤 때 화면(끝나면 next 로), 없으면 설정에서 연 화면(끝나면 닫는다).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 이번 실행에서 내려받기 화면을 지났는가 — 화면 언어를 바꿔 앱이 다시 그려질 때 또 묻지 않는다.
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

enum _Step { checking, offline, ask, loading, failed, done }

class _SyncScreenState extends State<SyncScreen> {
  bool _left = false;
  bool get _fromSettings => widget.next == null;
  late _Step _step = _fromSettings ? _Step.checking : _Step.ask;

  @override
  void initState() {
    super.initState();
    if (_fromSettings) _check();
  }

  @override
  void dispose() {
    // 뒤에서 몰래 받지 않는다. 이미 나가며 멈췄으면 또 멈추지 않는다 — 곧바로 다시 열어 받는 것을 끊지 않게(mn de0e380)
    if (!_left) ContentSync.instance.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_step != _Step.checking) setState(() => _step = _Step.checking);
    final ok = await ContentSync.instance.check();
    if (!mounted) return;
    setState(() => _step = !ok ? _Step.offline : ContentSync.instance.remaining.$1 == 0 ? _Step.done : _Step.ask);
  }

  Future<void> _start() async {
    setState(() => _step = _Step.loading);
    await ContentSync.instance.download();
    if (!mounted || _left) return;
    if (ContentSync.instance.remaining.$1 > 0) {
      setState(() => _step = _Step.failed);
    } else if (_fromSettings) {
      setState(() => _step = _Step.done);
    } else {
      _go();
    }
  }

  void _later() {
    ContentSync.instance.later();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    final next = widget.next;
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  Widget _text(String s, {double size = 13, FontWeight? w, Color color = AppColors.sumiLight}) =>
      Text(s, textAlign: TextAlign.center, style: TextStyle(fontSize: size, fontWeight: w, color: color, height: 1.5));

  Widget _primary(String label, VoidCallback onTap) => FilledButton(
        key: const ValueKey('sync-start'),
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  Widget _secondary(String label) => OutlinedButton(
        key: const ValueKey('sync-later'),
        onPressed: _later,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, side: const BorderSide(color: AppColors.line), minimumSize: const Size.fromHeight(46), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  List<Widget> _body() {
    final (n, mb) = ContentSync.instance.remaining;
    const gap = SizedBox(height: 10), wide = SizedBox(height: 22);
    return switch (_step) {
      _Step.checking => const [Center(child: CircularProgressIndicator(color: AppColors.beni))],
      _Step.offline => [
          _text(tr('목록을 불러오지 못했어요. 인터넷 연결을 확인해 주세요.')),
          wide,
          _primary(tr('다시 시도'), _check),
        ],
      _Step.done => [
          _text(tr('그림을 모두 받았어요.'), size: 15, w: FontWeight.w800, color: AppColors.sumi),
          wide,
          _primary(tr('닫기'), _go),
        ],
      _Step.ask => [
          _text(trf('그림 {0}장 · 약 {1}MB', [n, mb]), size: 15, w: FontWeight.w800, color: AppColors.sumi),
          if (!_fromSettings) ...[
            const SizedBox(height: 6),
            _text(tr('와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.')),
            _text(tr('「프로필 · 설정」에서 언제든 받을 수 있어요.')),
          ],
          wide,
          _primary(tr('지금 받기'), _start),
          gap,
          _secondary(tr('나중에')),
        ],
      _Step.loading => [
          if (!_fromSettings) ...[_text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.')), wide],
          ValueListenableBuilder<SyncProgress>(
            valueListenable: ContentSync.instance.progress,
            builder: (_, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
              ),
              gap,
              _text('${p.done} / ${p.total}', size: 12, color: AppColors.muted),
            ]),
          ),
          wide,
          _secondary(tr(_fromSettings ? '그만 받기' : '그만 받고 앱 열기')),
        ],
      _Step.failed => [
          _text(trf('그림 {0}장을 받지 못했어요.', [n]), w: FontWeight.w700, color: Colors.redAccent),
          wide,
          _primary(tr('다시 받기'), _start),
          gap,
          _secondary(tr(_fromSettings ? '닫기' : '앱 열기')),
        ],
    };
  }

  @override
  Widget build(BuildContext context) => PopScope(
        onPopInvokedWithResult: (out, _) {
          if (!out || _left) return;
          _left = true; // 뒤로 가기로 나감 — 나가는 순간 멈춘다
          ContentSync.instance.cancel();
        },
        child: _page(),
      );

  Widget _page() => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: _fromSettings ? AppBar(title: Text(tr('그림 내려받기'))) : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_fromSettings) ...[
                      Center(child: GradText(tr('포르투갈어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                      const SizedBox(height: 28),
                      _text(tr(_step == _Step.loading ? '그림 준비 중' : '그림 내려받기'), size: 18, w: FontWeight.w800, color: AppColors.sumi),
                      const SizedBox(height: 8),
                    ],
                    ..._body(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
