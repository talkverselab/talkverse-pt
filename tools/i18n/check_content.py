#!/usr/bin/env python3
"""뜻풀이 번역 검사: python3 tools/i18n/check_content.py <코드…>  — c·g 묶음의 키 집합·자리표·한글 남음·빈 값."""
import json, re, sys
from pathlib import Path
D = Path(__file__).resolve().parents[2] / 'data/i18n'
PH = re.compile(r'\{[^{}]*\}'); HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
key = lambda x: '|' + x.rsplit('|', 1)[1] if '|' in x else x
for c in sys.argv[1:]:
    n = miss = ph = han = empty = 0
    for p in sorted(D.glob('content_chunks/[cg]*.json')):  # 12-08 부터 g 묶음(낱말 뜻 약 700개 포함)도 범위
        src = [x['ko'] for x in json.loads(p.read_text(encoding='utf-8'))]; q = D / f'content_tr/{c}/{p.name}'
        t = json.loads(q.read_text(encoding='utf-8')) if q.exists() else {}
        for k in src:
            n += 1
            if k not in t: miss += 1; continue
            v = t[k]
            if not v: empty += 1; continue
            if sorted(map(key, PH.findall(k))) != sorted(map(key, PH.findall(v))): ph += 1
            if HAN.search(PH.sub('', v)): han += 1
    print(f'{c}: {n}줄 · 빠짐 {miss} · 빈 값 {empty} · 자리표 다름 {ph} · 한글 남음 {han}')
