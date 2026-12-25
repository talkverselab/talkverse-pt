import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/prefs.dart';

import '../core/platform.dart';
import 'account.dart';

/// 판매 상품 하나 — 가격은 스토어가 정하고 앱은 스토어 값만 보인다(PAYWALL_SPEC §3, 11-23).
/// 가격·상품 ID 규칙 = Talkverse 공통(2026-11-09 사용자 최종 확정, ~/talkverse/PRICING.md 앱 정가/할인가): 언어 1개 `lang_<코드>_1m`·`_3m`·`_1y`(자동 갱신 구독)·`_life`(비소모성),
/// 종합 패키지(모든 언어) `all_1y`·`all_life`. 앱 안에서는 사이트 가격을 안내·유도하지 않는다(스토어 규정).
class Plan {
  final String id;
  final int months; // 0 = 평생
  final bool bundle;
  const Plan(this.id, this.months, {this.bundle = false});
  bool get lifetime => months == 0;
}

/// 앱 안 결제 — Talkverse 공용 클라이언트(한자앱 방식). 결제는 스토어(iOS StoreKit 2 · Android Play Billing),
/// 이용권 기록은 Talkverse ID(auth.talkverse.uk POST /me/purchases).
/// - 로그인 없이도 사고 복원할 수 있다(스토어가 기억 → 이 기기에 저장).
/// - 로그인돼 있으면 서버가 스토어에 확인해 계정 이용권으로 기록 → 다른 기기·다른 플랫폼에서도 열림. 로그인 전에 산 것은 로그인할 때 서버로 보낸다.
/// - 구독은 기기에 「구매 시각 + 기간 + 3일」까지만 열어 둔다. 자동 갱신되면 스토어가 새 거래를 보내 기한이 늘어난다(해지하면 그 기한에 닫힘).
///   기간의 최종 판단은 서버(계정 이용권)가 한다.
class Purchase {
  Purchase._();

  static String lang = 'pt';
  static List<Plan> plans = const [];
  /// 상품 ID → 만료 시각(ms, 평생이면 0)
  static final owned = ValueNotifier<Map<String, int>>(const {});
  static final products = ValueNotifier<Map<String, ProductDetails>>(const {});
  /// 상품 불러오기 상태: 'loading' · 'ok' · 'fail'(스토어 연결 실패·상품 없음 — 결제 화면이 「잠시 뒤 다시 시도」).
  static final productsState = ValueNotifier<String>('loading');
  /// 기기 저장 키(PAYWALL_SPEC §4): 이 언어 `<언어>_entitlement_v1`(Prefs 가 pt_ 를 붙임), 종합은 22개 언어 공통 `all_entitlement_v1`(접두 없음).
  static const _entKey = 'entitlement_v1';
  static const _allKey = 'all_entitlement_v1';
  static bool _silent = false;
  /// 구매 진행 상태 알림(화면이 듣고 안내): null = 없음, 'pending' · 'error' · 'done' · 'restored' · 'nothing'
  static final status = ValueNotifier<String?>(null);
  static StreamSubscription<List<PurchaseDetails>>? _sub;

  /// 통합 앱 연결(2026-11-09): false 면 이 패키지가 스토어 구매 스트림을 직접 듣지 않는다 —
  /// 통합 앱의 공용 결제가 스트림 하나를 듣고 [onPurchaseUpdates] 로 넘기며, completePurchase 도 통합 앱이 한다.
  /// 단독 앱은 true(예전과 같음). `embedInit()` 이 통합 앱이면 false 로 둔다.
  static bool ownStream = true;
  static bool _restoring = false, _restoredAny = false;
  /// 옛 평생 상품 ID(2026-11-02 첫 판) — 복원·영수증에 오면 `lang_<코드>_life` 로 친다.
  static const _legacy = {'lang_pt': 'lang_pt_life', 'com.talkverse.portugueseUniverse.lifetime': 'lang_pt_life'};

  static Plan? plan(String id) => plans.where((p) => p.id == id).firstOrNull;

