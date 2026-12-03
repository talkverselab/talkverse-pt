import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/access.dart';
import '../services/dialogue_service.dart';
import 'dialogue_screen.dart';
import '../core/pane.dart';

/// 정규과정의 회화 단계(L1~L4) — 편 파일의 `cliff` 로 묶는다(vi af2e4ad·18931a6, 사용자 pt 창 12-03 「지금 vi 대로」).
/// 레벨의 뜻(사용자 확정 문구, NOTICES 12-02). 단계에는 자물쇠를 달지 않고 편마다 표시한다(무료 편이 단계마다 있음).
class DialogueLevel {
  final String code; // L1~L4
  final String emoji;
  final String title;
  final String sub;
  const DialogueLevel(this.code, this.emoji, this.title, this.sub);

  static const all = [
    DialogueLevel('L1', '💬', 'L1 · 챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)'),
    DialogueLevel('L2', '💘', 'L2 · 친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)'),
    DialogueLevel('L3', '☕', 'L3 · 일상 회화 가능', '장면 회화'),
    DialogueLevel('L4', '🧭', 'L4 · 원하는 분야의 이야기 가능', '주제별 회화'),
  ];
}

class DialogueLevelScreen extends StatefulWidget {
  final DialogueLevel level;
  const DialogueLevelScreen({super.key, required this.level});
  @override
  State<DialogueLevelScreen> createState() => _DialogueLevelScreenState();
}

class _DialogueLevelScreenState extends State<DialogueLevelScreen> {
  @override
  void initState() {
    super.initState();
    DialogueService.instance.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    DialogueService.instance.revision.addListener(_re);
  }

  void _re() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    DialogueService.instance.revision.removeListener(_re);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lv = widget.level;
    final list = DialogueService.instance.all.where((d) => d.cliff == lv.code).toList()
      ..sort((a, b) => (Access.dialogueFree(a) ? 0 : 1).compareTo(Access.dialogueFree(b) ? 0 : 1)); // 무료 편을 위로
    // 주제(island)별로 묶어 보여 준다(L4 = 다섯 주제)
    final islands = <String, List<Dialogue>>{};
    for (final d in list) {
      islands.putIfAbsent(d.island, () => []).add(d);
    }
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr(lv.title), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15))),
      body: list.isEmpty
          ? Center(child: Text(tr('이 단계 회화는 준비 중입니다'), style: const TextStyle(color: AppColors.muted)))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
              children: [
                Text(trf('{0} · {1}편', [tr(lv.sub), list.length]), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                for (final e in islands.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 16, 2, 6),
                    child: Text('${DialogueService.islandEmoji[e.key] ?? ''} ${tr(DialogueService.islandKo[e.key] ?? e.key)}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  ),
                  for (final d in e.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            key: ValueKey('level-ep-${d.id}'),
                            onTap: () => openPane(context, (_) => DialogueScreen(dialogue: d)),
                            leading: Text(d.emoji, style: const TextStyle(fontSize: 24)),
                            title: Text(d.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                            subtitle: Text(d.scene, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.3)),
                            trailing: Access.dialogueOpen(d) ? Text(trf('{0}턴', [d.turns.length]), style: const TextStyle(fontSize: 11, color: AppColors.muted)) : const LockIcon(),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
