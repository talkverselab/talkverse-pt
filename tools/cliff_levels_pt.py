#!/usr/bin/env python3
"""절벽구간 분석(2026-12-01 확정 방식, 분석만 — 앱의 구간·단원·기록 키는 바꾸지 않는다).
  ~/.venvs/pt_nlp/bin/python tools/cliff_levels_pt.py   → data/review/cliff_levels_pt.json
끊는 법 = 공용 도구(~/talkverse/vi/tools/freq/cliff_levels.py): ① 전체 55·60% 직전 = L0A·L0B 끝
② L0 를 뺀 나머지의 55% 직전 = L1 끝 ③ L0·L1 을 뺀 나머지의 60·70·80% 직전 = L2·L3·L4 끝.
빈도표 = data/cliff/pt_PT_lemma_freq.csv(12-01 밤 다시 셈, 이탈리아어와 같은 방식): 포르투갈 제작 작품 대사 176편(파일 288개, 155만 낱말)을
문장 속에서 기본형으로 세고(접어는 떼어 따로), 전치사+관사 축약형은 전치사 하나로, 가짜 기본형은 고치고(pt_PT_lemma_fix.json),
고유명사(60% 넘게 이름으로 잡힌 것)·감탄사·한 글자 잡음·자막 찌꺼기·5회 미만은 뺀 표 전부(자르지 않음). 분모 = 이 표의 합.
회화 = 남성판 묶음 65편. 같은 규칙으로 기본형에 맞춘다. {name}·등장인물 이름은 뺀다."""
import csv, json, re, sys
from collections import Counter
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
sys.path.insert(0, str(Path.home() / 'talkverse/vi/tools/freq'))
from rd_pt import rd  # noqa: E402
import cliff_levels as CL  # noqa: E402

rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
f = [int(r['freq']) for r in rows]
words = [r['word'] for r in rows]
FIX = json.load(open(ROOT / 'data/cliff/pt_PT_lemma_fix.json', encoding='utf-8'))
CONTR = {}
for prep, forms in {'de': 'do da dos das dum duma duns dumas deste desta destes destas desse dessa desses dessas daquele daquela daqueles daquelas disto disso daquilo daqui daí dali donde doutro doutra',
                    'em': 'no na nos nas num numa nuns numas neste nesta nestes nestas nesse nessa nesses nessas naquele naquela naqueles naquelas nisto nisso naquilo nele nela neles nelas noutro noutra',
                    'a': 'ao aos à às àquele àquela àqueles àquelas àquilo', 'por': 'pelo pela pelos pelas', 'para': 'pra pro'}.items():
    for x in forms.split():
        CONTR[x] = prep
BASE = {'a': 'o', 'os': 'o', 'as': 'o', 'uma': 'um', 'uns': 'um', 'umas': 'um', 'la': 'o', 'lo': 'o', 'los': 'o', 'las': 'o', 'tá': 'estar', 'tás': 'estar', 'tou': 'estar', 'tava': 'estar',
        'minha': 'meu', 'tua': 'teu', 'sua': 'seu', 'nossa': 'nosso', 'vossa': 'vosso', 'esta': 'este', 'essa': 'esse', 'aquela': 'aquele', 'ela': 'ele', 'elas': 'ele', 'eles': 'ele',
        'obrigada': 'obrigado', 'senhora': 'senhor', 'okay': 'ok'}
SOUNDS = set('ah eh oh ih uh hum hmm hm ha he hã ahn uau ei ai ui psst sh shh ahh ohh mm mmm'.split())   # 표에서 뺀 감탄 소리
CLT = r"(?:me|te|se|lhe|lhes|nos|vos|o|a|os|as|lo|la|los|las|no|na|nas)"
FUT = r"(?:ei|ás|á|emos|eis|ão|ia|ias|íamos|íeis|iam)"
ACC = str.maketrans('áâêéíóô', 'aaeeioo')


def split_clitics(s):
    s = re.sub(rf"\b(\w+)-({CLT})-({FUT})\b", lambda m: f"{m.group(1)}{m.group(3)} {m.group(2)}", s, flags=re.I)
    s = re.sub(r"\b(\w*[áâêéíóô])-(l[oa]s?)\b", lambda m: f"{m.group(1)[:-1]}{m.group(1)[-1].translate(ACC)}r {m.group(2)[1:]}", s, flags=re.I)
    return re.sub(rf"\b(\w+)-({CLT})\b", r"\1 \2", s, flags=re.I)


def norm(l, pos):
    if l in CONTR and (pos in ('ADP', 'DET', 'SCONJ') or l not in ('nos', 'no', 'na', 'nas')):
        return CONTR[l]
    if ' ' in l:
        l = l.split()[0]
    if l == 'a' and pos in ('ADP', 'SCONJ'):
        return 'a'
    return BASE.get(l) or FIX.get(l, l)


def levels_1201(g):
    """12-01 방식(L2·L3·L4 = 나머지의 60·70·80%). 공용 도구는 12-02 에 vi 방식(30·60% + 1,200개)으로 바뀌었다."""
    a, b = CL.ends(g, 0, [55, 60])
    (l1,) = CL.ends(g, b, [55])
    return list(zip(['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4'], [a, b, l1] + CL.ends(g, l1, [60, 70, 80])))