  /// 이 언어를 열 수 있는가 — 언어 상품(lang_<코드>_*) 또는 종합(all_*) 중 기한이 남은 것이 있으면.
  static bool owns(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) => (e.key.startsWith('lang_${code}_') || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  static Future<void> configure(String code, List<Plan> list) async {
    lang = code;
    plans = list;
    final p = await Prefs.getInstance();
    final raw = p.getString('iap_owned2');
    final m = <String, int>{if (raw != null) ...(jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()))};
    if ((p.getStringList('iap_owned') ?? const []).contains(code)) m['lang_${code}_life'] = 0; // 옛 저장 방식(평생 하나)
    for (final raw2 in [p.getString(_entKey), (await SharedPreferences.getInstance()).getString(_allKey)]) {
      if (raw2 == null) continue;
      try {
        (jsonDecode(raw2) as Map).forEach((k, v) => m['$k'] = (v as num).toInt());
      } catch (_) {}
    }
    owned.value = m;
    Account.user.addListener(_onAccount);
    if (!(isIOS || isAndroid)) {
      productsState.value = 'fail';
      return;
    }
    if (ownStream) _sub ??= InAppPurchase.instance.purchaseStream.listen(onPurchaseUpdates, onError: (_) => status.value = 'error');
    await loadProducts();
    // 시작 때 복원 조회(PAYWALL_SPEC §4) — 안드로이드는 조용히 된다. iOS 의 restorePurchases 는 Apple ID 암호를 물을 수 있어
    // 시작 때는 부르지 않는다(StoreKit 이 미완료·갱신 거래를 구매 스트림으로 다시 보내 주고, 「구매 복원」 단추가 있다).
    if (isAndroid && ownStream) {
      _silent = true;
      InAppPurchase.instance.restorePurchases().catchError((_) {}).whenComplete(() => Future.delayed(const Duration(seconds: 6), () => _silent = false));
    }
  }

  static bool _loadingNow = false;

  /// 스토어에서 상품·가격을 받는다(12초 넘으면 실패로 — 결제 화면이 끝없이 돌지 않게).
  static Future<void> loadProducts() async {
    if (_loadingNow) return; // 이미 받는 중이면 그 결과를 기다린다
    _loadingNow = true;
    productsState.value = 'loading';
    try {
      // 스토어 확인과 상품 받기를 합쳐 12초 한 번(따로 걸면 8+12초까지 돌았다).
      final r = await () async {
        if (!await InAppPurchase.instance.isAvailable()) return null;
        return InAppPurchase.instance.queryProductDetails({for (final x in plans) x.id});
      }().timeout(const Duration(seconds: 12));
      if (r == null) {
        productsState.value = 'fail';
        return;
      }
      products.value = {for (final d in r.productDetails) d.id: d};
      productsState.value = products.value.isEmpty ? 'fail' : 'ok';
    } catch (_) {
      productsState.value = 'fail';
    } finally {
      _loadingNow = false;
    }
  }

  /// 스토어 표시 가격(예 ₩3,900). 상품을 못 받았으면 null.
  static String? price(String id) => products.value[id]?.price;

  /// 이 언어의 기간 구독(1m·3m·1y)인가 — 평생·종합·다른 언어는 아님.
  static bool isLangSub(String id) => RegExp('^lang_${RegExp.escape(lang)}_\\d+[my]\$').hasMatch(id);

  /// [id] 를 살 때 대신 끝낼 옛 구독 — Play 가 준 살아 있는 구매 중 이 언어의 다른 기간 구독(가장 최근 것). 없으면 null. (tr 본보기, 12-25)
  @visibleForTesting
  static GooglePlayPurchaseDetails? subToReplace(String id, List<GooglePlayPurchaseDetails> live) {
    if (!isLangSub(id)) return null;
    final subs = [
      for (final p in live)
        if (p.productID != id && isLangSub(p.productID) && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased) p,
    ]..sort((a, b) => b.billingClientPurchase.purchaseTime.compareTo(a.billingClientPurchase.purchaseTime));
    return subs.firstOrNull;
  }

