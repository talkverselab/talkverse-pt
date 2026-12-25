import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/embed_env.dart';
import 'package:portuguese_universe/core/l10n.dart';
import 'package:portuguese_universe/core/prefs.dart';
import 'package:portuguese_universe/core/ui_lang.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 언어를 고르기 전에도 내려받기 화면이 기기 언어로 나온다 — 단독 앱·통합 앱 모두(2026-12-25).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('ui_lang_first');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() {
    embedded = false;
    dir.deleteSync(recursive: true);
  });

  for (final e in [false, true]) {
    test('고른 값이 없으면 기기 언어(통합 앱 $e)', () async {
      SharedPreferences.setMockInitialValues({});
      embedded = e;
      UiLang.code = 'ko';
      await UiLang.init();
      expect(UiLang.code, 'en'); // 시험 기기 = en_US
      expect(UiLang.notifier.value, 'en');
      expect(UiLang.chosen, isFalse);
      for (final s in ['포르투갈어유니버스', '그림 내려받기', '그림 준비 중', '지금 받기', '와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.']) {
        expect(UiLang.tr(s), isNot(matches(RegExp('[가-힣]'))), reason: s);
      }
      expect(trf('그림 {0}장 · 약 {1}MB', [120, 45]), isNot(matches(RegExp('[가-힣]'))));
    });
  }

  test('고른 값이 있으면 그것을 쓴다', () async {
    embedded = true;
    await (await Prefs.getInstance()).setString('ui_lang', 'ko');
    await UiLang.init();
    expect(UiLang.code, 'ko');
    expect(UiLang.chosen, isTrue);
  });

  test('기기 언어 짐작 — 없는 말은 영어', () {
    expect(UiLang.guess(const Locale('ko', 'KR')), 'ko');
    expect(UiLang.guess(const Locale('zh', 'TW')), 'zh-Hant');
    expect(UiLang.guess(const Locale('tl', 'PH')), 'fil');
    expect(UiLang.guess(const Locale('sv', 'SE')), 'en');
  });
}
