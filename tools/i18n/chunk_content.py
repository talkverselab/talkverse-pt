#!/usr/bin/env python3
"""뜻풀이 번역 묶음 나누기 — data/i18n/content_src/*.json(extract_content.py, 배우는 차례) → data/i18n/content_chunks/c<N>.json(약 600줄씩, vi 와 같은 꼴).
  python3 tools/i18n/chunk_content.py
번역은 나중(사용자 12-03 vi 창: 뜻풀이는 Sonnet 으로 나중에) — 번역 원고는 data/i18n/content_tr/<코드>/c<N>.json, 지침 data/i18n/TRANSLATE_CONTENT_BRIEF.md."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]; D = ROOT / 'data/i18n'
ORDER = ['sentences', 'grammar', 'alphabet', 'episode_intro', 'cliff', 'wordsets', 'curriculum_pt', 'dialogues']
items, seen = [], set()
for a in ORDER:
    for x in json.loads((D / f'content_src/{a}.json').read_text(encoding='utf-8')):
        x = x if isinstance(x, dict) else {'ko': x}
        if x['ko'] in seen: continue
        seen.add(x['ko']); items.append({k: v for k, v in x.items() if k in ('ko', 'pt') and v})
out = D / 'content_chunks'; out.mkdir(exist_ok=True)
for f in out.glob('c*.json'): f.unlink()
N = 600; n = 0
for i in range(0, len(items), N):
    n += 1; (out / f'c{n}.json').write_text(json.dumps(items[i:i + N], ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(f'{len(items)}줄 → {n}묶음')
