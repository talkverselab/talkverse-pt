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
}
