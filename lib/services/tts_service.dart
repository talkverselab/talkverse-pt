import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/l10n.dart';
import '../core/platform.dart';

/// flutter_tts 기반 — 시스템 pt-PT voice 사용.
///
/// 화자별 음성: 기기에 남/여 pt 보이스가 있으면 voice 전환,
/// 없으면 피치(남 0.72 / 여 1.12)로 구분한다.
class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  static const String locale = 'pt-PT';

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  String? _speaking;

  Map<String, String>? _maleVoice;
  Map<String, String>? _femaleVoice;
  bool _voicesScanned = false;
  bool _anyPtPt = false; // 기기에 유럽 포르투갈어 목소리가 하나라도 있는가
  bool _warned = false;

  /// 앱 틀(MaterialApp.scaffoldMessengerKey) — 목소리가 없을 때 아래 알림을 띄우는 데 쓴다.
  static final messenger = GlobalKey<ScaffoldMessengerState>();

  Future<void> _ensureInit() async {
    if (_initialized) return;
    if (isIOS) {
      // 무음 스위치가 켜져 있어도 재생되게, 다른 앱 소리는 잠시 줄이게
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        ],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
    await _tts.setLanguage(locale);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true); // 재생 패널이 턴을 순서대로 읽을 수 있게 speak 가 끝날 때까지 기다린다(일본어앱과 같게)
    _tts.setCompletionHandler(() => _speaking = null);
    _tts.setCancelHandler(() => _speaking = null);
    _tts.setErrorHandler((msg) => _speaking = null);
    _initialized = true;
  }

  /// pt 보이스 중 이름에 male/female 힌트가 있는 것을 1회 스캔.
  Future<void> _scanVoices() async {
    if (_voicesScanned) return;
    _voicesScanned = true;
    try {
      final voices = await _tts.getVoices;
      if (voices is! List) return;
      for (final v in voices) {
        if (v is! Map) continue;
        final name = (v['name'] ?? '').toString();
        final vLocale = (v['locale'] ?? '').toString();
        // 유럽판만 — pt-BR 목소리가 먼저 잡히지 않게(안드로이드 pt_PT, iOS pt-PT)
        final loc = vLocale.toLowerCase().replaceAll('_', '-');
        if (!loc.startsWith('pt-pt') && !name.toLowerCase().startsWith('pt-pt')) continue;
        _anyPtPt = true;
        final lower = name.toLowerCase();
        final voice = {'name': name, 'locale': vLocale};
        // 안드로이드는 이름에 male/female 이 들어 있고, iOS 는 gender 필드로 준다.
        final gender = (v['gender'] ?? '').toString().toLowerCase();
        // 구글 TTS pt-PT 목소리는 이름에 성별이 없다 — 알려진 코드(jfb·sfs 여, jmn·pmj 남)로 가른다
        final isFemale = gender == 'female' || lower.contains('female') || lower.contains('-jfb') || lower.contains('-sfs');
        final isMale = gender == 'male' ||
            (lower.contains('male') && !lower.contains('female')) || lower.contains('-jmn') || lower.contains('-pmj');
        if (_maleVoice == null && isMale) _maleVoice = voice;
        if (_femaleVoice == null && isFemale) _femaleVoice = voice;
      }
    } catch (_) {
      // 보이스 목록 실패 시 피치 폴백만 사용
    }
  }

  /// 유럽 포르투갈어(pt-PT) 목소리가 없으면 — 브라질 목소리나 기기 기본 목소리로 읽힐 수 있다 — 한 번만 설치 안내(외부 리뷰 12-13).
  Future<void> _warnNoVoice() async {
    if (_warned) return;
    _warned = true;
    var available = false;
    try {
      available = (await _tts.isLanguageAvailable(locale)) == true;
    } catch (_) {}
    if (available) return; // 목록에는 안 보여도 엔진이 pt-PT 를 읽을 수 있다
    messenger.currentState?.showSnackBar(SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(tr(isIOS
          ? '이 기기에 포르투갈어(포르투갈) 음성이 없어요. 설정 → 손쉬운 사용 → 읽기 및 말하기 → 음성에서 포르투갈어(포르투갈)를 내려받아 주세요.'
          : '이 기기에 포르투갈어(포르투갈) 음성이 없어요. 설정 → 텍스트 음성 변환 출력 → 음성 데이터 설치에서 포르투갈어(포르투갈)를 내려받아 주세요.')),
    ));
  }

  bool isSpeaking(String text) => _speaking == text;

  Future<void> speak(String text) => _speakWith(text, null, 1.0);

  /// 화자 성별에 맞춰 읽기. gender: 'male' | 'female'
  /// rate: 말 속도(기본 0.45) — 회화 재생 패널의 속도 칩이 바꾼다.
  Future<void> speakAs(String text, {required String gender, double? rate}) async {
    await _scanVoices();
    final male = gender == 'male';
    final voice = male ? _maleVoice : _femaleVoice;
    final pitch = voice != null ? 1.0 : (male ? 0.72 : 1.12);
    await _speakWith(text, voice, pitch, rate: rate);
  }

  Future<void> _speakWith(
      String text, Map<String, String>? voice, double pitch, {double? rate}) async {
    await _ensureInit();
    await _scanVoices();
    if (!_anyPtPt) await _warnNoVoice();
    await _tts.stop();
    await _tts.setSpeechRate(rate ?? 0.45);
    if (voice != null) {
      await _tts.setVoice(voice);
    } else {
      await _tts.setLanguage(locale);
    }
    await _tts.setPitch(pitch);
    _speaking = text;
    await _tts.speak(text);
  }

  Future<void> stop() async {
    await _tts.stop();
    _speaking = null;
  }
}
