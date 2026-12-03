#!/usr/bin/env python3
"""베트남어앱과 같은 화면 문구는 vi 번역을 가져온다(uk NOTICES 11afb18e — vi 와 같은 문구는 vi data/i18n/tr/<코드>.json 에서, pt 에만 있는 문구만 번역).
  python3 tools/i18n/fill_from_vi.py   → data/i18n/tr/<코드>.json 의 빈 칸만 채움(있는 번역은 그대로), 없는 언어 파일은 새로 만든다.
그 뒤 남은 빈 칸 = 번역할 문구(tools/i18n/todo_ui.py <코드>)."""
import json, os
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
VI = Path(os.path.expanduser('~/talkverse/vi/data/i18n/tr'))
LANGS = 'en ja zh-Hant th id ms fil my km lo hi uz kk mn es de fr it nl vi'.split()
src = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
for c in LANGS:
    p = ROOT / f'data/i18n/tr/{c}.json'
    d = json.loads(p.read_text(encoding='utf-8')) if p.exists() else {'s': {}, 't': {}}
    if isinstance(d.get('t'), list): d['t'] = dict(d['t'])
    v = json.loads((VI / f'{c}.json').read_text(encoding='utf-8')) if (VI / f'{c}.json').exists() else {'s': {}, 't': {}}
    vt = v['t'] if isinstance(v['t'], dict) else dict(v['t'])
    n = 0
    for k in src['s']:
        if not d['s'].get(k):
            d['s'][k] = v['s'].get(k, ''); n += bool(d['s'][k])
    for k in src['t']:
        if not d['t'].get(k):
            d['t'][k] = vt.get(k, ''); n += bool(d['t'][k])
    d['s'] = {k: d['s'][k] for k in src['s']}; d['t'] = {k: d['t'][k] for k in src['t']}
    p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    left = sum(1 for x in d['s'].values() if not x) + sum(1 for x in d['t'].values() if not x)
    print(f'{c}: vi 에서 {n} · 남은 빈 칸 {left}')
