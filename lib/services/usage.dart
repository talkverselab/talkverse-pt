import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../core/l10n.dart';
import '../data/account.dart';
import '../usage_log.dart';
import 'audio_service.dart';
import 'dialogue_audio.dart';
import 'speech_service.dart';
import 'tts_service.dart';

/// 화면 열람 기록(~/talkverse/_shared/talkverse_usage/USAGE_LOG.md, 2026-11-28 — 베트남어앱 b333a09·8689b32·e70676a 를 옮김, 2026-11-29).
/// 학습 화면 한 단위를 열 때 한 줄. 화면 ID 는 `tools/usage_catalog_pt.py` 가 내보내는 목록(tool/usage_catalog.json)과 글자까지 같아야 한다.
///   회화 편 = 편 id(r1_culture_a1) · 언어감각 = sense/<회 id> · 문법 스텝 = grammar/lesson<번호>
class Usage {
  Usage._();

  static const lang = 'pt';

  /// 환불 규정의 열람률 기준(%) — 서버가 rule 을 주면 그 값을 쓴다.
  static const refundCutPct = 30;
  static const refundUrl = 'https://talkverse.uk/refund/';
  /// 환불 안내 — 앱이 열람률로 환불을 못 박지 않는다(환불은 스토어가 정함, 외부 리뷰 12-13). [pct] 는 옛 호출 자리만 남김.
  static String refundLine([int? pct]) => tr('환불은 구입한 스토어의 정책에 따릅니다.');

  /// 이용권 사는 화면(앱 안 결제)에 쓰는 한 줄 — 30% 문구는 쓰지 않는다(앱 안 결제 환불은 스토어가 정함, 사용자 확정 2026-11-28).
  static String get storeRefundLine => tr('환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.');

  static bool _on = false;

  /// 앱 시작 때 한 번. 실패해도 앱에는 영향이 없다.
  static Future<void> init() async {
    if (_on) return;
    _on = true;
    int? build;
    try {
      build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
    } catch (_) {}
    UsageLog.init(lang: lang, token: () async => Account.signedIn ? await Account.accessToken() : null, appBuild: build);
    WidgetsBinding.instance.addObserver(_Flush());
  }

  static void dialogue(String id) => UsageLog.view(id);
  static void sense(String lessonId) => UsageLog.view('sense/$lessonId');
  static void grammar(int number) => UsageLog.view('grammar/lesson$number');
  static void l0Day(int day) => UsageLog.view('l0/day$day');

  /// 유료 화면 중 연 수·전체(로그인했고 서버가 답할 때만). 못 받으면 null.
  static Future<({int viewed, int total, int cut})?> summary() async {
    try {
      if (!Account.signedIn) return null;
      final at = await Account.accessToken();
      if (at == null || at.isEmpty) return null;
      await UsageLog.flush();
      final r = await http.get(Uri.parse('${Account.base}/v1/usage/summary?lang=$lang'), headers: {'Authorization': 'Bearer $at'}).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final j = json.decode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      var viewed = 0, total = 0;
      for (final t in (j['tiers'] as List? ?? const [])) {
        if (t is! Map || t['tier'] == 'free') continue;
        viewed += (t['viewed'] as num?)?.toInt() ?? 0;
        total += (t['total'] as num?)?.toInt() ?? 0;
      }
      if (total <= 0) return null;
      final rule = j['rule'];
      final cut = rule is Map ? rule['none_from'] : null; // 비율(0~1)
      return (viewed: viewed, total: total, cut: cut is num && cut > 0 && cut <= 1 ? (cut * 100).round() : refundCutPct);
    } catch (_) {
      return null;
    }
  }
}

class _Flush with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      UsageLog.flush();
      // 앱이 뒤로 가면 소리·마이크를 멈춘다(외부 리뷰 12-13) — 실패해도 무시
      AudioService.instance.stop().catchError((_) {});
      DialogueAudio.instance.stop().catchError((_) {});
      TtsService.instance.stop().catchError((_) {});
      SpeechService.instance.stop().catchError((_) {});
    }
  }
}
