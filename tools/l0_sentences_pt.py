#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 초안 묶기 + L0 낱말 커버 재기(2026-12-02, Claude 초안 — Gemini·Grok 검수와 음성·앱 반영 전).
  ~/.venvs/pt_nlp/bin/python tools/l0_sentences_pt.py
  data/review/l0/l0_src.txt(포르투갈어 | 뜻, `## n` = n일째) → data/review/l0/l0_sentences_pt.json(하루 20문장, 독음은 rd_pt 규칙)
L0 낱말 = 빈도표(data/cliff/pt_PT_lemma_freq.csv) 전체 누적 60% 직전까지(L0A·L0B). 재는 값 = 그 낱말 중 문장에 한 번이라도 나온 것 / 전체(목표 95%).
낱말 맞추기는 빈도표를 셀 때와 같은 규칙(tools/cliff_levels_pt.py 의 split_clitics·norm)."""
import csv, json, re, sys
from collections import Counter
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

src = (ROOT / 'tools/cliff_levels_pt.py').read_text(encoding='utf-8')
ns = {'re': re, 'json': json, 'ROOT': ROOT}
exec(src[src.index('FIX = json.load'):src.index('def levels_1201')], ns)
split_clitics, norm = ns['split_clitics'], ns['norm']
rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
f = [int(r['freq']) for r in rows]
tot, s, end = sum(f), 0, 0
for i, c in enumerate(f):
    s += c
    if s / tot * 100 >= 60:
        end = i; break
L0 = [r['word'] for r in rows[:end]]
rank = {r['word']: i + 1 for i, r in enumerate(rows)}
nlp = spacy.load('pt_core_news_md', disable=['parser', 'ner'])
sets, cur = [], None
for line in open(ROOT / 'data/review/l0/l0_src.txt', encoding='utf-8'):
    line = line.strip()
    if line.startswith('## '):
        cur = {'id': f'l0_d{line[3:]}', 'title': f'자주 쓰는 문장 {line[3:]}일째', 'sentences': []}; sets.append(cur)
    elif line and not line.startswith('#'):
        tl, ko, *r = line.split('|')
        cur['sentences'].append({'id': f"s{sum(len(x['sentences']) for x in sets) + 1:03d}", 'tl': tl, 'rd': r[0] if r else rd(tl), 'ko': ko})
seen, beyond, ntok = Counter(), Counter(), 0
for st in sets:
    for x in st['sentences']:
        for tok in nlp(split_clitics(x['tl'])):
            low = tok.text.lower()
            if tok.is_space or tok.pos_ in ('PUNCT', 'SYM') or not re.fullmatch(r"[a-záàâãéêíóôõúüç]+(?:-[a-záàâãéêíóôõúüç]+)*", low):
                continue
            k = min([norm(tok.lemma_.lower(), tok.pos_), norm(low, tok.pos_)], key=lambda c: rank.get(c, 99999))
            seen[k] += 1; ntok += 1
            if rank.get(k, 99999) > end:
                beyond[k] += 1
hit = [w for w in L0 if seen[w]]
n = sum(len(x['sentences']) for x in sets)
out = {'_meta': f'L0 자주 쓰는 문장(유럽 포르투갈어) — Claude 가 쓰고 한 번 훑어 고친 판 2026-12-02(리뷰 없이 게시 — 사용자 지시). 하루 20문장 × {len(sets)}일. L0 낱말 = 빈도 1~{end}위. 독음은 규칙으로 만든 것.',
       'l0_words': len(L0), 'l0_covered': len(hit), 'l0_missing': [w for w in L0 if not seen[w]], 'sets': sets}
json.dump(out, open(ROOT / 'data/review/l0/l0_sentences_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
# 앱 묶음(검수 대기 없이 바로 게시 — 사용자 12-02)
(ROOT / 'assets/data/sentences').mkdir(exist_ok=True)
json.dump({'_meta': out['_meta'], 'sets': sets}, open(ROOT / 'assets/data/sentences/l0_sentences_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(f'문장 {n} · {len(sets)}일 · L0 낱말 {len(hit)}/{len(L0)} = {len(hit) / len(L0) * 100:.1f}% · 빠진 낱말 {out["l0_missing"]}')
print(f'문장 낱말 {ntok} 중 L0 낱말 {sum(seen[w] for w in L0) / ntok * 100:.1f}% · L0 밖 낱말 {len(beyond)}종: {beyond.most_common(40)}')
print('L0 낱말별 횟수(적은 순):', sorted(((seen[w], w) for w in L0))[:15])
for st in sets[:1]:
    for x in st['sentences'][:6]:
        print(' ', x['tl'], '|', x['rd'], '|', x['ko'])