  static Future<bool> buy(String id) async {
    final d = products.value[id];
    if (d == null) {
      status.value = 'error';
      return false;
    }
    status.value = 'pending';
    // 자동 갱신 구독도 이 호출로 산다(in_app_purchase 는 구독·비소모성을 같은 경로로 처리).
    try {
      // 안드로이드: 이 언어의 다른 기간 구독이 살아 있으면 그 구독을 「바꾸는」 것으로 산다 — 두 구독이 겹쳐 결제되지 않게.
      // 살아 있는지는 사기 직전에 Play 에 묻는다(Play 의 구매 시각은 자동 갱신돼도 그대로라 「구매 시각+기간」으로는 알 수 없음).
      GooglePlayPurchaseDetails? old;
      if (isAndroid && isLangSub(id)) {
        final past = await InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>().queryPastPurchases().timeout(const Duration(seconds: 10));
        if (past.error != null) {
          status.value = 'error'; // 옛 구독이 있는지 모르는 채로 새 구독을 팔지 않는다
          return false;
        }
        old = subToReplace(id, past.pastPurchases);
      }
      final ok = await InAppPurchase.instance.buyNonConsumable(purchaseParam: old == null
          ? PurchaseParam(productDetails: d)
          : GooglePlayPurchaseParam(productDetails: d, changeSubscriptionParam: ChangeSubscriptionParam(oldPurchaseDetails: old)));
      if (!ok) status.value = 'error';
      return ok;
    } catch (_) {
      status.value = 'error'; // 스토어 호출 예외 — 'pending' 에 멈추지 않게
      return false;
    }
  }

  /// 구매 복원(스토어 심사 요구). 결과는 [status] 로: 'restored' 또는 'nothing'.
  static Future<void> restore() async {
    _restoring = true;
    _restoredAny = false;
    status.value = 'pending';
    try {
      await InAppPurchase.instance.restorePurchases().timeout(const Duration(seconds: 20));
    } catch (_) {
      _restoring = false;
      status.value = _restoredAny ? 'restored' : 'error'; // 예외·시간 초과 — 'pending' 에 멈추지 않게
      return;
    }
    // 복원할 것이 없으면 스트림에 아무것도 안 오는 플랫폼이 있다 — 잠시 뒤 결과를 정한다
    Future.delayed(const Duration(seconds: 4), () {
      if (_restoring) {
        _restoring = false;
        status.value = _restoredAny ? 'restored' : 'nothing';
      }
    });
  }

  static String? _known(String productId) {
    final id = _legacy[productId] ?? productId;
    return plan(id) != null || id.startsWith('lang_') || id.startsWith('all_') ? id : null;
  }

  /// 구매 갱신 처리. 단독 앱은 스토어 스트림이 직접 부르고, 통합 앱은 공용 결제가 이 언어 상품(lang_pt_*·all_*)만 골라 부른다.
  static Future<void> onPurchaseUpdates(List<PurchaseDetails> list) async {
    for (final pd in list) {
      final id = _known(pd.productID);
      switch (pd.status) {
        case PurchaseStatus.pending:
          status.value = 'pending';
        case PurchaseStatus.error:
          status.value = 'error';
        case PurchaseStatus.canceled:
          status.value = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (id != null) {
            await _grant(id, pd);
            final exp = owned.value[id] ?? 0;
            if (pd.status == PurchaseStatus.restored && exp != 0 && exp <= DateTime.now().millisecondsSinceEpoch) {
              // 기한 지난 구독은 「복원됨」으로 세지 않는다
              if (ownStream && pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd);
              continue;
            }
            _restoredAny = true;
            if (!_silent || pd.status == PurchaseStatus.purchased) status.value = pd.status == PurchaseStatus.restored ? 'restored' : 'done';
            if (_restoring) _restoring = false;
          }
      }
      if (ownStream && pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd); // 통합 앱이면 완료 처리는 통합 앱이
    }
  }

