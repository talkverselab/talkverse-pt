#!/usr/bin/env python3
"""회화 편에 절벽 단계(cliff: L1~L4)와 무료 표시(free)를 붙인다 — 성별판 묶음 두 파일(서버 원고) 모두.
  python3 tools/cliff_tag_pt.py   ← data/review/cliff_classify_pt.json(진행률 도구가 낸 분류, 구간 = 상위 2,500 · vi 방식 확정 12-03) + data/review/free_episodes_pt.json
무료 범위(vi 12-02 사용자 「L0 L1(반)은 무료, L2 L3 L4(여행)는 제일 재밌는 걸로 5개씩만」, pt 창 12-03 「지금 vi 대로」): L1 절반 · L2·L3·L4 다섯 편씩.
편 id·턴 번호는 그대로(학습 기록). 서버로 보내려면 뒤에 script_publish.py --publish."""
import json
from pathlib import Path
R = Path(__file__).resolve().parent.parent
cls = json.load(open(R / 'data/review/cliff_classify_pt.json', encoding='utf-8'))
free = set(json.load(open(R / 'data/review/free_episodes_pt.json', encoding='utf-8'))['free'])
for g in ('male', 'female'):
    p = R / f'assets/data/pt-PT/dialogues/{g}.json'; d = json.load(open(p, encoding='utf-8'))
    for x in d:
        x['cliff'] = x.get('level_new') or cls.get(x['id'], 'L4'); x['free'] = x['id'] in free   # 새 회화는 쓸 때 정한 레벨
    json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))   # 원래 꼴(한 줄)
print({l: sum(1 for v in cls.values() if v == l) for l in ('L1', 'L2', 'L3', 'L4')}, '무료', len(free))
