import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/data/db/app_database.dart';
import 'package:portuguese_universe/core/prefs.dart';
import 'package:portuguese_universe/data/db/seed_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// DB 업데이트 번호가 바뀌어 다시 채워도 학습 기록은 같은 턴에 남아야 한다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('다시 채워도 학습 기록이 같은 턴에 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();

    final turns = await db.select(db.turns).get();
    expect(turns, isNotEmpty);
    final t = turns[3];
    final when = DateTime(2026, 11, 1);
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(
          turnId: Value(t.id),
          learned: const Value(true),
          favorite: const Value(true),
          lastReviewed: Value(when),
          reviewCount: const Value(5),
        ));

    // 번호가 달라진 상황을 만든다
    (await Prefs.getInstance()).setInt('db_version', -1);
    await seed.seedIfNeeded();

    final after = await db.select(db.turns).get();
    expect(after.length, turns.length);
    final same = after.singleWhere((r) => r.level == t.level && r.episodeId == t.episodeId && r.num == t.num);
    final p = await db.select(db.userProgress).get();
    expect(p.length, 1);
    expect(p.single.turnId, same.id);
    expect(p.single.learned, isTrue);
    expect(p.single.favorite, isTrue);
    expect(p.single.reviewCount, 5);
    expect(p.single.lastReviewed, when);
  });

  test('빈도 단어표가 채워진다(레마 칩 단어장)', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await SeedLoader(db).seedIfNeeded();
    final words = await db.select(db.words).get();
    expect(words.length, greaterThanOrEqualTo(2500));
    final querer = words.singleWhere((w) => w.word == 'querer');
    expect(querer.meaningKo, isNotEmpty);
    expect(querer.region, 'R1');
  });

  test('번호가 같으면 다시 채우지 않는다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();
    final first = (await db.select(db.turns).get()).first.id;
    await seed.seedIfNeeded();
    expect((await db.select(db.turns).get()).first.id, first);
  });

  test('말하기 통과 기록은 옛 이름(턴 id)에서 옮겨지고, 다시 채워도 같은 문장에 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();
    final prefs = await Prefs.getInstance();
    final turns = await db.select(db.turns).get();
    final a = turns[3], b = turns[5];
    await prefs.setInt('speak_best_${a.id}', 3);
    await prefs.setInt('speak_best_${b.id}', 1);
    await prefs.setInt(SeedLoader.speakKey(b), 2); // 새 이름이 더 높으면 낮추지 않는다
    await prefs.setInt('speak_best_999999', 2); // 없어진 턴
    await prefs.setInt('speak_best_r1_life_a1_4', 3); // 회화 원고 기록 — 건드리지 않는다

    for (var i = 0; i < 2; i++) {
      await prefs.setInt('db_version', -1);
      await seed.seedIfNeeded();
      final after = await db.select(db.turns).get();
      TurnRow now(TurnRow t) => after.singleWhere((r) => r.level == t.level && r.episodeId == t.episodeId && r.num == t.num);
      expect(now(a).id, isNot(a.id), reason: '턴 id 가 새로 매겨져야 이 시험이 뜻이 있다');
      expect(now(a).es, a.es);
      expect(prefs.getInt(SeedLoader.speakKey(now(a))), 3);
      expect(prefs.getInt(SeedLoader.speakKey(now(b))), 2);
      expect(prefs.getInt('speak_best_r1_life_a1_4'), 3);
      expect(prefs.getKeys().where((k) => k.startsWith('speak_best_')).length, 3);
    }
  });

  test('채우는 도중에 끊기면 통째로 되돌아가 기록이 남고, 다음에 켤 때 다시 채운다', () async {
    SharedPreferences.setMockInitialValues({});
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final seed = SeedLoader(db);
    await seed.seedIfNeeded();
    final prefs = await Prefs.getInstance();
    final t = (await db.select(db.turns).get())[3];
    await db.into(db.userProgress).insert(UserProgressCompanion.insert(turnId: Value(t.id), learned: const Value(true)));
    final turns = await seed.turnCount(), words = await seed.wordCount();

    // 기록·턴을 지운 뒤 턴을 다시 넣는 자리에서 실패하게 한다
    await db.customStatement("CREATE TRIGGER boom BEFORE INSERT ON turns BEGIN SELECT RAISE(ABORT, 'boom'); END");
    await prefs.setInt('db_version', -1);
    await expectLater(seed.seedIfNeeded(), throwsA(anything));
    expect((await db.select(db.userProgress).get()).single.turnId, t.id);
    expect(await seed.turnCount(), turns);
    expect(await seed.wordCount(), words);
    expect(prefs.getInt('db_version'), -1);

    await db.customStatement('DROP TRIGGER boom');
    await seed.seedIfNeeded();
    expect((await db.select(db.userProgress).get()).single.learned, isTrue);
    expect(prefs.getInt('db_version'), await SeedLoader.bundledVersion());
  });
}