  @visibleForTesting
  static int expiryOf(String id, PurchaseDetails pd) {
    final months = plan(id)?.months ?? (id.endsWith('_1m') ? 1 : id.endsWith('_3m') ? 3 : id.endsWith('_1y') ? 12 : 0);
    if (months == 0) return 0;
    final t = DateTime.fromMillisecondsSinceEpoch(int.tryParse(pd.transactionDate ?? '') ?? DateTime.now().millisecondsSinceEpoch);
    final byTxn = DateTime(t.year, t.month + months, t.day + 3, t.hour, t.minute).millisecondsSinceEpoch;
    // 안드로이드: Play 가 돌려준 구독 = 지금 살아 있는 구독(끝난 것은 안 돌려줌). 구매 시각은 갱신돼도 처음 산 때라 그것만 보면 갱신한 사람이 잠긴다 → 지금부터 3일은 연다.
    if (pd is GooglePlayPurchaseDetails) {
      final live = DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch;
      return live > byTxn ? live : byTxn;
    }
    return byTxn;
  }

  static Future<void> _grant(String id, PurchaseDetails pd) async {
    final exp = expiryOf(id, pd);
    final cur = owned.value[id];
    final keep = cur != null && (cur == 0 || (exp != 0 && cur > exp)); // 더 긴 기한이 있으면 유지
    if (!keep) owned.value = {...owned.value, id: exp};
    final p = await Prefs.getInstance();
    await p.setString('iap_owned2', jsonEncode(owned.value));
    await p.setString(_entKey, jsonEncode(owned.value)); // pt_entitlement_v1
    final all = {for (final e in owned.value.entries) if (e.key.startsWith('all_')) e.key: e.value};
    if (all.isNotEmpty) {
      // 종합 — 언어 공통 칸. 다른 언어앱이 적어 둔 값을 덮지 않고 합친다(같은 상품이면 더 긴 기한, 0 = 평생)
      final sp = await SharedPreferences.getInstance();
      final merged = <String, int>{};
      try {
        (jsonDecode(sp.getString(_allKey) ?? '{}') as Map<String, dynamic>).forEach((k, v) {
          if (v is num) merged[k] = v.toInt();
        });
      } catch (_) {}
      all.forEach((k, v) {
        final c = merged[k];
        merged[k] = c == null ? v : (c == 0 || v == 0 ? 0 : (c > v ? c : v));
      });
      await sp.setString(_allKey, jsonEncode(merged));
    }
    // 서버로 보낼 영수증 — 로그인 전이면 쌓아 두었다가 로그인 때 보낸다
    final rec = {
      'platform': isIOS ? 'ios' : 'android',
      'product_id': pd.productID,
      if (isIOS) 'transaction_id': pd.purchaseID,
      if (isAndroid) 'purchase_token': pd.verificationData.serverVerificationData,
    };
    await p.setStringList('iap_pending', {...?p.getStringList('iap_pending'), jsonEncode(rec)}.toList());
    await _flush();
  }

  static void _onAccount() {
    if (Account.signedIn) _flush();
  }

  /// 쌓인 영수증을 계정에 붙인다. 실패한 것은 남겨 두고 다음에 다시.
  static Future<void> _flush() async {
    final at = Account.signedIn ? await Account.accessToken() : null;
    if (at == null) return;
    final p = await Prefs.getInstance();
    final left = <String>[];
    var sent = false;
    for (final s in [...?p.getStringList('iap_pending')]) {
      try {
        final r = await http.post(Uri.parse('${Account.base}/me/purchases'),
            headers: {'Authorization': 'Bearer $at', 'Content-Type': 'application/json'},
            body: jsonEncode({...jsonDecode(s) as Map<String, dynamic>, 'client_id': Account.clientId})).timeout(const Duration(seconds: 15));
        if (r.statusCode == 200) {
          sent = true;
        } else if (r.statusCode != 400) {
          left.add(s); // 401·403·404·409·429·5xx 등 → 남겨 두고 다시
        } // 400(잘못된 영수증)만 버린다
      } catch (_) {
        left.add(s);
      }
    }
    await p.setStringList('iap_pending', left);
    if (sent) await Account.refresh(); // 이용권 다시 받기
  }
}
