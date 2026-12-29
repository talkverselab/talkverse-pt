import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/data/access.dart';
import 'package:portuguese_universe/data/entitlement.dart';
import 'package:portuguese_universe/services/chunk_index_service.dart';
import 'package:portuguese_universe/services/curriculum_service.dart';
import 'package:portuguese_universe/services/dialogue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 이용권 잠금 경계(PAYWALL_SPEC §2·§5): 1단계 열림 · 2단계 잠김 · 이용권 있으면 열림.
void main() {
  final svc = CurriculumService.instance;
  Dialogue d(String region, {bool free = false}) => Dialogue.fromJson({'id': 'x_$region', 'region': region, 'free': free, 'turns': []});

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Entitlement.set(false);
    svc.applyPlan({
      'rev': 2,
      'freeSteps': 2,
      'freeSenseLevels': 5,
      'stages': [
        {'n': 1, 'title': '1단계', 'dialogueIds': [], 'free': true},
        {'n': 2, 'title': '2단계', 'dialogueIds': [], 'free': false},
        {'n': 3, 'title': '3단계', 'dialogueIds': []}, // free 없음 → 1단계만 무료
      ],
    });
  });
  tearDown(() => svc.applyPlan(const {'rev': 0, 'stages': []}));

  test('이용권 없음: 1단계·free 편·옛 이야기·문법 1~2·언어감각 S1~S5만 열림', () {
    expect(Access.stageOpen('1'), isTrue);
    expect(Access.stageOpen('2'), isFalse);
    expect(Access.stageOpen('3'), isFalse);
    expect(Access.dialogueOpen(d('R0')), isFalse); // 12-03 vi 기준: 편 파일의 free 만 무료
    expect(Access.dialogueOpen(d('R1', free: true)), isTrue);
    expect(Access.dialogueOpen(d('L1')), isTrue);
    expect(Access.dialogueOpen(d('R2')), isFalse);
    expect(Access.dialogueOpen(d('R5')), isFalse);
    expect(Access.grammarStepOpen(2), isTrue);
    expect(Access.grammarStepOpen(3), isFalse);
    expect(Access.senseLevelOpen(5), isTrue);
    expect(Access.senseLevelOpen(6), isFalse);
  });

  test('서버 값이 무료 한도를 바꾼다', () {
    svc.applyPlan({
      'rev': 3,
      'freeSteps': 4,
      'freeSenseLevels': 3,
      'stages': [
        {'n': 1, 'dialogueIds': []},
        {'n': 2, 'dialogueIds': [], 'free': true},
      ],
    });
    expect(Access.stageOpen('2'), isTrue);
    expect(Access.grammarStepOpen(4), isTrue);
    expect(Access.senseLevelOpen(3), isTrue);
    expect(Access.senseLevelOpen(4), isFalse);
  });

  test('이용권 있으면 모두 열림', () async {
    await Entitlement.set(true);
    expect(Access.stageOpen('2'), isTrue);
    expect(Access.dialogueOpen(d('R4')), isTrue);
    expect(Access.grammarStepOpen(10), isTrue);
    expect(Access.senseLevelOpen(10), isTrue);
    await Entitlement.set(false);
  });

  test('단계 JSON 이 없으면(옛 R 모드) R0·R1 만 무료', () {
    svc.applyPlan(const {'rev': 0, 'stages': []});
    expect(Access.stageOpen('R1'), isTrue);
    expect(Access.stageOpen('R2'), isFalse);
  });

  test('회화 첫 화면 카드: 잠긴 편을 눌러 봤어도 그 편의 대사를 보이지 않는다', () async {
    final all = [d('R3'), d('R1', free: true), d('R2', free: true)];
    expect(Access.cardDialogue(all, 'x_R3')!.id, 'x_R1');
    expect(Access.cardDialogue(all, 'x_R2')!.id, 'x_R2');
    expect(Access.cardDialogue(all, null)!.id, 'x_R1');
    expect(Access.cardDialogue([d('R3')], 'x_R3'), isNull);
    await Entitlement.set(true);
    expect(Access.cardDialogue(all, 'x_R3')!.id, 'x_R3');
  });

  // 문장 카드·문장 찾기·말하기 연습은 DB 의 문장을 잠금 확인 없이 쓴다 — DB 에는 무료인 옛 이야기만 들어가야 한다.
  // 이 시험이 깨지면 그 화면들에 Access.dialogueOpen 확인을 넣은 뒤에 자료를 더할 것(12-29, my ff33259).
  test('DB 에 넣는 문장은 무료 옛 이야기뿐이고 유료 회화와 겹치지 않는다', () {
    final files = Directory('assets/data/dialogues').listSync().map((f) => f.uri.pathSegments.last).where((n) => RegExp(r'^L\d').hasMatch(n)).toList();
    expect(files, ['L1.json']);
    expect(Access.dialogueOpen(d('L1')), isTrue);
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
    final story = json.decode(File('assets/data/dialogues/L1.json').readAsStringSync()) as Map<String, dynamic>;
    final db = {for (final e in story['episodes'] as List) for (final t in e['turns'] as List) norm(t['es'] as String)};
    expect(db, isNotEmpty);
    for (final g in ['male', 'female']) {
      final eps = (json.decode(File('assets/data/pt-PT/dialogues/$g.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
      final paid = {
        for (final e in eps)
          if (!Access.dialogueOpen(Dialogue.fromJson(e)))
            for (final t in Dialogue.fromJson(e).turns) norm(t.tl),
      };
      expect(paid, isNotEmpty);
      expect(db.intersection(paid), isEmpty, reason: g);
    }
  });

  test('문장 찾기: 잠긴 문법 강의의 예문은 이용권이 있을 때만 나온다', () async {
    final idx = ChunkIndexService.instance
      ..add(const IndexedSentence('Zebra azul.', '제브라', '파란 얼룩말', '문법 · 2', 'female', grammarStep: 2))
      ..add(const IndexedSentence('Zebra verde.', '제브라', '초록 얼룩말', '문법 · 3', 'female', grammarStep: 3))
      ..add(const IndexedSentence('Zebra preta.', '제브라', '검은 얼룩말', '회화', 'female'));
    Set<String> found(String q) => {for (final h in idx.search(q)) for (final s in h.sentences) s.tl};
    expect(found('zebra'), {'Zebra azul.', 'Zebra preta.'});
    expect(found('얼룩말'), {'Zebra azul.', 'Zebra preta.'}); // 뜻으로
    expect(found('제브라'), {'Zebra azul.', 'Zebra preta.'}); // 독음으로
    expect(idx.search('verde'), isEmpty);
    expect(idx.topWords(9), isNot(contains('verde')));
    expect(idx.all.length, 2);
    await Entitlement.set(true); // 결제하면 다시 읽지 않아도 열린다
    expect(found('zebra'), contains('Zebra verde.'));
    expect(idx.search('verde'), isNotEmpty);
    expect(idx.topWords(9), contains('verde'));
  });
}
