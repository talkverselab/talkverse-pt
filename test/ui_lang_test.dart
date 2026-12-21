import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/l10n.dart';

/// 화면 언어 목록(12-13 추가 8개 포함).
void main() {
  test('화면 언어 29개 — 한국어 + 번역 28개, 가르치는 포르투갈어는 없고 베트남어가 있다', () {
    final codes = [for (final l in UiLang.langs) l.$1];
    expect(codes.length, 29);
    expect(codes.first, 'ko');
    expect(codes, isNot(contains('pt')));
    expect(codes, containsAll(['en', 'ja', 'zh-Hant', 'vi', 'nl']));
    // 12-13 추가 8개는 끝에, 아랍어·페르시아어만 RTL
    expect(codes.skip(21).toList(), ['zh-Hans', 'ru', 'tr', 'pl', 'hu', 'el', 'ar', 'fa']);
    expect(codes.where(UiLang.isRtl).toList(), ['ar', 'fa']);
    expect(arrowFwd, '→');
  });
}
