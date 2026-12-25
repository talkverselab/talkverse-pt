import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/embed.dart';
import 'package:portuguese_universe/core/ui_lang.dart';
import 'package:portuguese_universe/screens/sync_screen.dart';
import 'package:portuguese_universe/screens/ui_lang_select_screen.dart';
import 'package:portuguese_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 답이 오지 않는 인터넷.
class _Dead extends HttpOverrides {
  int asked = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _DeadClient(this);
}

class _DeadClient implements HttpClient {
  final _Dead net;
  _DeadClient(this.net);
  @override
  Future<HttpClientRequest> getUrl(Uri url) {
    net.asked++;
    return Completer<HttpClientRequest>().future;
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => getUrl(url);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// 켤 때 할 일이 끝나지 않아도 첫 화면은 바로 그려지고, 끝나면 다음 화면으로 넘어간다(uk 12-25).
void main() {
  for (final e in [false, true]) {
    testWidgets('하는 동안 시작 화면, 끝나면 다음 화면(통합 앱 $e)', (t) async {
      embedded = e;
      SyncScreen.passed = false;
      UiLang.chosen = false;
      addTearDown(() => embedded = false);
      final st = ValueNotifier<bool?>(null);
      await t.pumpWidget(PortugueseUniverseApp(startup: st, main: const Text('home')));
      expect(find.byType(StartingScreen), findsOneWidget);
      expect(find.text('home'), findsNothing);
      st.value = false;
      await t.pump();
      expect(find.byType(StartingScreen), findsNothing);
      expect(find.byType(UiLangSelectScreen), e ? findsNothing : findsOneWidget);
      expect(find.text('home'), e ? findsOneWidget : findsNothing);
    });

    testWidgets('받을 그림이 있으면 내려받기 화면으로(통합 앱 $e)', (t) async {
      embedded = e;
      SyncScreen.passed = false;
      addTearDown(() => embedded = false);
      final st = ValueNotifier<bool?>(null);
      await t.pumpWidget(PortugueseUniverseApp(startup: st, main: const Text('home')));
      st.value = true;
      await t.pump();
      expect(find.byType(SyncScreen), findsOneWidget);
    });
  }

  testWidgets('통합 앱 embedInit — 인터넷이 답하지 않아도 바로 돌아오고 시작 화면이 그려진다', (t) async {
    final dir = Directory.systemTemp.createTempSync('startup');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    final net = _Dead();
    final old = HttpOverrides.current;
    HttpOverrides.global = net;
    addTearDown(() => HttpOverrides.global = old);
    await t.runAsync(() async {
      final w = Stopwatch()..start();
      await embedInit();
      expect(w.elapsed, lessThan(ScriptSync.startupWait));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    expect(embedded, isTrue);
    expect(net.asked, greaterThanOrEqualTo(3), reason: '서버 원고·그림 목록을 뒤에서 함께 묻는다');
    await t.pumpWidget(embedApp());
    expect(find.byType(StartingScreen), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    embedded = false;
  });

  test('서버 원고는 3초까지만 기다린다', () => expect(ScriptSync.startupWait, const Duration(seconds: 3)));

  test('상태를 읽는 중에 또 불러도 다 읽은 뒤에 돌아온다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory.systemTemp.createTempSync('script_init');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/state.json').writeAsStringSync('{"rev":5,"files":{"a.json":"x"},"removed":[]}');
    Directory('${dir.path}/files').createSync();
    File('${dir.path}/files/a.json').writeAsStringSync('{"new":1}');
    final s = ScriptSync.forTest(dir: dir, fetch: (_) async => null, baseline: {'rev': 2, 'files': {'a.json': 'old'}});
    s.init().ignore();
    expect(await s.load('a.json'), '{"new":1}');
  });
}
