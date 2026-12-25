import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/embed_env.dart';
import 'package:portuguese_universe/core/ui_lang.dart';
import 'package:portuguese_universe/embed.dart' show PortugueseUniverseApp;
import 'package:portuguese_universe/screens/sync_screen.dart';
import 'package:portuguese_universe/screens/ui_lang_select_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 첫 실행 순서: 그림 내려받기 → 화면 언어 → 홈 (전 언어앱 공통, 2026-12-25).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    embedded = false;
    SyncScreen.passed = false;
    UiLang.chosen = false;
    UiLang.code = 'ko';
    UiLang.notifier.value = 'ko';
  });

  testWidgets('내려받기 화면이 먼저, 「나중에」 뒤에 언어 고르기', (t) async {
    await t.pumpWidget(const PortugueseUniverseApp(syncFirst: true, main: Text('home')));
    expect(find.byType(SyncScreen), findsOneWidget);
    expect(find.byType(UiLangSelectScreen), findsNothing);
    await t.tap(find.byKey(const ValueKey('sync-later')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('지금 언어(한국어)를 그대로 골라도 홈으로 간다', (t) async {
    await t.pumpWidget(const PortugueseUniverseApp(main: Text('home')));
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    await t.tap(find.text('한국어'));
    await t.pump();
    await t.tap(find.text('OK · 한국어'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(UiLang.chosen, isTrue);
    expect(find.byType(UiLangSelectScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('통합 앱에서는 언어를 묻지 않는다', (t) async {
    embedded = true;
    await t.pumpWidget(const PortugueseUniverseApp(syncFirst: true, main: Text('home')));
    expect(find.byType(SyncScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sync-later')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(UiLangSelectScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    embedded = false;
  });
}
