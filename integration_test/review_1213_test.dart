// 외부 리뷰 수정 확인(12-13 uk RELAY) — 영어 화면에서 L0 그림 지도(핀 이름표)와 이용권 창(닫기 X·풀어 쓴 혜택).
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/review_1213_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/data/db/app_database.dart';
import 'package:portuguese_universe/data/db/seed_loader.dart';
import 'package:portuguese_universe/data/entitlement.dart';
import 'package:portuguese_universe/main.dart';
import 'package:portuguese_universe/screens/l0_course_screen.dart';
import 'package:portuguese_universe/screens/paywall_screen.dart';
import 'package:portuguese_universe/services/achievement_service.dart';
import 'package:portuguese_universe/services/ko_reading.dart';
import 'package:portuguese_universe/services/learner_prefs.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2500);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  Future<void> step(String name, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      // ignore: avoid_print
      print('SHOT_FAIL:$name $e');
    }
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> open(WidgetTester t, Widget screen) async {
    await t.pumpWidget(const SizedBox());
    await wait(t, 300);
    await t.pumpWidget(const PortugueseUniverseApp());
    await wait(t, 3000);
    nav(t).push(MaterialPageRoute(builder: (_) => screen));
    await wait(t, 3000);
  }

  Future<void> scroll(WidgetTester t, double dy) async {
    await t.drag(find.byType(Scrollable).last, Offset(0, -dy));
    await wait(t, 800);
  }

  testWidgets('review 1213', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await Entitlement.load();
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await UiLang.set('en');
    await wait(t, 6000); // 뜻풀이 묶음 도착
    await step('l0map', () async {
      await open(t, const L0CourseScreen());
      await scroll(t, 250);
      await shot(t, 'r01_l0_map_en');
    });
    await step('paywall', () async {
      await t.pumpWidget(const SizedBox());
      await wait(t, 300);
      await t.pumpWidget(const PortugueseUniverseApp());
      await wait(t, 3000);
      PaywallScreen.show(nav(t).context).ignore();
      await wait(t, 16000); // 스토어 연결 실패 화면까지
      await shot(t, 'r02_paywall_en');
    });
  });
}
