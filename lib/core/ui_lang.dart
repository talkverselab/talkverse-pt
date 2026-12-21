import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../services/script_sync.dart';
import 'embed_env.dart';
import 'prefs.dart';

/// 화면 언어(설명 언어) — 출시 43개국에서 쓰는 말 가운데 고른다(사용자 지시 2026-12-03, vi d0b2495 이식).
/// 처음 켤 때 고르고 프로필에서 바꾼다. 이 앱이 가르치는 포르투갈어는 목록에서 빼고 베트남어를 넣었다.
/// 옛 표시 언어(`app_lang`: en·ja·zh, 옛 수동 사전 l10n_dict.dart)를 고른 사람은 그 언어로 이어 간다. 원문은 한국어이고, 번역 묶음 `i18n/<코드>.json` 이
/// 「한국어 문장 → 그 언어 문장」 표다. 묶음은 서버 원고(ScriptSync)로도 받아 빌드 없이 고칠 수 있다.
/// 묶음에 없는 문장은 한국어 그대로 나온다.
/// + 사용자 12-13 추가 8개(간체 중국어·러시아어·튀르키예어·폴란드어·헝가리어·그리스어·아랍어·페르시아어, 한국어앱과 같은 목록) = 29개.
class UiLang {
  UiLang._();

  /// (코드, 그 언어로 쓴 이름, 한국어 이름)
  static const langs = <(String, String, String)>[
    ('ko', '한국어', '한국어'),
    ('en', 'English', '영어'),
    ('ja', '日本語', '일본어'),
    ('zh-Hant', '繁體中文', '중국어 번체'),
    ('th', 'ไทย', '태국어'),
    ('id', 'Bahasa Indonesia', '인도네시아어'),
    ('ms', 'Bahasa Melayu', '말레이어'),
    ('fil', 'Filipino', '필리핀어'),
    ('my', 'မြန်မာ', '미얀마어'),
    ('km', 'ខ្មែរ', '크메르어'),
    ('lo', 'ລາວ', '라오어'),
    ('hi', 'हिन्दी', '힌디어'),
    ('uz', 'Oʻzbekcha', '우즈베크어'),
    ('kk', 'Қазақша', '카자흐어'),
    ('mn', 'Монгол', '몽골어'),
    ('es', 'Español', '스페인어'),
    ('de', 'Deutsch', '독일어'),
    ('fr', 'Français', '프랑스어'),
    ('it', 'Italiano', '이탈리아어'),
    ('nl', 'Nederlands', '네덜란드어'),
    ('vi', 'Tiếng Việt', '베트남어'),
    ('zh-Hans', '简体中文', '중국어 간체'),
    ('ru', 'Русский', '러시아어'),
    ('tr', 'Türkçe', '튀르키예어'),
    ('pl', 'Polski', '폴란드어'),
    ('hu', 'Magyar', '헝가리어'),
    ('el', 'Ελληνικά', '그리스어'),
    ('ar', 'العربية', '아랍어'),
    ('fa', 'فارسی', '페르시아어'),
  ];

  /// 오른쪽에서 왼쪽으로 쓰는 말(아랍어·페르시아어) — 앱 틀(MaterialApp.builder)이 화면 전체를 RTL 로 그린다.
  static bool isRtl(String c) => c == 'ar' || c == 'fa';
  static bool get rtl => isRtl(code);

  static String code = 'ko';
  static bool chosen = false;

  /// 바뀌면 앱 전체를 다시 그린다(main.dart 가 듣는다).
  static final ValueNotifier<String> notifier = ValueNotifier<String>('ko');

  /// 학습 자료 뜻풀이 묶음을 새로 받으면 올라간다 — 이미 떠 있는 홈 카드가 듣고 다시 그린다(앱 전체는 다시 그리지 않음).
  static final ValueNotifier<int> packRev = ValueNotifier<int>(0);

