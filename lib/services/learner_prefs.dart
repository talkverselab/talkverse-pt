import 'package:flutter/foundation.dart';
import '../core/prefs.dart';
import '../core/ui_lang.dart';

/// 학습자 프로필(「나」) — 2026-11-02 사용자 지시 "성별이 정해지면 나가 나오는 거니까".
/// 회화의 화자 A = 학습자. 성별 → A 의 목소리(나중엔 장면 그림의 A 도), 이름 → `{name}` 자리.
class LearnerPrefs {
  LearnerPrefs._();
  static const _kName = 'learner_name';
  static const _kGender = 'learner_gender'; // male | female

  static final ValueNotifier<String> name = ValueNotifier('');
  static final ValueNotifier<String> gender = ValueNotifier('male');

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    name.value = p.getString(_kName) ?? '';
    gender.value = p.getString(_kGender) ?? 'male';
  }

  static Future<void> setName(String v) async {
    name.value = v.trim();
    (await Prefs.getInstance()).setString(_kName, name.value);
  }

  static Future<void> setGender(String v) async {
    gender.value = v == 'female' ? 'female' : 'male';
    (await Prefs.getInstance()).setString(_kGender, gender.value);
  }

  static bool get isFemale => gender.value == 'female';

  /// 화자 코드 → 목소리 성별. A = 학습자(프로필), C = 남성 조연, 그 밖(B·D) = 여성.
  static String voiceGender(String speaker) => speaker == 'A' ? gender.value : (speaker == 'C' ? 'male' : 'female');

  /// 이름을 비워 둔 학습자의 기본 이름(빈칸 기호를 화면에 남기지 않는다 — uk 12-09 05:50).
  /// 배우는 말 줄(tl)은 로마자, 한국어 화면의 뜻 줄은 한글.
  static String defaultName({bool ko = false}) =>
      ko && UiLang.code == 'ko' ? (isFemale ? '스텔라' : '알렉스') : (isFemale ? 'Stella' : 'Alex');

  /// 이름이 있으면 그 이름, 없으면 기본 이름.
  static String shownName({bool ko = false}) => name.value.isNotEmpty ? name.value : defaultName(ko: ko);

  /// 본문의 `{name}` 치환. 뜻 줄(ko)은 화면 언어로 먼저 옮긴 뒤 채운다(채운 뒤에는 번역 열쇠가 안 맞는다).
  static String fill(String text, {bool ko = false}) {
    if (!text.contains('{')) return text;
    var src = text;
    if (ko) {
      final t = UiLang.tr(text);
      if (t.contains('{name}') || !text.contains('{name}')) src = t;
    }
    final c = ko && UiLang.code == 'ko';
    return src
        .replaceAll('{name}', shownName(ko: ko))
        .replaceAll('{country}', ko ? (c ? '한국' : 'Korea') : 'Coreia')
        .replaceAll('{city}', ko ? (c ? '서울' : 'Seoul') : 'Seul')
        .replaceAll('{lang}', ko ? (c ? '한국어' : 'Korean') : 'coreano');
  }
}