lv = levels_1201(f)
NAMES = [n for n, _ in lv]
E_ = [e for _, e in lv]
tot = sum(f)
table, prev = [], 0
for n, e in lv:
    sh = sum(f[prev:e]) / tot * 100
    table.append({'level': n, 'from': prev + 1, 'to': e, 'words': e - prev, 'share': round(sh, 2),
                  'cum': round(sum(f[:e]) / tot * 100, 2), 'per100': round(sh / (e - prev) * 100, 2)})
    prev = e
variants = {f'위 {k:,}개로 자름': [e for _, e in levels_1201(f[:k])] for k in (5000, 2000)}
# 사용자가 고를 안: 모집단(표 전부·3,000·2,500·2,000) × 끊는 법(12-02 vi 방식 · 12-01 방식)
options = [{'pop': k or len(f), 'method': m, 'ends': [e for _, e in fn(f[:k] if k else f)]} for k in (None, 3000, 2500, 2000) for m, fn in (('vi_1202', CL.levels), ('1201', levels_1201))]

# ── 회화 ──
rank = {w: i + 1 for i, w in enumerate(words)}
nlp = spacy.load('pt_core_news_md', disable=['parser', 'ner'])
d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8'))
eps = d if isinstance(d, list) else d.get('dialogues') or d.get('episodes')
eps = [x for x in eps if x.get('kind') != 'new']   # 옛 회화만(새 회화 100편은 data/review/new_1203 에서 따로 셈)
cast = {n.lower() for e in eps for v in e.get('speakers', {}).values() for n in re.findall(r'[^\W\d_]+', v.replace('{name}', ''))}
lines = []
for e in eps:
    for t in e['turns']:
        rs = []
        for tok in nlp(split_clitics(t['tl'].replace('{name}', ' '))):
            low = tok.text.lower()
            if tok.is_space or tok.pos_ in ('PUNCT', 'SYM') or not re.fullmatch(r"[a-záàâãéêíóôõúüç]+(?:-[a-záàâãéêíóôõúüç]+)*", low) or low in cast or low in SOUNDS:
                continue
            cands = [norm(tok.lemma_.lower(), tok.pos_), norm(low, tok.pos_)]
            if tok.pos_ == 'PROPN' and not any(c in rank for c in cands):
                continue  # 표에서 뺀 이름·지명은 회화에서도 세지 않는다
            k = min(cands, key=lambda c: rank.get(c, 99999))
            rs.append((rank.get(k, 99999), k))
        if rs:
            lines.append((e['region'], rs))
alltok = [x for _, rs in lines for x in rs]
seen = {w for _, w in alltok}


def cover(tk, ln, ns):
    return ([round(sum(r <= n for r, _ in tk) / len(tk) * 100, 1) for n in ns],
            [round(sum(all(r <= n for r, _ in rs) for rs in ln) / len(ln) * 100, 1) for n in ns])


prev = 0
kn, fl = cover(alltok, [rs for _, rs in lines], E_)
for row, k, fu in zip(table, kn, fl):
    e = row['to']
    row['known'], row['full_lines'] = k, fu
    row['in_dialogue'] = round(sum(w in seen for w in words[prev:e]) / (e - prev) * 100, 1)
    prev = e
STEPS = [100, 200, 300, 500, 700, 1000, 1500, 2000, 2500, E_[-1]]
stages, steps = [], []
k, fu = cover(alltok, [rs for _, rs in lines], STEPS)
steps.append({'stage': '전체', 'known': k, 'full': fu})
for reg in sorted({r for r, _ in lines}):
    tk = [x for r, rs in lines if r == reg for x in rs]
    ln = [rs for r, rs in lines if r == reg]
    k, fu = cover(tk, ln, E_)
    stages.append({'stage': reg, 'episodes': sum(e['region'] == reg for e in eps), 'tokens': len(tk), 'known': k, 'full': fu})
    k, fu = cover(tk, ln, STEPS)
    steps.append({'stage': reg, 'known': k, 'full': fu})
curve = [round(sum(r <= n for r, _ in alltok) / len(alltok) * 100, 2) for n in range(1, E_[-1] + 1)]
beyond = Counter(w for r, w in alltok if r > E_[-1])

ko = {r['word']: r['ko'].strip() for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_pt_top.csv', encoding='utf-8-sig'))}
for r in csv.DictReader(open(ROOT / 'data/freq/ko_fill_pt_PT.csv', encoding='utf-8')):
    if not ko.get(r['word']):
        ko[r['word']] = r['ko'].strip()
out = {
    'lang': 'pt-PT', 'table_words': len(f), 'table_tokens': tot, 'works': 176, 'files': 288, 'alpha_tokens': 1549652,
    'ends': E_, 'levels': table, 'variants': variants, 'options': options,
    'dialogue': {'episodes': len(eps), 'lines': len(lines), 'tokens': len(alltok), 'stages': stages,
                 'beyond_L4_types': len(beyond), 'beyond_L4_top': beyond.most_common(40)},
    'steps_at': STEPS, 'steps': steps, 'dialogue_curve': curve,
    'freq': f[:8000],
    'words': [[w, rd(w), ko.get(w, '') if ko.get(w, '') != '-' else '', int(w in seen)] for w in words[:E_[-1]]],
}
json.dump(out, open(ROOT / 'data/review/cliff_levels_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
for r in table:
    print(r)
print('표', len(f), '· 자른 표:', variants, '· 회화', len(eps), '편', len(lines), '줄', len(alltok), '낱말 · L4 밖', len(beyond))
for s in stages:
    print(s)
print(steps[0])
print(beyond.most_common(30))
print('뜻 없음', sum(1 for w in out['words'] if not w[2]), '/', E_[-1])
