#!/usr/bin/env python3
"""학습 자료 뜻풀이 뽑기 — assets/data 의 한국어 뜻풀이·설명을 번역 원본 `data/i18n/content_src/<갈래>.json` 으로.
(vi a7b98dc tools/i18n/extract_content.py 를 포르투갈어앱 자료에 맞게 옮김, 2026-12-03)

  python3 tools/i18n/extract_content.py

· 갈래 차례 = 배우는 차례(L0 문장 → 문법 → 글자와 발음 → 회화 앞 새 단어·문법 한 장 → 절벽 단어 → 부록 → 회화). 앞 갈래에 나온 문장은 뒤 갈래에서 뺀다.
· 한글 독음(rd·reading)·도구 메모(_meta·_note·meta.note)·제외 사유(x)·상태 표시(status)는 뽑지 않는다.
  회화 앞 새 단어 표(episode_intro.json 의 words: 원형 → [뜻, 독음, 순위])는 뜻만 뽑는다.
· 회화는 앱에 실리는 성별판 묶음(pt-PT/dialogues/male.json·female.json)과 옛 초안(dialogues/L1.json)만 본다 — 편별 파일은 묶음의 원본이라 같은 글이다.
· 항목 = {"ko": 한국어, "pt": 같은 칸의 포르투갈어(있으면 — 번역할 때 뜻을 잡는 데 쓴다)}.
· 번역 원고 data/i18n/content_tr/<코드>/<갈래>.json {한국어: 번역} → tools/i18n/pack_content.py 가 서버 묶음으로.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'assets/data'
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PT = re.compile('[a-zA-ZÀ-ÿ]')
SKIP = {'rd', 'reading', '_meta', '_note', 'x', 'status', 'cum', 'speakers', 'cast', 'tags', 'expressions'}
CTX = ('tl', 'es', 'w', 'word', 'say', 'key', 'glyph')
# (갈래 이름, assets/data 아래 파일들) — 배우는 차례
AREAS = [
    ('sentences', ['sentences/l0_sentences_pt.json']),
    ('grammar', ['grammar/sense_course.json', 'grammar/lessons.json'] + [f'grammar/lesson{i}.json' for i in range(1, 16)] + ['grammar/verbs_core.json']),
    ('alphabet', ['alphabet/pt_letters.json']),
    ('episode_intro', ['pt-PT/episode_intro.json']),
    ('cliff', ['cliff/levels_pt.json', 'cliff/words_pt.json', 'cliff/domains_pt.json', 'freq/conv_words_pt.json']),
    ('wordsets', ['wordsets/travel_pt.json', 'vocab/travel_words.json', 'vocab/travel_expressions.json']),
    ('curriculum_pt', ['../curriculum_pt.json']),
    ('dialogues', ['pt-PT/dialogues/male.json', 'pt-PT/dialogues/female.json', 'dialogues/L1.json']),
]


def ctx_of(o):
    return next((o[k] for k in CTX if isinstance(o.get(k), str) and PT.search(o[k]) and not HAN.search(o[k])), '')


def walk(o, out, key=''):
    if isinstance(o, dict):
        ctx = ctx_of(o)
        for k, v in o.items():
            if k in SKIP or (key == 'meta' and k == 'note'):
                continue
            if k == 'words' and isinstance(v, dict) and all(isinstance(x, list) for x in v.values()):
                # episode_intro: 원형 → [뜻, 독음, 순위] — 뜻만
                for lemma, row in v.items():
                    if row and isinstance(row[0], str) and HAN.search(row[0]):
                        out.append((row[0], lemma))
                continue
            if isinstance(v, str):
                if HAN.search(v):
                    out.append((v, ctx))
            else:
                walk(v, out, k)
    elif isinstance(o, list):
        for v in o:
            if isinstance(v, str):
                if HAN.search(v):
                    out.append((v, ''))
            else:
                walk(v, out, key)


def main():
    seen, dst = set(), ROOT / 'data/i18n/content_src'
    dst.mkdir(parents=True, exist_ok=True)
    total = 0
    for name, files in AREAS:
        out = []
        for rel in files:
            p = (DATA / rel).resolve()
            if p.exists():
                walk(json.loads(p.read_text(encoding='utf-8')), out)
        rows = []
        for ko, pt in out:
            if ko in seen:
                continue
            seen.add(ko)
            rows.append({'ko': ko, 'pt': pt} if pt else {'ko': ko})
        (dst / f'{name}.json').write_text(json.dumps(rows, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        total += len(rows)
        print(f'{name}: {len(rows)}문장 · {sum(len(r["ko"]) for r in rows):,}글자 · 포르투갈어 짝 {sum("pt" in r for r in rows)}')
    print('모두', total)


if __name__ == '__main__':
    main()
