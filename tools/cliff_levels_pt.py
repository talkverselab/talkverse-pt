#!/usr/bin/env python3
"""절벽구간 분석(2026-12-01 확정 방식, 분석만 — 앱의 구간·단원·기록 키는 바꾸지 않는다).
  ~/.venvs/pt_nlp/bin/python tools/cliff_levels_pt.py   → data/review/cliff_levels_pt.json
끊는 법은 공용 도구(~/talkverse/vi/tools/freq/cliff_levels.py)와 같다: ① 전체 55·60% 직전 = L0A·L0B 끝
② L0 를 뺀 나머지의 55% 직전 = L1 끝 ③ L0·L1 을 뺀 나머지의 60·70·80% 직전 = L2·L3·L4 끝.
빈도표 = data/cliff/pt_PT_top5000_lemma.csv(기본형 5,000개)를 다듬은 것(잘못 따로 세어진 활용형은 기본형에 합치고 사람 이름·잡음은 뺌). 분모는 이 표의 합(공용 도구와 같게) —
말뭉치 전체 합(TOTAL)을 분모로 한 값도 alt 로 함께 낸다(표 밖 꼬리가 5.8% 라 L3·L4 는 표 밖).
회화 = 남성판 묶음 65편. 낱말은 기본형으로 맞춘다(말뭉치와 같은 규칙: 접어 분리·축약형 풀기·숫자 제외 → spaCy, 기본형·표면형 중 앞선 순위). {name}·등장인물 이름은 뺀다."""
import csv, json, re, sys
from collections import Counter
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

TOTAL = 971578  # 말뭉치 전체 토큰(data/cliff/README.md)
NAMES = ['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4']
rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_top5000_lemma.csv', encoding='utf-8-sig')))
RAW = [int(r['count']) for r in rows]

# ── 표 다듬기(2026-12-01 「반드시 원형으로 묶어 센다」): 고유명사로 잘못 잡혀 따로 세어진 활용형은 기본형에 합치고, 사람 이름·잡음은 뺀다.
#   활용형 = 뜻 보충표가 「… · 기본형」으로 적은 것, 또는 낱말만 넣었을 때 동사로 분석되고 그 기본형이 표에 있는 것.
#   이름·잡음 = 뜻이 「(이름) …」·「-」 인 것, 뜻이 없고 낱말만 넣어도 고유명사로 분석되는 것. 지명·호칭(lisboa, deus, padre)은 남긴다.
_nlp = spacy.load('pt_core_news_sm', disable=['parser', 'ner'])
_ko = {r['word']: r['ko'].strip() for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_pt_top.csv', encoding='utf-8-sig'))}
for r in csv.DictReader(open(ROOT / 'data/freq/ko_fill_pt_PT.csv', encoding='utf-8')):
    if not _ko.get(r['word']):
        _ko[r['word']] = r['ko'].strip()
_have = {r['lemma'] for r in rows}
cnt, merged, dropped = {}, [], []
for r in rows:
    w, c, k = r['lemma'], int(r['count']), _ko.get(r['lemma'], '')
    tgt = None
    if r['pos'] == 'PROPN':
        t = _nlp(w)[0]
        base = k.split('·')[-1].strip() if '·' in k else ''
        if base in _have and base != w and ' ' not in base:
            tgt = base
        elif t.pos_ in ('VERB', 'AUX') and t.lemma_.lower() in _have and t.lemma_.lower() != w and len(t.lemma_) > 2:
            tgt = t.lemma_.lower()
        elif k.startswith('(이름)') or k == '-' or (not k and t.pos_ == 'PROPN'):
            dropped.append((w, c)); continue
    elif k == '-':
        dropped.append((w, c)); continue
    if tgt:
        merged.append((w, tgt, c))
    cnt[tgt or w] = cnt.get(tgt or w, 0) + c
order = sorted(cnt.items(), key=lambda x: -x[1])
words = [w for w, _ in order]
f = [c for _, c in order]


def ends(start, targets, base):
    s, out, ti = 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]:
            out.append(i); ti += 1
    return out


def levels(total=None):
    tail = (total - sum(f)) if total else 0
    a, b = ends(0, [55, 60], sum(f) + tail)
    l1 = ends(b, [55], sum(f[b:]) + tail)
    rest = ends(l1[0], [60, 70, 80], sum(f[l1[0]:]) + tail) if l1 else []
    return [a, b] + l1 + rest


E_ = levels()
_f = f; f = RAW; RAW_ENDS = levels(); f = _f
tot = sum(f)
table, prev = [], 0
for n, e in zip(NAMES, E_):
    sh = sum(f[prev:e]) / tot * 100
    table.append({'level': n, 'from': prev + 1, 'to': e, 'words': e - prev, 'share': round(sh, 2),
                  'cum': round(sum(f[:e]) / tot * 100, 2), 'per100': round(sh / (e - prev) * 100, 2),
                  'cum_corpus': round(sum(f[:e]) / TOTAL * 100, 2)})
    prev = e

# ── 회화 ──
# 말뭉치를 셀 때와 같은 규칙(tools/pt_cliff.py 에서 그대로 읽음): 접어 분리, 전치사 축약형 → 두 원형(na → em+o), 숫자 제외
src = (ROOT / 'tools/pt_cliff.py').read_text(encoding='utf-8')
ns = {'re': re}
exec(src[src.index('CL = r'):src.index('def text_of')] + src[src.index('CONTR = {}'):src.index('valid_cache')], ns)
split_clitics, CONTR = ns['split_clitics'], ns['CONTR']
rank = {}
for i, w in enumerate(words):
    rank.setdefault(w, i + 1)
