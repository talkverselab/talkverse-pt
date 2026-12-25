import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'core/platform.dart' show avoidDisplayFeatures;
import 'services/tts_service.dart' show TtsService;

import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/entitlement.dart';
import 'data/purchase.dart';
import 'screens/main_screen.dart';
import 'screens/sync_screen.dart';
import 'screens/ui_lang_select_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';
import 'services/script_sync.dart';
import 'screens/sense_course_screen.dart' show SenseCourse;
import 'services/usage.dart';

export 'core/embed_env.dart' show embedded;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09 uk 설계(일본어앱·이탈리아어앱 embed.dart 와 같은 구조).
/// 단독 앱 `main()` 도 이 두 함수를 쓴다: `await embedInit(standalone: true)` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit()` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.

late final AppDatabase appDb;
bool _inited = false;

/// 켤 때 걸리는 일(낱말 채우기·서버 원고·그림 목록)의 결과 — null 이면 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지(12-25, ko 8c71c99).
final ValueNotifier<bool?> _startup = ValueNotifier(null);

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 초기화(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
/// 기기 안 설정만 읽고 바로 돌아온다 — 오래 걸리는 일은 [_startupWork] 가 뒤에서 하고 그동안 시작 화면([StartingScreen])이 보인다.
Future<void> embedInit({bool standalone = false}) async {
  if (_inited) return;
  _inited = true;
  embedded = !standalone;
  WidgetsFlutterBinding.ensureInitialized();
  appDb = AppDatabase();
  // 준비 단계 하나가 실패해도 시작 화면에 멈추지 않게 — 실패한 것은 기본값으로 연다(외부 리뷰 12-13)
  Future<void> step(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      debugPrint('startup step failed: $e');
    }
  }
  await step(KoReadingPrefs.load);
  await step(Entitlement.load);
  await step(LearnerPrefs.load);
  await step(AchievementService.instance.load);
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  // 통합 앱이면 결제 스트림은 공용 결제가 넘겨준다(Purchase.onPurchaseUpdates).
  Purchase.ownStream = standalone;
  // 상품 = PAYWALL_SPEC §1(언어 4 + 종합 2). 가격은 스토어 값만 보인다(코드에 원화·할인 표시 없음, 11-23).
  Purchase.configure('pt', const [
    Plan('lang_pt_1m', 1),
    Plan('lang_pt_3m', 3),
    Plan('lang_pt_1y', 12),
    Plan('lang_pt_life', 0),
    Plan('all_1y', 12, bundle: true),
    Plan('all_life', 0, bundle: true),
  ]);
  await step(UiLang.init); // 화면 언어(설명 언어) — 번역 묶음은 서버 원고로도 받는다(vi d0b2495)
  _startupWork().then((v) => _startup.value = v); // 기다리지 않는다 — 첫 화면을 먼저 그린다
}

/// 오래 걸리는 시작 일 셋을 함께 한다. 하나가 실패해도 앱은 열린다.
Future<bool> _startupWork() async {
  Future<void> seed() async {
    try {
      await SeedLoader(appDb).seedIfNeeded();
    } catch (e) {
      debugPrint('seed failed: $e');
    }
  }

  // 회화 원고 서버 받기 — 켤 때마다 무조건, 그림·음성 내려받기와 따로(일본어앱 빌드 113·114, CONTENT_SYNC §6).
  // 느린 망에서는 startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록을 다시 읽는다).
  Future<void> script() async {
    final sync = ScriptSync.instance.refresh().then((changed) async {
      if (!changed) return;
      SenseCourse.clear(); // 서버 원고가 늦게 들어와도 언어감각 새 회차를 다시 읽게(vi 23b0008)
      await UiLang.reload(); // 새 원고의 번역도 이번 실행부터
    }).catchError((Object e) => debugPrint('script sync failed: $e'));
    await sync.timeout(ScriptSync.startupWait, onTimeout: () {});
  }

  // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(사용자 지시 2026-11-04)
  Future<bool> art() async {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    final wide = v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
    try {
      return await ContentSync.instance.init(large: wide).timeout(const Duration(seconds: 10)); // 목록을 끝없이 기다리지 않게
    } catch (_) {
      return false;
    }
  }

  final (_, _, syncFirst) = await (seed(), script(), art()).wait;
  return syncFirst;
}