  static const _key = 'ui_lang'; // Prefs 가 `pt_` 를 붙인다
  static const _oldKey = 'app_lang'; // 옛 표시 언어(ko·en·ja·zh)
  static Map<String, String> _s = const {};
  static List<(RegExp, String)> _t = const [];
  static final Map<String, String> _memo = {};
  static Map<String, String> _c = const {}; // 화면 문구와 한국어가 겹치는 낱말 뜻(「나」= Me / I, 「보통」= Normal / usually)
  static final _hangul = RegExp('[가-힣]');
  static final _lead = RegExp(r'^([^\p{L}\p{N}]+)(\p{L}[\s\S]*)$', unicode: true);

  static String nameOf(String c) => langs.firstWhere((l) => l.$1 == c, orElse: () => langs.first).$2;

  static Future<void> init() async {
    final p = await Prefs.getInstance();
    var c = p.getString(_key);
    if (c == null) {
      // 옛 표시 언어를 이어받는다(한 번만): 옛 「中文」은 간체였다 → 간체(12-13 간체가 생김)
      final old = p.getString(_oldKey);
      if (old != null && old != 'ko') {
        c = old == 'zh' ? 'zh-Hans' : old;
        await p.setString(_key, c);
      }
    }
    if (c == 'zh') c = 'zh-Hans'; // 옛 간체 값 → 간체
    chosen = c != null;
    if (c != null && langs.any((l) => l.$1 == c)) {
      code = c;
      await _load();
    }
    notifier.value = code;
  }

  /// 기기 언어에서 짐작한 첫 제안.
  static String guess() {
    final l = PlatformDispatcher.instance.locale;
    // 중국어: 간체(글자 표시 Hans, 또는 본토·싱가포르·말레이시아) / 번체(대만·홍콩·마카오)
    if (l.languageCode == 'zh') {
      return (l.scriptCode == 'Hans' || (l.scriptCode == null && const {'CN', 'SG', 'MY'}.contains(l.countryCode))) ? 'zh-Hans' : 'zh-Hant';
    }
    if (l.languageCode == 'tl') return 'fil';
    return langs.any((x) => x.$1 == l.languageCode) ? l.languageCode : 'en';
  }

  static Future<void> set(String c) async {
    code = c;
    chosen = true;
    final p = await Prefs.getInstance();
    await p.setString(_key, c);
    await _load();
    notifier.value = c;
  }

  static Future<void> _load() => _load0();

  static Future<void> _load0({bool fetch = true}) async {
    _memo.clear();
    _s = const {};
    _t = const [];
    _c = const {};
    if (code == 'ko') return;
    final s = <String, String>{};
    final t = <(RegExp, String)>[];
    final c = <String, String>{};
    // 화면 문구 묶음(앱 안 + 서버 원고) → 학습 자료 뜻풀이 묶음(기기에 받아 둔 것, 고른 언어 것만)
    final texts = <String>[];
    try {
      texts.add(await ScriptSync.instance.load('i18n/$code.json'));
    } catch (_) {}
    try {
      final f = await _contentFile(code);
      if (f.existsSync()) texts.add(await f.readAsString());
    } catch (_) {}
    for (final text in texts) {
      try {
        final j = json.decode(text) as Map<String, dynamic>;
        (j['s'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
          if (v is String && v.isNotEmpty) s[k] = v;
        });
        (j['c'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
          if (v is String && v.isNotEmpty) c[k] = v;
        });
        for (final e in (j['t'] as List? ?? const [])) {
          final ko = e[0] as String, tr = e[1] as String;
          if (tr.isEmpty) continue;
          // 「{0}편 남음」 → ^(.+?)편 남음$
          final parts = ko.split(RegExp(r'\{\d+\}'));
          final order = RegExp(r'\{(\d+)\}').allMatches(ko).map((m) => m[1]!).toList();
          final re = RegExp('^${parts.map(RegExp.escape).join('(.+?)')}\$', dotAll: true);
          var out = tr;
          for (var i = 0; i < order.length; i++) {
            out = out.replaceAll('{${order[i]}}', '\u0001$i\u0002');
          }
          t.add((re, out));
        }
      } catch (_) {/* 묶음이 없으면 한국어 그대로 */}
    }
    _s = s;
    _t = t;
    _c = c;
    if (fetch) _fetchContent(code).ignore();
  }

