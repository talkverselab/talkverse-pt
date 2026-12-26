import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/services/learner_prefs.dart';
import 'package:portuguese_universe/services/art_service.dart';
import 'package:portuguese_universe/services/content_sync.dart';

void main() {
  List<int> cuts(int total, int c) => [for (var i = 1; i <= total; i++) ArtService.cutNo(i, total, c)];

  test('회화 그림은 대사를 컷 수로 고르게 나눈다', () {
    expect(cuts(8, 4), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, 4), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, 4), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, 4), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
  });

  test('빠진 컷은 가까운 컷, 여자판은 여자판 컷 수로 센다', () async {
    ContentSync.instance.sceneIndex = {
      'a': {1: 'a1', 2: 'a2', 4: 'a4'},
      'a_f': {1: 'f1', 2: 'f2'},
    };
    final old = LearnerPrefs.gender.value;
    addTearDown(() => LearnerPrefs.gender.value = old);
    Future<String> at(int n) async => (await ArtService.instance.sceneCut('a', n, total: 12))!.split('/').last;
    LearnerPrefs.gender.value = 'male';
    expect([await at(1), await at(4), await at(7), await at(12)], ['a1', 'a2', 'a2', 'a4']);
    LearnerPrefs.gender.value = 'female';
    expect([await at(1), await at(6), await at(7), await at(12)], ['f1', 'f1', 'f2', 'f2']);
  });
}
