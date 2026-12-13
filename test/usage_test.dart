import 'package:flutter_test/flutter_test.dart';
import 'package:portuguese_universe/services/usage.dart';

/// 열람 기록 화면 ID 규칙(USAGE_LOG.md) — tools/usage_catalog_pt.py 가 내보내는 목록과 같은 모양이어야 센다.
void main() {
  test('결제 화면 한 줄·환불 안내 문구', () {
    expect(Usage.storeRefundLine, '환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.');
    expect(Usage.refundLine(30), '환불은 구입한 스토어의 정책에 따릅니다.'); // 열람률로 환불을 못 박지 않는다(외부 리뷰 12-13)
    expect(Usage.lang, 'pt');
  });
}