nlp = _nlp
FORM = {w: t for w, t, _ in merged}  # 합친 활용형 → 기본형(회화에서도 같게)
NAMEDROP = {w for w, _ in dropped}
d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8'))
eps = d if isinstance(d, list) else d.get('dialogues') or d.get('episodes')
cast = {n.lower() for e in eps for v in e.get('speakers', {}).values() for n in re.findall(r'[^\W\d_]+', v.replace('{name}', ''))}
lines = []  # (region, [rank…])
for e in eps:
    for t in e['turns']:
        rs = []
        for tok in nlp(split_clitics(t['tl'].replace('{name}', ' '))):
            low = tok.text.lower()
            if tok.pos_ in ('PUNCT', 'SYM', 'NUM', 'SPACE', 'X') or not tok.text.isalpha() or low in cast:
                continue
            if low in CONTR and tok.pos_ in ('ADP', 'DET'):
                rs += [(rank.get(x, 99999), x) for x in CONTR[low]]
                continue
            if low in NAMEDROP:
                continue  # 빈도표에서 뺀 사람 이름·잡음은 회화에서도 세지 않는다
            lem = FORM.get(low) or (low if tok.pos_ == 'PROPN' else tok.lemma_.lower())
            lem = FORM.get(lem, lem)
            rs.append((min(rank.get(lem, 99999), rank.get(low, 99999)), lem if lem in rank else low))
        if rs:
            lines.append((e['region'], rs))
alltok = [x for _, rs in lines for x in rs]
seen = {w for _, w in alltok}
prev = 0
for row in table:
    e = row['to']
    row['known'] = round(sum(r <= e for r, _ in alltok) / len(alltok) * 100, 1)
    row['full_lines'] = round(sum(all(r <= e for r, _ in rs) for _, rs in lines) / len(lines) * 100, 1)
    row['in_dialogue'] = round(sum(w in seen for w in words[prev:e]) / (e - prev) * 100, 1)
    prev = e
stages = []
for reg in sorted({r for r, _ in lines}):
    tk = [x for r, rs in lines if r == reg for x in rs]
    ln = [rs for r, rs in lines if r == reg]
    stages.append({'stage': reg, 'episodes': sum(e['region'] == reg for e in eps), 'tokens': len(tk),
                   'known': [round(sum(r <= e for r, _ in tk) / len(tk) * 100, 1) for e in E_],
                   'full': [round(sum(all(r <= e for r, _ in rs) for rs in ln) / len(ln) * 100, 1) for e in E_]})
STEPS = [100, 200, 300, 500, 700, 1000, 1500, 2000, 2500, E_[-1]]
steps = [{'stage': '전체', 'known': [round(sum(r <= n for r, _ in alltok) / len(alltok) * 100, 1) for n in STEPS],
          'full': [round(sum(all(r <= n for r, _ in rs) for _, rs in lines) / len(lines) * 100, 1) for n in STEPS]}]
for reg in sorted({r for r, _ in lines}):
    tk = [x for r, rs in lines if r == reg for x in rs]
    ln = [rs for r, rs in lines if r == reg]
    steps.append({'stage': reg, 'known': [round(sum(r <= n for r, _ in tk) / len(tk) * 100, 1) for n in STEPS],
                  'full': [round(sum(all(r <= n for r, _ in rs) for rs in ln) / len(ln) * 100, 1) for n in STEPS]})
curve = [round(sum(r <= n for r, _ in alltok) / len(alltok) * 100, 2) for n in range(1, E_[-1] + 1)]
beyond = Counter(w for r, w in alltok if r > E_[-1])

ko = _ko
out = {
    'lang': 'pt-PT', 'table_words': len(f), 'table_share_of_corpus': round(tot / TOTAL * 100, 2),
    'ends': E_, 'levels': table, 'raw_ends': RAW_ENDS, 'merged_forms': len(merged), 'merged_tokens': sum(c for *_, c in merged), 'dropped_names': len(dropped), 'dropped_tokens': sum(c for _, c in dropped),
    'steps_at': STEPS, 'steps': steps, 'dialogue_curve': curve, 'alt_corpus_total_ends': levels(TOTAL),
    'dialogue': {'episodes': len(eps), 'lines': len(lines), 'tokens': len(alltok), 'stages': stages,
                 'beyond_L4_types': len(beyond), 'beyond_L4_top': beyond.most_common(40)},
    'freq': f,
    'words': [[w, rd(w), ko.get(w, ''), int(w in seen)] for w in words[:E_[-1]]],
}
dst = ROOT / 'data/review/cliff_levels_pt.json'
json.dump(out, open(dst, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
for r in table:
    print(r)
print('말뭉치 전체 분모:', out['alt_corpus_total_ends'], '· 회화', out['dialogue']['episodes'], '편', len(lines), '줄', len(alltok), '낱말 · L4 밖 낱말', len(beyond))
for s in stages:
    print(s)
print(beyond.most_common(25))
print('다듬기 전 끝 순위', RAW_ENDS, '· 합친 활용형', len(merged), '· 뺀 이름·잡음', len(dropped), [w for w, _ in dropped[:30]])
for x in steps:
    print(x)
print('뜻 없음', sum(1 for w in out['words'] if not w[2]), '/ 잡음 표시', sum(1 for w in out['words'] if w[2] == '-'))
