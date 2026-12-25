import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/core/prefs.dart';
import 'package:portuguese_universe/core/ui_lang.dart';
import 'package:portuguese_universe/screens/profile_screen.dart';
import 'package:portuguese_universe/screens/sync_screen.dart';
import 'package:portuguese_universe/services/content_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RealHttp extends HttpOverrides {}

/// 그림은 묻고 나서만 받고, 「나중에」·그만 받기는 정말 멈추며 다시 묻지 않는다. 이어 받기는 설정에서(uk 12-25 23:00).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sync = ContentSync.instance;
  late Directory dir;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UiLang.code = 'ko';
    dir = Directory.systemTemp.createTempSync('pt_sync_test');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  testWidgets('누르기 전에는 받지 않고, 「나중에」는 받지 않은 채 앱을 열고 그 버전을 적어 둔다(작은 화면)', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {'scene/a.webp': '1', 'pt/512/b.webp': '1'}, version: 'v9');
    await t.pumpWidget(const MaterialApp(home: SyncScreen(next: Text('홈'))));
    await t.pump(const Duration(seconds: 5));
    expect(sync.progress.value.running, isFalse);
    expect(find.text('그림 2장 · 약 1MB'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tap(find.text('나중에'));
    await t.pumpAndSettle();
    expect(find.text('홈'), findsOneWidget);
    expect(sync.progress.value.running, isFalse);
    expect((await Prefs.getInstance()).getString('art_later_v1'), 'v9');
  });

  testWidgets('설정에서 열면 목록부터 확인하고, 못 불러오면 알린다', (t) async {
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {'scene/a.webp': '1'});
    await t.pumpWidget(const MaterialApp(home: SyncScreen()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('다시 시도'), findsOneWidget); // 시험 환경의 서버는 늘 실패
    expect(sync.progress.value.running, isFalse);
  });

  testWidgets('프로필 · 설정에 남은 그림이 보이고 내려받기 화면이 열린다', (t) async {
    t.view.physicalSize = const Size(400, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {for (var i = 0; i < 100; i++) 'pt/512/$i.webp': '1'});
    await t.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await t.pump();
    expect(find.text('그림 100장 · 약 2MB'), findsOneWidget);
    await t.tap(find.text('그림 내려받기'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SyncScreen), findsOneWidget);
  });

  test('받는 중에 멈추면 곧바로 멈추고, 바로 다시 눌러도 남은 것만 이어 받는다', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final gate = Completer<void>();
      final hits = <String>[];
      final srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      srv.listen((q) async {
        hits.add(q.uri.path);
        if (hits.length > 6) await gate.future; // 처음 여섯 개 뒤로는 답을 미룬다
        try {
          q.response.write('x');
          await q.response.close();
        } catch (_) {}
      });
      sync.setForTest(dir: dir, base: 'http://127.0.0.1:${srv.port}', wanted: {for (var i = 0; i < 40; i++) 'pt/512/$i.webp': '1'});
      sync.download().ignore();
      while (hits.length < 12) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      sync.cancel();
      final again = sync.download(); // 멈추는 중에 바로 다시
      gate.complete();
      await again.timeout(const Duration(seconds: 10));
      expect(sync.remaining.$1, 0);
      expect(hits.length, 12 + 34);
      expect(sync.progress.value.phase, 'done');
      await srv.close(force: true);
    }, _RealHttp());
  });

  test('받기·멈춤을 빨리 되풀이해도 마지막이 멈춤이면 받지 않는다', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final gate = Completer<void>();
      var hits = 0;
      final srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      srv.listen((q) async {
        hits++;
        await gate.future;
        try {
          await q.response.close();
        } catch (_) {}
      });
      sync.setForTest(dir: dir, base: 'http://127.0.0.1:${srv.port}', wanted: {for (var i = 0; i < 40; i++) 'pt/512/$i.webp': '1'});
      sync.download().ignore();
      while (hits < 6) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      sync.cancel();
      final again = sync.download();
      sync.cancel();
      await again.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(hits, 6);
      expect(sync.progress.value.running, isFalse);
      gate.complete();
      await srv.close(force: true);
    }, _RealHttp());
  });

  test('「나중에」를 고른 그림 버전은 켤 때 다시 묻지 않고, 그림이 바뀌면 다시 묻는다', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    var v = '1';
    await HttpOverrides.runWithHttpOverrides(() async {
      expect(await sync.init(), isTrue);
      await sync.later();
      expect(await sync.init(), isFalse);
      expect(sync.remaining.$1, 1); // 설정에서는 남은 것이 보인다
      v = '2';
      expect(await sync.init(), isTrue);
    }, _Manifest(() => v));
  });
}

/// 목록 주소에만 답하는 서버 흉내.
class _Manifest extends HttpOverrides {
  final String Function() v;
  _Manifest(this.v);
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(this);
}

class _Client implements HttpClient {
  final _Manifest m;
  _Client(this.m);
  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _Req(url.path == '/art/pt/manifest' ? '{"items":[{"key_512":"pt/512/a.webp?v=${m.v()}"}]}' : '{"items":[]}');
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Req implements HttpClientRequest {
  final String body;
  _Req(this.body);
  @override
  HttpHeaders get headers => _Headers();
  @override
  Future<HttpClientResponse> close() async => _Res(body);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Res extends Stream<List<int>> implements HttpClientResponse {
  final String body;
  _Res(this.body);
  @override
  int get statusCode => 200;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData, {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream.value(body.codeUnits).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}
