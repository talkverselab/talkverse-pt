import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../services/usage.dart';
import '../core/platform.dart';
import '../data/account.dart';
import '../data/purchase.dart';
import '../core/theme.dart';
import '../widgets/legal_links.dart';
import 'custom_script_screen.dart' show kCustomScriptLive;
import 'login_screen.dart';

const _line = Color(0xFFD5DBE3);

/// 이용권 시트 — 상품 고르기 + 인앱 결제(가격표 ~/talkverse/PRICING.md, 2026-11-09 확정; 일본어앱 paywall 구조).
/// 스토어 규정: 가격·기간·자동 갱신·해지 방법을 구매 버튼 가까이, 평생은 「서비스 운영 기간 동안」, 구매 복원, 미리 선택된 상품 없음,
/// 약관·개인정보처리방침 링크. 앱 안에서 사이트 가격을 안내·유도하지 않는다.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Future<void> show(BuildContext context) {
    Purchase.status.value = null;
    if (Purchase.productsState.value != 'ok') Purchase.loadProducts(); // 못 받았거나 아직 시작 안 했으면(받는 중이면 그대로)
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.cal,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const PaywallScreen(),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String? _sel; // 미리 고르지 않는다

  String _title(Plan p) => switch ((p.bundle, p.months)) {
        (false, 1) => tr('1개월'),
        (false, 3) => tr('3개월'),
        (false, 12) => tr('1년'),
        (false, _) => tr('평생 이용권(서비스 운영 기간 동안)'),
        (true, 12) => tr('종합 패키지 1년 — 모든 언어'),
        (true, _) => tr('종합 패키지 평생 — 모든 언어(서비스 운영 기간 동안)'),
      };

  String _terms(Plan p) => p.lifetime ? tr('한 번 결제 · 자동 갱신 없음') : trf('{0}마다 자동 갱신 · 언제든 해지', [tr(p.months == 1 ? '1개월' : p.months == 3 ? '3개월' : '1년')]);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
        valueListenable: Purchase.status,
        builder: (c, st, _) {
          if (st == 'done' || st == 'restored') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.canPop(c)) Navigator.pop(c);
            });
          }
          final busy = st == 'pending';
          return ListenableBuilder(
            listenable: Listenable.merge([Purchase.products, Purchase.productsState]),
            builder: (c, _) {
              final sel = _sel == null ? null : Purchase.plan(_sel!);
              final selPrice = sel == null ? null : Purchase.price(sel.id);
              final ps = Purchase.productsState.value;
              final langPlans = [for (final x in Purchase.plans) if (!x.bundle && Purchase.price(x.id) != null) x];
              final bundlePlans = [for (final x in Purchase.plans) if (x.bundle && Purchase.price(x.id) != null) x];
              if (ps != 'ok' || (langPlans.isEmpty && bundlePlans.isEmpty)) return _storeState(c, ps == 'ok' ? 'fail' : ps);
              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomInset(context)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ..._head(),
                    const SizedBox(height: 10),
                    // 상품이 없는 묶음은 제목도 그리지 않는다(외부 리뷰 12-13)
                    if (langPlans.isNotEmpty) ...[
                      Text(tr('포르투갈어유니버스 이용권'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
                      const SizedBox(height: 6),
                      for (final p in langPlans) _planTile(p, busy),
                      const SizedBox(height: 8),
                    ],
                    if (bundlePlans.isNotEmpty) ...[
                      Text(tr('종합 패키지 — Talkverse 모든 언어 앱'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
                      const SizedBox(height: 6),
                      for (final p in bundlePlans) _planTile(p, busy),
                    ],
                    const SizedBox(height: 10),
                    if (st == 'error') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('결제를 마치지 못했습니다. 다시 시도해 주세요.'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
                    if (st == 'nothing') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('복원할 구매가 없습니다.'), style: const TextStyle(color: AppColors.tintaLight, fontWeight: FontWeight.w700))),
                    if (sel != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          sel.lifetime
                              ? trf('{0} · {1} · 한 번 결제, 자동 갱신 없음', [_title(sel), selPrice ?? ''])
                              : trf('{0} · {1} · 기간이 끝나면 같은 가격으로 자동 갱신됩니다. 갱신 24시간 전까지 해지하면 다음 결제가 되지 않습니다.', [_title(sel), selPrice ?? '']),
                          style: const TextStyle(fontSize: 12, color: AppColors.tinta, height: 1.45, fontWeight: FontWeight.w600),
                        ),
                      ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.rojo, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900), shape: const StadiumBorder()),
                      onPressed: busy || sel == null || selPrice == null ? null : () => Purchase.buy(sel.id),
                      child: busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(sel == null ? tr('이용권을 골라 주세요') : selPrice == null ? tr('스토어에 연결하는 중…') : '${tr('구매')} · $selPrice'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isIOS ? trf('구독 해지: 설정 → 내 이름(Apple ID) → 구독 → {0} → 구독 취소', [tr('포르투갈어유니버스')]) : trf('구독 해지: Google Play → 프로필 → 결제 및 정기 결제 → 정기 결제 → {0} → 해지', [tr('포르투갈어유니버스')]),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.tintaLight, height: 1.4),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: _line), minimumSize: const Size.fromHeight(44)),
                      onPressed: busy ? null : () => Purchase.restore(),
                      child: Text(tr('이전 구매 복원'), style: const TextStyle(color: AppColors.tinta, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 6),
                    ValueListenableBuilder(
                      valueListenable: Account.user,
                      builder: (c, u, _) => u == null
                          ? TextButton(onPressed: () => LoginScreen.open(context), child: Text(tr('로그인하면 다른 기기에서도 이용권이 열립니다 (선택)'), style: const TextStyle(fontSize: 12.5, color: AppColors.rojo)))
                          : Text(tr('로그인됨 — 구매는 Talkverse 계정에 기록되어 다른 기기에서도 열립니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.tintaLight)),
                    ),
                    Text(
                      '${isIOS ? tr('결제는 App Store 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.') : tr('결제는 Google Play 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.')} ${Usage.storeRefundLine}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: AppColors.tintaLight, height: 1.4),
                    ),
                    const LegalLinks(),
                  ]),
                ),
              );
            },
          );
        },
      );

  /// 창 머리 — 이름·제목·혜택(무료 범위 포함). 상품을 못 불러와도 늘 보인다.
  List<Widget> _head() => [
        // 닫기(X) — 끌어내리지 않아도 닫힌다(외부 리뷰 12-13)
        Row(children: [
          Expanded(child: Text(tr('포르투갈어유니버스'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.rojo))),
          IconButton(
            key: const ValueKey('paywall-close'),
            tooltip: tr('닫기'),
            icon: const Icon(Icons.close, color: AppColors.tintaLight),
            onPressed: () => Navigator.maybePop(context),
          ),
        ]),
        Text(tr('이용권 선택'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.tinta)),
        const SizedBox(height: 10),
        // 혜택 = PAYWALL_SPEC §2 유료 목록(맞춤 회화는 켜졌을 때만)
        _row(Icons.check_circle, tr('모든 회화 열기')),
        _row(Icons.lock_open, tr('무료로 볼 수 있는 것: 회화 1단계의 절반, 2~4단계는 다섯 편씩')),
        _row(Icons.check_circle, tr('문법 강의 3강부터 · 언어감각 6단계(S6)부터')),
        if (kCustomScriptLive) _row(Icons.check_circle, tr('AI 맞춤 회화 만들기')),
        _row(Icons.check_circle, tr('로그인하면 다른 기기에서도')),
      ];

  /// 상품을 불러오는 중·실패 — 끝없이 돌지 않게(불러오기는 12초 제한) 실패면 「잠시 뒤 다시 시도」와 닫기.
  Widget _storeState(BuildContext c, String ps) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset(c)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(alignment: Alignment.centerLeft, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _head())),
            const SizedBox(height: 12),
            if (ps == 'loading') ...[
              const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
              Text(tr('스토어에 연결하는 중…'), style: const TextStyle(color: AppColors.tintaLight)),
            ] else ...[
              const Icon(Icons.cloud_off, size: 36, color: AppColors.tintaLight),
              const SizedBox(height: 10),
              Text(tr('이용권 정보를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.tinta)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c), child: Text(tr('닫기')))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: Purchase.loadProducts, child: Text(tr('다시 시도')))),
              ]),
              const SizedBox(height: 6),
            ],
            ValueListenableBuilder<String?>(
              valueListenable: Purchase.status,
              builder: (_, st, _) => switch (st) {
                'nothing' => Padding(padding: const EdgeInsets.only(top: 8), child: Text(tr('복원할 구매가 없습니다.'), style: const TextStyle(color: AppColors.tintaLight, fontWeight: FontWeight.w700))),
                'error' => Padding(padding: const EdgeInsets.only(top: 8), child: Text(tr('복원하지 못했습니다. 잠시 뒤 다시 시도해 주세요.'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
                _ => const SizedBox.shrink(),
              },
            ),
            // 스토어에서 상품을 못 불러와도(연결 중 포함) 복원·해지 경로·결제 안내·약관은 늘 보인다(uk 12-08, 애플 3.1.2)
            const SizedBox(height: 10),
            OutlinedButton(
              style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: _line), minimumSize: const Size.fromHeight(44)),
              onPressed: () => Purchase.restore(),
              child: Text(tr('이전 구매 복원'), style: const TextStyle(color: AppColors.tinta, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            Text(
              isIOS ? trf('구독 해지: 설정 → 내 이름(Apple ID) → 구독 → {0} → 구독 취소', [tr('포르투갈어유니버스')]) : trf('구독 해지: Google Play → 프로필 → 결제 및 정기 결제 → 정기 결제 → {0} → 해지', [tr('포르투갈어유니버스')]),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: AppColors.tintaLight, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              '${isIOS ? tr('결제는 App Store 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.') : tr('결제는 Google Play 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.')} ${Usage.storeRefundLine}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.tintaLight, height: 1.4),
            ),
            const LegalLinks(),
          ]),
        ),
      );

  Widget _planTile(Plan p, bool busy) {
    final on = _sel == p.id;
    final price = Purchase.price(p.id);
    if (price == null) return const SizedBox.shrink(); // 스토어에서 못 받은 상품은 보이지 않는다(가격은 스토어 값만)
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: on,
        button: true,
        label: '${_title(p)} $price ${_terms(p)}',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: busy ? null : () => setState(() => _sel = p.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(color: on ? AppColors.rojo.withValues(alpha: 0.08) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? AppColors.rojo : _line, width: on ? 2 : 1)),
            child: Row(children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 20, color: on ? AppColors.rojo : AppColors.tintaLight),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_title(p), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.tinta)),
                  Text(_terms(p), style: const TextStyle(fontSize: 11.5, color: AppColors.tintaLight)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.tinta)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: AppColors.rojo),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.35, color: AppColors.tinta, fontWeight: FontWeight.w600))),
        ]),
      );
}
