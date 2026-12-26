import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/services/art_service.dart';

/// 낱말 그림은 낱말이 정확히 맞을 때만 — 순위 번호가 같은 다른 낱말의 그림을 붙이지 않는다(uk 12-26).
void main() {
  test('그림이 없는 낱말은 그림 없이', () async {
    final art = ArtService.instance
      ..setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [
          {'word': 'carta', 'rank': 1, 'key_512': 'c.webp'},
        ],
      }));
    expect(await art.urlFor('carta'), 'https://x/art/c.webp');
    expect(await art.urlFor('contra'), isNull);
  });

  test('새 철자는 옛 철자의 그림을 쓰고, 틀린 뜻의 그림은 보이지 않는다', () async {
    final art = ArtService.instance
      ..setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [
          {'word': 'óptimo', 'key_512': 'o.webp'},
          {'word': 'acção', 'key_512': 'old.webp'},
          {'word': 'ação', 'key_512': 'new.webp'},
          {'word': 'fato', 'key_512': 'fact.webp'},
          for (final w in ['prestar', 'como', 'tocar', 'cabo']) {'word': w, 'key_512': '$w.webp'},
        ],
      }));
    expect(await art.urlFor('ótimo'), 'https://x/art/o.webp');
    expect(await art.urlFor('ação'), 'https://x/art/new.webp');
    expect(await art.urlFor('fato'), isNull);
    for (final w in ['prestar', 'como', 'tocar', 'cabo']) {
      expect(await art.urlFor(w), isNull, reason: w);
    }
  });
}
