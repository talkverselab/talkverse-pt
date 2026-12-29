import 'package:flutter/material.dart';

import '../services/curriculum_service.dart';
import '../services/dialogue_service.dart';
import 'entitlement.dart';

/// 무료/유료 범위(~/talkverse/PAYWALL_SPEC.md, 2026-11-23 uk 의 정함 — 사용자 「1 2 모두 진행」).
/// 무료 = 커리큘럼 1단계 · L0 자주 쓰는 문장 전부 · 회화는 편 파일의 free 편(L1 절반 · L2~L4 다섯 편씩, 12-03) · 옛 이야기 L1 · 글자/발음/단어 기본 · 문법 1~2스텝 · 언어감각 S1~S5.
/// 그 밖은 이용권(lang_pt_* 또는 all_*). 한도는 서버 커리큘럼 JSON(단계 free · freeSteps · freeSenseLevels)이 정하고, 없으면 위 기본.
/// 잠긴 곳은 숨기지 않고 자물쇠 → 결제 화면(애플 3.1.1·2.1).
class Access {
  Access._();

  static const freeRegions = {'R0', 'R1', 'L1'};

  static bool get premium => Entitlement.premium;

  /// 12-03(vi 기준, 사용자 pt 창 「지금 vi 대로」): 편 파일의 `free` 가 붙은 편만 무료 — L1 절반 · L2·L3·L4 다섯 편씩.
  /// 옛 이야기 묶음(L1.json, region 'L1')은 그대로 무료.
  static bool dialogueFree(Dialogue d) => d.free || d.region == 'L1';
  static bool dialogueOpen(Dialogue d) => premium || dialogueFree(d);

  /// 회화 첫 화면 카드(첫 대사와 그림이 보인다)에 올릴 편 — 마지막으로 연 편, 그 편이 잠겼으면 열려 있는 첫 편(12-29).
  /// 잠긴 편도 눌러 보면 「마지막으로 연 편」이 되어 첫 대사가 이용권 없이 보였다.
  static Dialogue? cardDialogue(List<Dialogue> all, String? lastId) {
    final open = all.where(dialogueOpen);
    return open.where((d) => d.id == lastId).firstOrNull ?? open.firstOrNull;
  }

  /// 커리큘럼 단계(또는 옛 R 레벨) 키.
  static bool stageFree(String key) => CurriculumService.instance.stageFree(key);
  static bool stageOpen(String key) => premium || stageFree(key);

  /// 문법 스텝 번호(1부터).
  static bool grammarStepOpen(int step) => premium || step <= CurriculumService.instance.freeSteps;

  /// 언어감각 급 순번(1부터).
  static bool senseLevelOpen(int level) => premium || level <= CurriculumService.instance.freeSenseLevels;

  /// 잠겨 있으면 결제 화면을 띄우고, 닫은 뒤 열렸는지 돌려준다.
  static Future<bool> unlock(BuildContext context, bool open) async {
    if (open) return true;
    await Entitlement.showPaywall(context);
    return premium;
  }
}

/// 잠긴 항목 옆 자물쇠.
class LockIcon extends StatelessWidget {
  final double size;
  const LockIcon({super.key, this.size = 18});
  @override
  Widget build(BuildContext context) => Icon(Icons.lock_outline, size: size, color: const Color(0xFF8A94A6));
}
