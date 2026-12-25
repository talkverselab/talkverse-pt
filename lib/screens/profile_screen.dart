import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import 'about_screen.dart';
import 'login_screen.dart';
import 'sync_screen.dart';
import 'ui_lang_select_screen.dart';

import '../core/pane.dart';
import '../core/theme.dart';
import '../widgets/pt_decor.dart';
import '../core/l10n.dart';
import '../widgets/usage_rate_tile.dart';
import '../data/account.dart';
import '../data/purchase.dart';
import '../embed.dart';
import '../services/content_sync.dart';
import '../services/ko_reading.dart';
import '../services/learner_prefs.dart';
import '../data/entitlement.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  /// 회화 진행·동사 기록을 지운다(확인 후). 메모·성과는 그대로.
  Future<void> _resetProgress(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('학습 기록 초기화')),
        content: Text(tr('회화 진행·동사 기록을 모두 지웁니다. 메모와 성과는 유지돼요.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('초기화'), style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    await appDb.delete(appDb.userProgress).go();
    await appDb.delete(appDb.verbProgress).go();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('초기화 완료'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(tr('프로필 · 설정'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle(tr('계정')),
          const SizedBox(height: 8),
          const _AccountSection(),
          const UsageRateTile(),
          const SizedBox(height: 18),
          _SectionTitle(tr('기록')),
          const SizedBox(height: 8),
          _SettingsGroup(items: [
            _SettingItem(icon: Icons.restart_alt, title: tr('학습 기록 초기화'), subtitle: tr('회화·동사 학습 기록 삭제'), onTap: () => _resetProgress(context)),
          ]),
          const SizedBox(height: 18),
          _SectionTitle(tr('학습자 프로필')),
          const SizedBox(height: 8),
          const _LearnerSection(),
          const SizedBox(height: 18),
          _SectionTitle(tr('설정')),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: KoReadingPrefs.show,
            builder: (context, on, _) => _SettingsGroup(items: [
              if (switchLanguage != null)
                _SettingItem(icon: Icons.swap_horiz, title: tr('다른 언어 배우기'), subtitle: tr('Talkverse 의 다른 언어로 이동'), onTap: switchLanguage!),
              _SettingItem(
                  icon: Icons.language,
                  title: tr('화면 언어'),
                  subtitle: '${UiLang.nameOf(UiLang.code)} — ${tr('탭해서 변경')}',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute<void>(builder: (_) => const UiLangSelectScreen()),
                      )),
              _SettingItem(
                  icon: Icons.record_voice_over_outlined,
                  title: tr('한글독음'),
                  subtitle: on ? tr('표시 — 탭하면 숨김') : tr('미표시 — 탭하면 표시'),
                  onTap: () => KoReadingToggleAction.toggle(context)),
              _SettingItem(icon: Icons.public, title: tr('변종'), subtitle: tr('유럽 포르투갈어 (Portugal)')),
            ]),
          ),
          const SizedBox(height: 8),
          // 첫 실행에서 「나중에」를 골랐거나 받다 만 그림을 이어 받는 곳(uk 12-25 23:00)
          ValueListenableBuilder<SyncProgress>(
            valueListenable: ContentSync.instance.progress,
            builder: (context, p, _) {
              final (n, mb) = ContentSync.instance.remaining;
              return _SettingsGroup(items: [
                _SettingItem(
                    icon: Icons.download_outlined,
                    title: tr('그림 내려받기'),
                    subtitle: switch (p.phase) {
                      'done' => tr('그림을 모두 받았어요.'),
                      'download' => trf('그림 {0}장 · 약 {1}MB', [n, mb]),
                      'offline' => tr('목록을 불러오지 못했어요. 인터넷 연결을 확인해 주세요.'),
                      _ => tr('확인 중…'),
                    },
                    onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => const SyncScreen()))),
              ]);
            },
          ),
          const SizedBox(height: 16),
          _SectionTitle(tr('정보')),
          const SizedBox(height: 8),
          _SettingsGroup(items: [
            _SettingItem(icon: Icons.menu_book_outlined, title: tr('앱 소개'), subtitle: tr('절벽구간 — 단어를 나누는 기준'), onTap: () => openPane(context, (_) => const AboutScreen())),
            _SettingItem(icon: Icons.info_outline, title: tr('앱 버전'), subtitle: '0.1.0 · alpha'),
            _SettingItem(icon: Icons.copyright, title: tr('저작권'), subtitle: tr('포르투갈어유니버스 · 2026')),
          ]),
          const SizedBox(height: 20),
          const BandDivider(),
          const SizedBox(height: 12),
          const Center(child: SolMark(size: 28)),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Saber não ocupa lugar',
              style: TextStyle(
                color: AppColors.tintaLight,
                fontSize: 11,
                letterSpacing: 3,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 15,
        color: AppColors.tinta,
        letterSpacing: 2,
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<_SettingItem> items;
  const _SettingsGroup({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cal,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gualda.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      // ListTile 의 바탕·물결은 가장 가까운 Material 에 그려진다 — 색 있는 상자 안에 투명 Material 을 둔다
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              onTap: items[i].onTap,
              leading: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.rojo.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.rojo, width: 0.8),
                ),
                child: Icon(items[i].icon, color: AppColors.rojo, size: 18),
              ),
              title: Text(items[i].title,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tinta)),
              subtitle: Text(items[i].subtitle,
                  style: const TextStyle(color: AppColors.tintaLight, fontSize: 11)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.rojo, size: 18),
            ),
            if (i < items.length - 1)
              Container(height: 0.5, color: AppColors.gualda.withValues(alpha: 0.3)),
          ],
          ],
        ),
      ),
    );
  }
}

