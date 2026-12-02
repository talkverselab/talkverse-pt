#!/usr/bin/env python3
"""화면 열람 기록의 화면 목록을 tool/usage_catalog.json 으로 내보낸다(USAGE_LOG.md §앱 5 — 베트남어앱 tools/usage_catalog_vi.py 를 옮김, 2026-11-29).
  python3 tools/usage_catalog_pt.py [빌드 번호]
화면 ID 와 tier 는 앱과 같은 기준 — lib/services/usage.dart(ID) · data/access.dart(잠금).
  회화: 편 id. 무료 = R0·R1. 나머지 pro. 옛 이야기(L1)·맞춤 회화는 무료라 목록에 없다.
  언어감각: sense/<회 id>. 무료 = 앞에서 freeSenseLevels 급(빈 급 제외).
  문법 스텝: grammar/lesson<번호>. 무료 = 번호 freeSteps 이하.
회화·언어감각·문법이 늘거나 잠금 범위가 바뀌면 다시 내보내고 uk 세션에 알린다(올리기는 uk)."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = f'{R}/assets/data'
J = lambda p: json.load(open(p, encoding='utf-8'))
cur = J(f'{R}/assets/curriculum_pt.json')
free_ids = {i for s in cur['stages'] if s.get('free') for i in s.get('dialogueIds', [])}
pages = []
add = lambda page, tier, title: pages.append({'page': page, 'tier': tier, 'title': title})

FREE_REGIONS = {'R0', 'R1', 'L1'}  # lib/data/access.dart freeRegions 와 같게
B = {g: J(f'{A}/pt-PT/dialogues/{g}.json') for g in ('male', 'female')}
eps = {g: (b if isinstance(b, list) else b.get('dialogues') or b.get('episodes')) for g, b in B.items()}
assert [e['id'] for e in eps['male']] == [e['id'] for e in eps['female']], '성별판 편 목록이 다름'
for e in sorted(eps['male'], key=lambda e: e['id']):
    add(e['id'], 'free' if e['region'] in FREE_REGIONS else 'pro', e.get('title') or e['id'])
# 커리큘럼 무료 단계와 어긋나면 알린다
assert {p['page'] for p in pages if p['tier'] == 'free'} == free_ids, '회화 무료 범위가 커리큘럼 free 단계와 다름'
levels = [l for l in J(f'{A}/grammar/sense_course.json')['levels'] if l.get('lessons')]
for i, lv in enumerate(levels):
    for ls in lv['lessons']:
        add(f"sense/{ls['id']}", 'free' if i < cur.get('freeSenseLevels', 5) else 'pro', f"S{lv['id'][1:]} {ls.get('title', '')}".strip())

for st in J(f'{A}/grammar/lessons.json')['steps']:
    g = J(f"{A}/{st['file']}")
    if not g.get('patterns'):
        continue  # 빈 스텝은 앱에서 숨김
    n = int(g.get('lesson') or st['step'])
    add(f'grammar/lesson{n}', 'free' if n <= cur.get('freeSteps', 2) else 'pro', st.get('title') or g.get('title', ''))

n_l0 = sum(len(s['sentences']) for s in J(f'{A}/sentences/l0_sentences_pt.json')['sets'])
for d in range(1, (n_l0 + 19) // 20 + 1):
    add(f'l0/day{d}', 'free', f'자주 쓰는 문장 {d}일차')

ok = re.compile(r'^[\w./:#-]{1,120}$', re.A)
bad = [p['page'] for p in pages if not ok.match(p['page'])]
assert not bad, bad
assert len({p['page'] for p in pages}) == len(pages), '겹치는 화면 ID'
out = {'pages': pages}
if len(sys.argv) > 1:
    out = {'build': int(sys.argv[1]), **out}
os.makedirs(f'{R}/tool', exist_ok=True)
json.dump(out, open(f'{R}/tool/usage_catalog.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('화면', len(pages), {t: sum(p['tier'] == t for p in pages) for t in ('free', 'pro')})
