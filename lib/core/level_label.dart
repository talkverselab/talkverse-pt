/// 화면 이름(내부 키는 그대로 — VI_STANDARD §1·§2, 2026-12-01).
/// 절벽 구간(2026-12-03 확정, L0A·L0B 구분 없앰 — uk 공지 12-03): 화면 이름 L0~L4.
/// 내부 키 R1~R6 → R1·R2(옛 L0A·L0B) = L0 · R3 = L1 · R4 = L2 · R5 = L3 · R6 = L4(새로 생긴 864~2,063위).
/// 저장된 기록·설정이 R1~R5 를 그대로 쓰므로 키는 바꾸지 않는다.
const kCliffNames = ['L0', 'L1', 'L2', 'L3', 'L4'];

/// 단계 이름(L0~L4) → 절벽 단어 화면 등에서 쓰는 내부 키.
const kCliffKeys = ['R1', 'R3', 'R4', 'R5', 'R6'];

String cliffLabel(String key) {
  final m = RegExp(r'^R([1-6])$').firstMatch(key);
  if (m == null) return key;
  final n = int.parse(m.group(1)!);
  return kCliffNames[n <= 2 ? 0 : n - 2];
}

/// 언어감각 급: L1~L10 → S1~S10(S = Session). 내부 id·열람 기록 id 는 `L<n>`.
String senseLabel(String id) {
  final m = RegExp(r'^L(\d+)$').firstMatch(id);
  return m == null ? id : 'S${m.group(1)}';
}
