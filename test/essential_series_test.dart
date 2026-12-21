import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/screens/dialogue_level_screen.dart';
import 'package:portuguese_universe/services/dialogue_service.dart';

/// 토크버스 필수 회화(12-14): series 가 붙은 편은 단계 목록 맨 위 줄, 떼면 자기 주제 줄로 내려간다(편 id 를 코드에 적지 않음).
void main() {
  List<Map<String, dynamic>> bundle() =>
      (json.decode(File('assets/data/pt-PT/dialogues/male.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  test('series 가 있는 편 = L1 맨 위 줄(L1 필수 편 전부)', () {
    final l1 = bundle().map(Dialogue.fromJson).where((d) => d.cliff == 'L1').toList();
    final g = groupLevel(l1);
    expect(g.keys.first, DialogueService.essentialKey);
    expect(g[DialogueService.essentialKey]!.map((d) => d.id), ['tv_01', 'tv_02', 'tv_03', 'tv_04', 'tv_05', 'tv_06', 'tv_07', 'tv_09']);
  });

  test('서버 원고에서 series 를 떼면 맨 위 줄이 사라지고 생활 줄로 내려간다', () {
    final l1 = bundle().map((m) => Dialogue.fromJson({...m}..remove('series'))).where((d) => d.cliff == 'L1').toList();
    final g = groupLevel(l1);
    expect(g.containsKey(DialogueService.essentialKey), isFalse);
    expect(g['life']!.map((d) => d.id), containsAll(['tv_01', 'tv_05']));
  });
}
