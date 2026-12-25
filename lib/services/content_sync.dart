import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import '../core/embed_env.dart';
import '../core/prefs.dart';

/// 그림(장면 컷·단어 그림) 기기 내려받기 + 버전 관리 — 사용자 지시 2026-11-04
/// "앱 시작할 때 로딩하면서 다운로드 받고, 업데이트 번호가 다르면 갱신".
///
/// - 시작 때 매니페스트 둘(단어 그림 `/art/pt/manifest`, 장면 컷 `/art/pt/scene/manifest`)을 받아
///   기기에 맞는 크기(폰 584·512, 태블릿 1168·512)의 파일 목록을 만들고, 그 목록의 `?v=` 해시로 **그림 버전**을 계산한다.
/// - 저장된 버전과 다르면(처음 설치 포함) 묻는 화면(`SyncScreen`)을 띄우고, 「지금 받기」를 누른 뒤에만 바뀐 파일을 내려받는다(같은 `?v=` 는 건너뜀).
///   「나중에」 = 받지 않는다(받던 중이면 멈춘다). 같은 그림 버전은 켤 때 다시 묻지 않고 프로필 → 설정에서 이어 받는다(uk 12-25 23:00).
///   아직 없는 그림은 볼 때 네트워크로 나온다.
/// - 파일은 앱 지원 폴더 `art/<키>` 에 두고, 색인 `art/index.json`(키 → v) 으로 관리한다.
/// - 그림을 그리는 쪽은 `artProvider(url)` 로 — 기기에 있으면 파일, 없으면 네트워크.
/// - 회화·단어 DB 버전은 번들 `assets/data/version.json` 의 `db` 번호(SeedLoader 가 비교).
class SyncProgress {
  final String phase; // idle | manifest | download | done | offline
  final int done, total;
  final bool running;
  const SyncProgress(this.phase, this.done, this.total, this.running);
  double get ratio => total == 0 ? 0 : done / total;
}

/// 회화 음성 한 줄(매니페스트 항목) — 일본어앱과 같은 모양.
class AudioLine {
  final String key;
  final int ms;
  final String text, rd, ko;
  const AudioLine(this.key, this.ms, this.text, this.rd, this.ko);
}

class ContentSync {
  ContentSync._();
  static final ContentSync instance = ContentSync._();

  static const wordsManifestUrl = 'https://auth.talkverse.uk/art/pt/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/pt/scene/manifest';
  static const _prefVersion = 'art_version_v1';
  static const _prefLater = 'art_later_v1'; // 「나중에」를 고른 그림 버전
  static const _prefScene = 'art_scene_manifest_v1';
  /// 회화 음성(2026-11-09 단계 A): `GET …/art/pt/audio/manifest` → items[{episode,turn,voice(m·f),key,ms,text,rd,ko}].
  /// 색인만 만든다 — 지금 음성은 시험판(사용자 판정 「실패」)이라 미리 내려받지 않고 주소로 재생한다.
  /// 재생은 `DialogueAudio`(글이 지금 대사와 같을 때만). 음성이 통과하면 `_applyAudio` 에서 `_put` 으로 내려받기에 넣는다.
  static const audioManifestUrl = 'https://auth.talkverse.uk/art/pt/audio/manifest';
  static const _prefAudio = 'art_audio_manifest_v1';
  static const _concurrency = 6;

  final ValueNotifier<SyncProgress> progress = ValueNotifier(const SyncProgress('idle', 0, 0, false));
  Directory? _dir;
  final Map<String, String> _index = {}; // 키(?v 뺀 것) → v
  final Map<String, String> _wanted = {}; // 키 → v (이번 버전 목록)
  String _base = 'https://auth.talkverse.uk/art';
  String? _wantedVersion;
  bool _large = false;
  bool _cancel = false;
  Map<String, Map<int, String>> sceneIndex = {}; // 편id → {컷 → 키(?v 포함)} — ArtService 가 네트워크 전에 본다
  Map<String, Map<int, Map<String, AudioLine>>> audioIndex = {}; // 편id → {턴 → {m|f → 음성}}
  String get base => _base;

  /// 시작 때 한 번. 색인을 읽고 매니페스트를 받아 "받을 게 있는지"를 돌려준다(오프라인이면 false).
  Future<bool> init({bool large = false}) async {
    _large = large;
    try {
      _dir = Directory('${await dataDir()}/art');
      if (!await _dir!.exists()) await _dir!.create(recursive: true);
      final f = File('${_dir!.path}/index.json');
      if (await f.exists()) _index.addAll((json.decode(await f.readAsString()) as Map).cast<String, String>());
    } catch (e) {
      debugPrint('ContentSync: 색인 읽기 실패 $e');
    }
    final prefs = await Prefs.getInstance();
    // 저장된 장면 매니페스트가 있으면 먼저 색인으로(오프라인 대비)
    final cachedScene = prefs.getString(_prefScene);
    if (cachedScene != null) _applyScene(cachedScene);
    final cachedAudio = prefs.getString(_prefAudio);
    if (cachedAudio != null) _applyAudio(cachedAudio);
    progress.value = const SyncProgress('manifest', 0, 0, true);
    final ok = await _fetchManifests(prefs);
    if (!ok) {
      progress.value = const SyncProgress('offline', 0, 0, false);
      return false;
    }
    final missing = _missing.length;
    final stored = prefs.getString(_prefVersion);
    progress.value = SyncProgress(missing > 0 ? 'download' : 'done', _wanted.length - missing, _wanted.length, false);
    if (missing == 0 && stored != _wantedVersion) await prefs.setString(_prefVersion, _wantedVersion!);
    return missing > 0 && stored != _wantedVersion && prefs.getString(_prefLater) != _wantedVersion;
  }