class _SettingItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  _SettingItem({required this.icon, required this.title, required this.subtitle, this.onTap});
}

/// Talkverse 계정 칸 — 로그인 전: 로그인 타일 / 로그인 후: 이름·이메일, 로그아웃, 계정 삭제(스토어 심사 요구).
/// 아래에 구매 복원 타일. 한자 앱 me_screen 의 계정 칸을 옮긴 것(2026-11-02).
class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: Account.user,
        builder: (context, u, _) => _box(
          u == null
              ? ListTile(
                  leading: const Icon(Icons.account_circle_outlined, color: AppColors.rojo),
                  title: Text(tr('로그인')),
                  subtitle: Text(tr('Talkverse 계정 하나로 모든 앱에서'), style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => LoginScreen.open(context),
                )
              : Column(children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle, color: AppColors.rojo),
                    title: Text((u['display_name'] as String?) ?? tr('이름 없음')),
                    subtitle: u['email'] == null ? null : Text(u['email'] as String, style: const TextStyle(fontSize: 12)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.tintaLight),
                    title: Text(tr('로그아웃')),
                    onTap: () => Account.signOut(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_remove_outlined, color: AppColors.tintaLight),
                    title: Text(tr('계정 삭제')),
                    onTap: () => _confirmDelete(context),
                  ),
                ]),
        ),
      ),
      const SizedBox(height: 8),
      // 이용권 입구(PAYWALL_SPEC §3) — 이용 중이면 표시만
      ValueListenableBuilder<Map<String, int>>(
        valueListenable: Purchase.owned,
        builder: (context, _, _) => _box(ListTile(
          leading: Icon(Entitlement.premium ? Icons.verified : Icons.workspace_premium_outlined, color: AppColors.rojo),
          title: Text(tr('이용권')),
          subtitle: Text(Entitlement.premium ? tr('이용 중 — 모든 단계가 열려 있어요') : tr('모든 회화, 문법 3번째 문형부터, 언어감각 S6부터'), style: const TextStyle(fontSize: 12)),
          trailing: Entitlement.premium ? null : const Icon(Icons.chevron_right),
          onTap: Entitlement.premium ? null : () => Entitlement.showPaywall(context),
        )),
      ),
      const SizedBox(height: 8),
      _box(ListTile(
        leading: const Icon(Icons.restore, color: AppColors.rojo),
        title: Text(tr('구매 복원')),
        subtitle: ValueListenableBuilder<String?>(
          valueListenable: Purchase.status,
          builder: (_, st, _) => Text(
              switch (st) {
                'pending' => tr('확인 중…'),
                'restored' => tr('복원했습니다'),
                'nothing' => tr('복원할 구매가 없습니다'),
                _ => tr('이전에 산 이용권을 이 기기에서 다시 엽니다'),
              },
              style: const TextStyle(fontSize: 12)),
        ),
        onTap: () => Purchase.restore(),
      )),
    ]);
  }

  Widget _box(Widget child) => Container(
        decoration: BoxDecoration(
          color: AppColors.cal,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gualda),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(type: MaterialType.transparency, child: child),
      );

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('계정을 삭제할까요?')),
        content: Text(tr('Talkverse 계정과 이름·이메일·로그인 정보가 지워지고 모든 기기에서 로그아웃됩니다. 이 기기의 학습 기록은 그대로 남습니다. 되돌릴 수 없습니다. 구독은 계정을 지워도 해지되지 않으니 App Store·Google Play 에서 따로 해지해 주세요.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('삭제'), style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Account.deleteAccount();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('삭제하지 못했습니다. 네트워크를 확인하고 다시 시도해 주세요.'))));
      }
    }
  }
}

/// 학습자 프로필(일본어앱 learner_prefs) — 이름 → 회화 속 「나」, 성별 → 학습자 목소리와 성별판 회화(CLAUDE.md §10).
class _LearnerSection extends StatelessWidget {
  const _LearnerSection();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LearnerPrefs.name,
      builder: (context, name, _) => ValueListenableBuilder<String>(
        valueListenable: LearnerPrefs.gender,
        builder: (context, gender, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.cal,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.gualda),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: Column(children: [
              ListTile(
                leading: const Icon(Icons.badge_outlined, color: AppColors.rojo),
                title: Text(tr('이름'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(name.isNotEmpty ? trf('{0} — 회화 속 「나」로 나와요', [name]) : trf('없음 — 회화에서 「{0}」로 보여요', [LearnerPrefs.defaultName(ko: true)]),
                    style: const TextStyle(fontSize: 11, color: AppColors.tintaLight)),
                trailing: const Icon(Icons.edit_outlined, color: AppColors.rojo, size: 18),
                onTap: () => _editName(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(gender == 'female' ? Icons.face_3 : Icons.face, color: AppColors.rojo),
                title: Text(tr('성별'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(gender == 'female' ? tr('여성 — 탭하면 남성') : tr('남성 — 탭하면 여성'),
                    style: const TextStyle(fontSize: 11, color: AppColors.tintaLight)),
                onTap: () => LearnerPrefs.setGender(gender == 'female' ? 'male' : 'female'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final c = TextEditingController(text: LearnerPrefs.name.value);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('이름')),
        content: TextField(controller: c, autofocus: true, decoration: InputDecoration(hintText: tr('회화에서 불릴 이름'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('저장'))),
        ],
      ),
    );
    if (v != null) await LearnerPrefs.setName(v);
  }
}