/// runApp 에 넘기는 위젯(통합 앱은 이 언어 화면으로). [onSwitchLanguage] 가 있으면 프로필 · 설정에 「다른 언어 배우기」.
/// [onOrientation] = 단독 앱이 화면 방향을 다시 계산할 때(통합 앱은 넘기지 않는다).
Widget embedApp({VoidCallback? onSwitchLanguage, void Function(double shortest)? onOrientation}) {
  switchLanguage = onSwitchLanguage;
  return PortugueseUniverseApp(startup: _startup, onOrientation: onOrientation);
}

class PortugueseUniverseApp extends StatelessWidget {
  final bool syncFirst;

  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면). 없으면 [syncFirst] 를 그대로 쓴다.
  final ValueListenable<bool?>? startup;
  final void Function(double shortest)? onOrientation;
  final Widget main; // 홈 — 시험에서만 바꿔 넣는다
  const PortugueseUniverseApp({super.key, this.syncFirst = false, this.startup, this.onOrientation, this.main = const MainScreen()});

  Widget _first(bool sync) => sync && !SyncScreen.passed ? SyncScreen(next: FirstLang(main: main)) : FirstLang(main: main);

  @override
  Widget build(BuildContext context) {
    // 화면 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감) — const 화면까지 새 언어로.
    return ValueListenableBuilder<String>(
      valueListenable: UiLang.notifier,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey('app-$lang'),
        title: tr('포르투갈어유니버스'),
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: TtsService.messenger, // 목소리 없음 안내 등 서비스가 띄우는 아래 알림
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        // 아이폰 Dynamic Type·갤럭시 글자 크기 설정이 커도 타일이 깨지지 않게 1.2배까지만
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          if (onOrientation != null) WidgetsBinding.instance.addPostFrameCallback((_) => onOrientation!(mq.size.shortestSide));
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2)),
            child: Builder(builder: (c) => avoidDisplayFeatures(c, child ?? const SizedBox.shrink())), // 듀오 옆 상태 표시줄·경첩 비키기(core/platform.dart, 외부 리뷰 12-13)
          );
        },
        // 첫 실행 순서(전 언어앱 공통, 12-25): 그림 내려받기 → 화면 언어 고르기 → 홈.
        home: startup == null
            ? _first(syncFirst)
            : ValueListenableBuilder<bool?>(valueListenable: startup!, builder: (_, sync, _) => sync == null ? const StartingScreen() : _first(sync)),
      ),
    );
  }
}

/// 켤 때 할 일을 하는 동안 바로 보이는 시작 화면 — 배우는 언어 이름과 도는 표시.
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Português', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.sumi)),
            SizedBox(height: 24),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.beni)),
          ]),
        ),
      );
}

/// 단독 앱을 처음 켰을 때 한 번 화면 언어를 고르고 홈으로(2026-12-03). 이미 골랐으면 바로 홈.
/// 통합 앱(Talkverse)은 언어를 앱 쪽에서 정하므로 여기서 묻지 않는다 — 프로필 · 설정에서 바꿀 수 있다.
class FirstLang extends StatefulWidget {
  final Widget main;
  const FirstLang({super.key, required this.main});
  @override
  State<FirstLang> createState() => _FirstLangState();
}

class _FirstLangState extends State<FirstLang> {
  @override
  Widget build(BuildContext context) => embedded || UiLang.chosen
      ? widget.main
      // 고른 언어가 지금 언어와 같으면 UiLang.notifier 가 울리지 않으므로 여기서도 다시 그린다
      : UiLangSelectScreen(onDone: () => setState(() {}));
}