  /// 설정에서 열 때 — 목록을 새로 받아 남은 것을 센다(그림은 받지 않는다). 목록을 못 받으면 false.
  Future<bool> check() async {
    if (_running != null) return true;
    final ok = _dir != null && await _fetchManifests(await Prefs.getInstance());
    final n = _missing.length;
    progress.value = SyncProgress(!ok ? 'offline' : n > 0 ? 'download' : 'done', _wanted.length - n, _wanted.length, false);
    return ok;
  }

  /// 「나중에」 — 받던 것을 멈추고, 이 그림 버전은 켤 때 다시 묻지 않는다.
  Future<void> later() async {
    cancel();
    final v = _wantedVersion;
    if (v != null) await (await Prefs.getInstance()).setString(_prefLater, v);
  }

  Iterable<String> get _missing => _wanted.entries.where((e) => _index[e.key] != e.value).map((e) => e.key);

  Future<bool> _fetchManifests(Prefs prefs) async {
    try {
      // 셋을 함께 받는다 — 차례로 받으면 그만큼 시작이 늦다(ko 8c71c99)
      final audio = _get(audioManifestUrl).then<String?>((v) => v, onError: (Object _) => null);
      final (w, s) = await (_get(wordsManifestUrl), _get(sceneManifestUrl)).wait;
      if (w == null || s == null) return false;
      _wanted.clear();
      final wj = json.decode(w) as Map<String, dynamic>;
      _base = (wj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      for (final it in (wj['items'] as List? ?? const [])) {
        final k = (it as Map)['key_512'] as String?;
        if (k != null) _put(k);
      }
      _applyScene(s);
      await prefs.setString(_prefScene, s);
      try {
        final a = await audio;
        if (a != null && _applyAudio(a)) await prefs.setString(_prefAudio, a);
      } catch (e) {
        debugPrint('ContentSync: 음성 매니페스트 없음 $e');
      }
      final keys = _wanted.entries.map((e) => '${e.key}@${e.value}').toList()..sort();
      _wantedVersion = sha1.convert(utf8.encode(keys.join('\n'))).toString().substring(0, 16);
      return true;
    } catch (e) {
      debugPrint('ContentSync: 매니페스트 실패 $e');
      return false;
    }
  }

  void _applyScene(String body) {
    try {
      final sj = json.decode(body) as Map<String, dynamic>;
      _base = (sj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      final idx = <String, Map<int, String>>{};
      for (final it in (sj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final k = (_large ? m['key_1168'] : m['key_584']) as String? ?? m['key_1168'] as String?;
        final ep = m['episode'] as String?;
        final cut = m['cut'];
        if (k == null || ep == null || cut is! int) continue;
        idx.putIfAbsent(ep, () => {})[cut] = k;
        _put(k);
      }
      sceneIndex = idx;
    } catch (e) {
      debugPrint('ContentSync: 장면 매니페스트 해석 실패 $e');
    }
  }

  bool _applyAudio(String body) {
    try {
      final aj = json.decode(body) as Map<String, dynamic>;
      final idx = <String, Map<int, Map<String, AudioLine>>>{};
      for (final it in (aj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final ep = m['episode'] as String?, k = m['key'] as String?, voice = m['voice'] as String?;
        final turn = m['turn'];
        if (ep == null || k == null || voice == null || turn is! int) continue;
        String s(String f) => m[f] is String ? m[f] as String : '';
        idx.putIfAbsent(ep, () => {}).putIfAbsent(turn, () => {})[voice] = AudioLine(k, (m['ms'] as num?)?.toInt() ?? 0, s('text'), s('rd'), s('ko'));
      }
      audioIndex = idx;
      return true;
    } catch (e) {
      debugPrint('ContentSync: 음성 매니페스트 해석 실패 $e');
      return false;
    }
  }

  void _put(String keyWithV) {
    final i = keyWithV.indexOf('?v=');
    final key = i < 0 ? keyWithV : keyWithV.substring(0, i);
    final v = i < 0 ? '0' : keyWithV.substring(i + 3);
    _wanted[key] = v;
  }

  /// 모자란 파일을 내려받는다(여러 번 불러도 한 번만 돈다). 끝나면 버전을 저장.
  Future<void>? _running;
  Future<void> download() {
    final r = _running;
    if (r != null && _cancel) {
      final stops = _stops; // 멈추는 중이면 다 멈춘 다음 새로 받는다(mn 066de6d) — 기다리는 사이 또 멈추면 받지 않는다(my b15a30b)
      return r.then((_) => stops == _stops ? download() : null);
    }
    return _running ??= _download().whenComplete(() => _running = null);
  }

  Future<void> _download() async {
    _cancel = false;
    final todo = _wanted.entries.where((e) => _index[e.key] != e.value).toList();
    var done = _wanted.length - todo.length;
    progress.value = SyncProgress('download', done, _wanted.length, true);
    final q = List.of(todo);
    var since = 0;
    Future<void> worker() async {
      while (q.isNotEmpty && !_cancel) {
        final e = q.removeAt(0);
        if (await _fetchFile(e.key, e.value)) {
          _index[e.key] = e.value;
          since++;
          done++;
        }
        progress.value = SyncProgress('download', done, _wanted.length, true);
        if (since >= 20) {
          since = 0;
          await _saveIndex();
        }
      }
    }
    await Future.wait([for (var i = 0; i < _concurrency; i++) worker()]);
    await _saveIndex();
    final left = _missing.length;
    if (left == 0 && _wantedVersion != null) {
      (await Prefs.getInstance()).setString(_prefVersion, _wantedVersion!);
    }
    progress.value = SyncProgress(left == 0 ? 'done' : 'download', _wanted.length - left, _wanted.length, false);
  }

  /// 받기를 멈춘다 — 받던 연결도 바로 끊는다.
  int _stops = 0;
  void cancel() {
    if (_running == null) return;
    _stops++;
    _cancel = true;
    for (final c in _active.toList()) {
      c.close(force: true);
    }
  }

  final Set<HttpClient> _active = {};

  Future<bool> _fetchFile(String key, String v) async {
    try {
      final f = File('${_dir!.path}/$key');
      await f.parent.create(recursive: true);
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      _active.add(client);
      try {
        final req = await client.getUrl(Uri.parse('$_base/$key${v == '0' ? '' : '?v=$v'}'));
        req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-pt/0.1');
        final res = await req.close().timeout(const Duration(seconds: 40));
        if (res.statusCode != 200) return false;
        final tmp = File('${f.path}.part');
        final sink = tmp.openWrite();
        try {
          await res.pipe(sink).timeout(const Duration(seconds: 60)); // 본문이 멈추면 이 파일은 실패로(진행 막대가 서지 않게)
        } on TimeoutException {
          await sink.close().catchError((_) {});
          if (tmp.existsSync()) tmp.deleteSync();
          return false;
        }
        await tmp.rename(f.path);
        return true;
      } finally {
        _active.remove(client);
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('ContentSync: 받기 실패 $key $e');
      return false;
    }
  }

  Future<void> _saveIndex() async {
    try {
      await File('${_dir!.path}/index.json').writeAsString(json.encode(_index), flush: true);
    } catch (_) {}
  }

  /// 그림 주소(또는 키) → 기기 파일이 있으면 FileImage, 없으면 NetworkImage.
  ImageProvider provider(String url) {
    final f = localFile(url);
    return f != null ? FileImage(f) : NetworkImage(url);
  }

  File? localFile(String url) {
    if (_dir == null) return null;
    var key = url;
    if (key.startsWith(_base)) key = key.substring(_base.length);
    final i = key.indexOf('?v=');
    final v = i < 0 ? '0' : key.substring(i + 3);
    if (i >= 0) key = key.substring(0, i);
    key = key.replaceFirst(RegExp(r'^/'), '');
    if (_index[key] != v) return null;
    final f = File('${_dir!.path}/$key');
    return f.existsSync() ? f : null;
  }

  Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-pt/0.1');
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }

  /// 아직 받지 않은 그림 수·대략 크기(MB) — 묻는 화면·설정 안내용. 한 장 평균은 2026-12-25 서버 파일을 재서 정했다(장면은 전부, 단어 그림은 150장).
  (int, int) get remaining {
    var cuts = 0, words = 0;
    for (final k in _missing) {
      k.startsWith('scene/') ? cuts++ : words++;
    }
    final kb = cuts * (_large ? 158 : 55) + words * 20;
    return (cuts + words, (kb / 1024).ceil());
  }

  /// 시험용 — 목록·폴더·서버 주소를 바로 넣는다.
  @visibleForTesting
  void setForTest({required Directory dir, required String base, required Map<String, String> wanted, String version = 'test'}) {
    _dir = dir;
    _base = base;
    _index.clear();
    _wanted
      ..clear()
      ..addAll(wanted);
    _wantedVersion = version;
    progress.value = SyncProgress('download', 0, wanted.length, false);
  }
}

/// 그림 주소 → 기기 파일 우선 ImageProvider(모든 Image.network 자리에서 쓴다).
ImageProvider artProvider(String url) => ContentSync.instance.provider(url);
