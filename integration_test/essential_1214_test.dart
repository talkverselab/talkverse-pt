// 토크버스 필수 회화(12-14 uk) — L1 회화 목록 맨 위 줄에 5편·「★ 필수」 뱃지. 숨긴 편도 보이게 해서 찍는다.
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/essential_1214_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/data/db/app_database.dart';
import 'package:portuguese_universe/data/db/seed_loader.dart';
import 'package:portuguese_universe/data/entitlement.dart';
import 'package:portuguese_universe/main.dart';
import 'package:portuguese_universe/services/achievement_service.dart';
import 'package:portuguese_universe/services/ko_reading.dart';
import 'package:portuguese_universe/services/learner_prefs.dart';
import 'package:portuguese_universe/screens/dialogue_level_screen.dart';
import 'package:portuguese_universe/services/dialogue_service.dart';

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

  Future<void> level(WidgetTester t, String name) async {
    await t.pumpWidget(const SizedBox());
    await wait(t, 300);
    await t.pumpWidget(const PortugueseUniverseApp());
    await wait(t, 4000);
    t.state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => DialogueLevelScreen(level: DialogueLevel.all.first)));
    await wait(t, 5000);
    // ignore: avoid_print
    print('ESSENTIAL_BADGES:${find.byKey(const ValueKey('essential-badge')).evaluate().length}');
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  testWidgets('L1 맨 위 줄 필수 회화', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    DialogueService.showHidden = true;
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await Entitlement.load();
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await UiLang.set('ko');
    await level(t, 'e01_l1_essential_ko');
    await UiLang.set('en');
    await wait(t, 4000);
    await level(t, 'e02_l1_essential_en');
  });
}
