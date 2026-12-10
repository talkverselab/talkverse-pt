import 'ui_lang.dart';

export 'ui_lang.dart';

/// 화면 문구 번역 — 2026-12-03 화면 언어 고르기(vi d0b2495 방식)로 바뀜.
/// 예전에는 한국어/English/日本語/中文 네 가지를 앱 안 수동 사전(l10n_dict.dart)으로 바꿨으나,
/// 이제 21개 언어 번역 묶음(`assets/data/i18n/<코드>.json`, 서버 원고로도 받음)을 [UiLang] 이 읽는다.
/// 옛 사전의 영·일·중 번역은 번역 원고 `data/i18n/tr/{en,ja,zh-Hant}.json` 초벌로 옮겼다.
/// `tr()`·`trf()` 는 그대로 쓰고, 그 밖의 한국어 `Text('…')` 는 `core/tr_text.dart` 의 Text 가 옮긴다.

/// UI 문구 — 고른 화면 언어로. 묶음에 없으면 한국어 그대로.
String tr(String ko) => UiLang.tr(ko);

/// 낱말 뜻 — 화면 문구와 한국어가 같아도 학습 자료 쪽 번역을 쓴다(「나」= I · 「보통」= usually).
String trWord(String ko) => UiLang.trWord(ko);

/// 보간 문구 — 템플릿의 `{0}`, `{1}`… 자리에 값을 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = UiLang.tr(template);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return UiLang.code == 'en' ? _enSingular(s) : s;
}

/// 영어 화면에서 「1 episodes」「1 items」 같은 복수형을 단수로(uk 12-10 — 1 episode). 「0/1 episodes」처럼 분수는 그대로.
final _enOne = RegExp(r'(?<![\d/.,])1 (episodes|items|lines|words|sentences|turns|cards|days|questions|lessons|points|sets|sessions|topics|patterns|minutes|hours|months|years)\b');
String _enSingular(String s) => s.replaceAllMapped(_enOne, (m) => '1 ${switch (m[1]!) {
      'sentences' => 'sentence',
      _ => m[1]!.substring(0, m[1]!.length - 1),
    }}');