  /// 학습 자료 뜻풀이 묶음 — 언어마다 크므로 고른 언어 것만, 서버 자리
  /// `script/pt/i18n_content/<코드>.json` 에서 받는다. 서버 파일이 바뀌면(ETag) 다시 받아 다음 화면부터 쓴다.
  /// 올리기 = tools/i18n/pack_content.py --upload.
  static Future<File> _contentFile(String c) async => File('${await dataDir()}/i18n_content_$c.json');

  static Future<void> _fetchContent(String c) async {
    try {
      final p = await Prefs.getInstance();
      final tagKey = 'i18n_content_etag_$c';
      final f = await _contentFile(c);
      final r = await http.get(
        Uri.parse('${ScriptSync.root}/i18n_content/$c.json'),
        headers: {if (f.existsSync() && p.getString(tagKey) != null) 'If-None-Match': p.getString(tagKey)!},
      ).timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) return;
      json.decode(utf8.decode(r.bodyBytes)); // 깨진 것은 쓰지 않는다
      await f.writeAsBytes(r.bodyBytes, flush: true);
      final tag = r.headers['etag'];
      if (tag != null) await p.setString(tagKey, tag);
      if (c == code) {
        await _load0(fetch: false);
        packRev.value++;
      }
    } catch (_) {/* 없거나 끊기면 다음에 */}
  }

  /// 낱말 뜻(학습 자료)을 고른 화면 언어로 — 같은 한국어가 화면 문구에도 있으면 학습 자료 쪽 번역을 쓴다(「나」= I, 화면 문구는 Me).
  static String trWord(String ko) => code == 'ko' ? ko : (_c[ko] ?? tr(ko));

  /// 한국어 문장을 고른 화면 언어로. 표에 없으면 그대로.
  static String tr(String ko) {
    if (code == 'ko' || ko.isEmpty || !_hangul.hasMatch(ko)) return ko;
    final hit = _s[ko];
    if (hit != null) return hit;
    final m = _memo[ko];
    if (m != null) return m;
    var out = ko;
    final trimmed = ko.trim();
    final h2 = trimmed.length != ko.length ? _s[trimmed] : null;
    if (h2 != null) {
      out = ko.replaceFirst(trimmed, h2);
    } else {
      for (final (re, tpl) in _t) {
        final mm = re.firstMatch(ko);
        if (mm == null) continue;
        out = tpl.replaceAllMapped(RegExp('\u0001(\\d+)\u0002'), (x) => tr(mm.group(int.parse(x[1]!) + 1) ?? ''));
        break;
      }
      // 「💡 pesado = 무거운」「☕ 카페에서」처럼 앞에 그림 글자·기호가 붙은 내용 — 앞을 떼고 뒤만 옮긴다
      if (identical(out, ko)) {
        final pm = _lead.firstMatch(trimmed);
        if (pm != null) {
          final rest = tr(pm[2]!);
          if (rest != pm[2]) out = ko.replaceFirst(trimmed, '${pm[1]}$rest');
        }
      }
    }
    if (_memo.length > 4000) _memo.clear();
    return _memo[ko] = out;
  }
}

/// 「A → B」 사이 화살표 — 오른쪽에서 왼쪽으로 쓰는 화면(아랍어·페르시아어)에서는 차례가 거꾸로 그려지므로 ←(12-13).
String get arrowFwd => UiLang.rtl ? '←' : '→';

extension UiLangString on String {
  /// 화면 언어로 옮긴 문장.
  String get tr => UiLang.tr(this);
}
