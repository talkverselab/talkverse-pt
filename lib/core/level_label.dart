/// 화면 이름(내부 키는 그대로 — VI_STANDARD §1·§2, 2026-12-01).
/// 절벽 구간: R1~R5 → L0A·L0B·L1·L2·L3(「L0 자주 쓰는 문장」 과정이 앞 두 구간을 덮음). 내부 키 R1~R5.
const kCliffNames = ['L0A', 'L0B', 'L1', 'L2', 'L3'];

String cliffLabel(String key) {
  final m = RegExp(r'^R([1-5])$').firstMatch(key);
  return m == null ? key : kCliffNames[int.parse(m.group(1)!) - 1];
}

/// 언어감각 급: L1~L10 → S1~S10(S = Session). 내부 id·열람 기록 id 는 `L<n>`.
String senseLabel(String id) {
  final m = RegExp(r'^L(\d+)$').firstMatch(id);
  return m == null ? id : 'S${m.group(1)}';
}
