// 심사 리뷰용 화면별 스크린샷 — 2026-12-08 (uk 공지 「앱 화면을 화면별로 찍어 READY/shots/pt」).
// 실행: python3 tools/pane_shots.py <시뮬레이터 UDID> <출력폴더> integration_test/review_shots_test.dart
// 한 단계가 실패해도 나머지는 찍는다(SHOT_FAIL 줄). 무료 사용자(이용권 없음) 상태로 찍는다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/data/db/app_database.dart';
import 'package:portuguese_universe/data/db/seed_loader.dart';
import 'package:portuguese_universe/data/entitlement.dart';
import 'package:portuguese_universe/main.dart';
import 'package:portuguese_universe/screens/appendix_screen.dart';
import 'package:portuguese_universe/screens/chunk_search_screen.dart';
import 'package:portuguese_universe/screens/dialogue_level_screen.dart';
import 'package:portuguese_universe/screens/grammar_lesson_screen.dart';
import 'package:portuguese_universe/screens/l0_course_screen.dart';
import 'package:portuguese_universe/screens/login_screen.dart';
import 'package:portuguese_universe/screens/paywall_screen.dart';
import 'package:portuguese_universe/screens/pt_letters_screen.dart';
import 'package:portuguese_universe/screens/sense_course_screen.dart';
import 'package:portuguese_universe/screens/sentence_flashcard_screen.dart';
import 'package:portuguese_universe/screens/speaking_practice_screen.dart';
import 'package:portuguese_universe/screens/topic_vocab_screen.dart';
import 'package:portuguese_universe/screens/word_freq_screen.dart';
import 'package:portuguese_universe/screens/word_quiz_screen.dart';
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

  Future<void> home(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await wait(t, 300);
    await t.pumpWidget(const PortugueseUniverseApp());
    await wait(t, 3000);
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

  Future<void> open(WidgetTester t, Widget screen) async {
    await home(t);
    nav(t).push(MaterialPageRoute(builder: (_) => screen));
    await wait(t, 2500);
  }

  Future<void> episode(WidgetTester t, int level, String id) async {
    await open(t, DialogueLevelScreen(level: DialogueLevel.all[level]));
    final k = find.byKey(ValueKey('level-ep-$id'));
    await t.scrollUntilVisible(k, 300, scrollable: find.byType(Scrollable).last);
    await wait(t, 500);
    await t.tap(k);
    await wait(t, 3500);
  }

  Future<void> run(WidgetTester t, String lang) async {
    await UiLang.set(lang);
    final s = lang;
    if (lang != 'ko') {
      await step('home_fresh', () async {
        // 화면 언어를 바꾼 직후의 홈 — 뜻풀이 묶음이 온 뒤 카드 제목이 다시 그려지는지
        await home(t);
        await wait(t, 6000);
        await shot(t, '01b_home_after_pack_$s');
      });
    }
    await step('home', () async {
      await home(t);
      await shot(t, '01_home_$s');
    });
    if (lang == 'ko') {
      await step('home_menu', () async {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
        await shot(t, '02_home_menu_$s');
        await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
        await shot(t, '03_home_menu2_$s');
      });
      for (final (i, icon, n) in [(4, Icons.menu_book_outlined, 'tab_learn'), (5, Icons.bar_chart_outlined, 'tab_progress'), (6, Icons.person_outline, 'tab_profile')]) {
        await step(n, () async {
          await home(t);
          await t.tap(find.byIcon(icon).first);
          await wait(t, 1500);
          await shot(t, '0${i}_${n}_$s');
        });
      }
      await step('ui_lang', () async {
        await home(t);
        await t.tap(find.byIcon(Icons.person_outline).first);
        await wait(t, 1500);
        final f = find.text('화면 언어');
        await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
        await t.tap(f.first);
        await wait(t, 1500);
        await shot(t, '07_ui_language_$s');
      });
      await step('l0', () async {
        await open(t, const L0CourseScreen());
        await shot(t, '08_l0_course_$s');
      });
    }
    await step('level_L1', () async {
      await open(t, DialogueLevelScreen(level: DialogueLevel.all[0]));
      await shot(t, '10_level_L1_list_$s');
    });
    if (lang == 'ko') {
      await step('level_L4', () async {
        await open(t, DialogueLevelScreen(level: DialogueLevel.all[3]));
        await shot(t, '11_level_L4_list_$s');
      });
    }
    await step('ep_old', () async {
      await episode(t, 3, 'r1_travel_a1');
      await shot(t, '12_episode_old_art_audio_$s');
      // 새 낱말 카드·문법 한 장을 건너뛰고 대사 화면까지
      for (final k in ['word-intro-skip', 'grammar-next']) {
        final f = find.byKey(ValueKey(k));
        if (f.evaluate().isNotEmpty) {
          await t.tap(f.first, warnIfMissed: false);
          await wait(t, 1500);
        }
      }
      await shot(t, '13_episode_old_lines_$s');
    });
    await step('ep_new', () async {
      await episode(t, 0, 'l1_chat_01');
      await shot(t, '14_episode_new_1203_$s');
    });
    if (lang == 'ko') {
      await step('ep_locked', () async {
        await episode(t, 0, 'l1_chat_17');
        await shot(t, '15_episode_locked_$s');
      });
    }
    await step('paywall', () async {
      await home(t); // 앱과 같이 아래에서 올라오는 시트로 연다(PaywallScreen.show)
      PaywallScreen.show(nav(t).context).ignore();
      await wait(t, 1500);
      await shot(t, '16_paywall_$s'); // 스토어에 연결하는 중 — 위에 혜택·무료 범위
      await wait(t, 14000); // 불러오기 제한 12초 뒤 실패 안내
      await shot(t, '16b_paywall_fail_$s');
    });
    await step('cliff', () async {
      await open(t, const WordFreqScreen());
      await shot(t, '17_cliff_words_$s');
    });
    await step('login', () async {
      await open(t, const LoginScreen()); // 동의 문구·약관·방침 링크(ko·en)
      await shot(t, '27_login_$s');
    });
    if (lang != 'ko') return;
    final rest = <(String, Widget)>[
      ('18_word_quiz', const WordQuizHome()),
      ('19_topic_vocab', const TopicVocabScreen()),
      ('20_letters_sounds', const PtLettersScreen()),
      ('21_sense_course', const SenseCourseScreen()),
      ('22_grammar', const GrammarHubScreen()),
      ('23_sentence_cards', const SentenceFlashcardScreen()),
      ('24_speaking', const SpeakingPracticeScreen()),
      ('25_chunk_search', const ChunkSearchScreen()),
      ('26_appendix_keyboard_travel', const AppendixScreen()),
    ];
    for (final (n, w) in rest) {
      await step(n, () async {
        await open(t, w);
        await shot(t, '${n}_$s');
      });
    }
  }

  testWidgets('review shots', timeout: const Timeout(Duration(minutes: 25)), (t) async {
    appDb = AppDatabase();
    await SeedLoader(appDb).seedIfNeeded();
    await KoReadingPrefs.load();
    await Entitlement.load();
    await LearnerPrefs.load();
    await AchievementService.instance.load();
    await run(t, 'ko');
    await run(t, 'en');
  });
}
