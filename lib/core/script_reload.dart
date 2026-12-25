import 'package:flutter/widgets.dart';

import '../services/script_sync.dart';

/// 열려 있는 목록 화면이 늦게 도착한 서버 원고를 바로 보이게 한다(uk 12-25 ⑤) — 원고와 번역 묶음을 다 읽은 뒤 [onScript] 를 부른다.
/// 학습 중인 화면(문장·시험)에는 쓰지 않는다 — 하던 것이 중간에 바뀌지 않게.
mixin ScriptReload<T extends StatefulWidget> on State<T> {
  void onScript();
  void _arrived() {
    if (mounted) onScript();
  }

  @override
  void initState() {
    super.initState();
    ScriptSync.arrived.addListener(_arrived);
  }

  @override
  void dispose() {
    ScriptSync.arrived.removeListener(_arrived);
    super.dispose();
  }
}
