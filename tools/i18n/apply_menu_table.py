#!/usr/bin/env python3
"""uk 화면 문구 번역표(~/talkverse/_shared/menu)를 data/i18n/tr/<코드>.json 에 맞춘다(NOTICES 12-04 ①).
  python3 tools/i18n/apply_menu_table.py   원문이 같으면 표의 번역(shared 먼저, app/pt 우선). 표 값이 "" 이거나 표에 없으면 지금 번역 그대로.
자리표가 원문과 다르거나 한글이 남은 표 값은 쓰지 않고 알린다(uk 에 알릴 것). 그 뒤 tools/i18n/pack_ui.py."""
import json, os, re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
T = Path(os.path.expanduser('~/talkverse/_shared/menu'))
HAN = re.compile('[가-힣]'); PH = re.compile(r'\{\d+\}')
J = lambda p: json.loads(p.read_text(encoding='utf-8')) if p.exists() else {}
for p in sorted((ROOT / 'data/i18n/tr').glob('*.json')):
    c = p.stem; d = J(p)
    table = {**J(T / f'shared/{c}.json'), **J(T / f'app/pt/{c}.json')}
    n = same = blank = miss = 0; bad = []
    for sec in ('s', 't'):
        for k, cur in d[sec].items():
            if k not in table: miss += 1; continue
            v = table[k]
            if not v: blank += 1; continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)) or HAN.search(v): bad.append((k, v)); continue
            if v == cur: same += 1
            else: d[sec][k] = v; n += 1
    p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{c}: 바꿈 {n} · 같음 {same} · 표 비움 {blank} · 표에 없음 {miss} · 못 쓴 표 값 {len(bad)}')
    for k, v in bad[:4]: print('   ', repr(k), '->', repr(v))
