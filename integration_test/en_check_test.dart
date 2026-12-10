// 영어 화면 네 곳 확인 — 2026-12-10 uk(READY/EN_SCREEN_CHECK.md). 언어감각 목록·회차 / 커리큘럼 / 글자·소리 설명.
// 어근·접사·활용 메뉴는 앱에 없음(동사 활용 메뉴는 12-08 에 뺌).
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/en_check_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/data/db/app_database.dart';
import 'package:portuguese_universe/data/db/seed_loader.dart';
import 'package:portuguese_universe/data/entitlement.dart';
import 'package:portuguese_universe/main.dart';
import 'package:portuguese_universe/screens/curriculum_screen.dart';
import 'package:portuguese_universe/screens/grammar_lesson_screen.dart';
import 'package:portuguese_universe/screens/pt_letters_screen.dart';
import 'package:portuguese_universe/screens/pt_sounds_screen.dart';
import 'package:portuguese_universe/screens/sense_course_screen.dart';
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

  testWidgets('en check', timeout: const Timeout(Duration(minutes: 20)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await Entitlement.load();
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await UiLang.set('en');
    await wait(t, 6000); // 뜻풀이 묶음 도착
    await step('sense', () async {
      await open(t, const SenseCourseScreen());
      await shot(t, 'en01_sense_list');
      await scroll(t, 500);
      await shot(t, 'en02_sense_list_more');
      await open(t, const SenseLessonScreen(index: 0));
      await shot(t, 'en03_sense_lesson');
      await scroll(t, 600);
      await shot(t, 'en04_sense_lesson_more');
    });
    await step('curriculum', () async {
      await open(t, const CurriculumScreen());
      await shot(t, 'en05_curriculum');
      final st = find.text('Stage 1');
      if (st.evaluate().isNotEmpty) {
        await t.tap(st.first);
        await wait(t, 2500);
      }
      await shot(t, 'en06_curriculum_stage1');
    });
    await step('letters', () async {
      await open(t, const PtLettersScreen());
      await shot(t, 'en07_letters');
      final pick = find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('letters-pick-'));
      if (pick.evaluate().isNotEmpty) {
        await t.tap(pick.first);
        await wait(t, 1500);
      }
      await scroll(t, 400);
      await shot(t, 'en08_letters_detail');
      await open(t, const PtSoundsScreen());
      await shot(t, 'en09_sounds');
      final b = find.text('B b');
      if (b.evaluate().isNotEmpty) {
        await t.tap(b.first);
        await wait(t, 1500);
        await shot(t, 'en10_sound_sheet');
      }
    });
    await step('grammar', () async {
      await open(t, const GrammarHubScreen());
      await shot(t, 'en11_grammar_list');
    });
  });
}
