#!/usr/bin/env python3
"""「포르투갈어 절벽구간과 진행률」 페이지(베트남어 페이지와 같은 구획·표·그래프 — 사용자 2026-12-02).
  ~/.venvs/pt_nlp/bin/python tools/progress_pt.py [모집단=2500] → data/review/cliff_progress_pt.html (아티팩트로 올린다)
구간은 사용자 확정(12-03): 위 2,500개 모집단 · vi 방식 · L0 하나.
차례: ① 레벨의 뜻과 회화 목표 ② 레벨별 낱말 목표 ③ 구간 표·끊는 법·구간별 특징·고를 안 ④ 그래프 3개 ⑤ 낱말 목록."""
import csv, datetime, html, json, re, sys
from collections import Counter
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools')); sys.path.insert(0, str(Path.home() / 'talkverse/vi/tools/freq'))
from rd_pt import rd  # noqa: E402
import cliff_levels as CL  # noqa: E402

POP = int(sys.argv[1]) if len(sys.argv) > 1 else 2500
e = html.escape
fmt = lambda n: f'{n:,}'
src = (ROOT / 'tools/cliff_levels_pt.py').read_text(encoding='utf-8')
ns = {'re': re, 'json': json, 'ROOT': ROOT}
exec(src[src.index('FIX = json.load'):src.index('def levels_1201')], ns)
split_clitics, norm, SOUNDS = ns['split_clitics'], ns['norm'], ns['SOUNDS']
exec(src[src.index('def levels_1201'):src.index('lv = levels_1201(f)')], {'CL': CL, **ns}, ns)
levels_1201 = ns['levels_1201']
rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
FULL = [int(r['freq']) for r in rows]
f = FULL[:POP]; words = [r['word'] for r in rows]
lv = CL.levels(f); ENDS = [x for _, x in lv]; END = ENDS[-1]
if len(ENDS) == 5:  # vi 공용 모듈이 L0A·L0B 를 L0 하나로 합침(12-03) — 옛 6칸 자리에 맞춰 L0 끝을 두 번 둔다
    ENDS = [ENDS[0]] + ENDS
T = CL.table(f)
LV = ['L0', 'L1', 'L2', 'L3', 'L4']
BAND = {'L0': (0, ENDS[1]), 'L1': (ENDS[1], ENDS[2]), 'L2': (ENDS[2], ENDS[3]), 'L3': (ENDS[3], ENDS[4]), 'L4': (ENDS[4], ENDS[5])}
col = {'L0': 'c0', 'L0A': 'c0', 'L0B': 'c1', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', 'L4': 'c6', '밖': 'c4'}
rank = {w: i + 1 for i, w in enumerate(words)}
ko = {r['word']: r['ko'].strip() for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_pt_top.csv', encoding='utf-8-sig'))}
for r in csv.DictReader(open(ROOT / 'data/freq/ko_fill_pt_PT.csv', encoding='utf-8')):
    if not ko.get(r['word']): ko[r['word']] = r['ko'].strip()
# 제외(지우지 않고 표시): 음향 자막 낱말, 영어·외국어 찌꺼기
EXCL = {w: '음향 자막으로 제외' for w in ('música', 'som', 'ruído', 'riso', 'aplauso')}
EXCL.update({w: '영어·외국어 표기로 제외' for w in ('ok', 'baza', 'tuga', 'er', 'iá', 'dà', 'mister', 'miss', 'sir', 'yes', 'no_', 'man')})
excluded = lambda w: EXCL.get(w)
level_of = lambda r: next((l for l in LV if BAND[l][0] < r <= BAND[l][1]), '밖')

nlp = spacy.load('pt_core_news_md', disable=['parser', 'ner'])
OKW = re.compile(r"[a-záàâãéêíóôõúüç]+(?:-[a-záàâãéêíóôõúüç]+)*")


def toks(text, cast=()):
    out = []
    for tok in nlp(split_clitics(text.replace('{name}', ' '))):
        low = tok.text.lower()
        if tok.is_space or tok.pos_ in ('PUNCT', 'SYM') or not OKW.fullmatch(low) or low in cast or low in SOUNDS: continue
        cands = [norm(tok.lemma_.lower(), tok.pos_), norm(low, tok.pos_)]
        if tok.pos_ == 'PROPN' and not any(c in rank for c in cands): continue
        k = min(cands, key=lambda c: rank.get(c, 99999)); out.append((k, rank.get(k, 99999)))
    return out


d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8'))
eps = d if isinstance(d, list) else d.get('dialogues') or d.get('episodes')
eps = [x for x in eps if x.get('kind') != 'new']   # 옛 회화만(새 회화 100편은 data/review/new_1203 에서 따로 셈)
cast = {n.lower() for x in eps for v in x.get('speakers', {}).values() for n in re.findall(r'[^\W\d_]+', v.replace('{name}', ''))}
# 옛 회화 분류(vi 기준): 낱말의 90% 이상을 알고 그 레벨 밖 낱말이 4종류 이하, 그 레벨 구간 낱말을 L2 는 3종류·L3 는 4종류 이상 쓰는 편만 L1~L3 에 남기고 나머지는 L4.
NEED = {'L1': 1, 'L2': 3, 'L3': 4}
cls, eptok = {}, {}
for x in eps:
    tk = [t for turn in x['turns'] for t in toks(turn['tl'], cast)]; eptok[x['id']] = tk; lvl = 'L4'
    for l in ('L1', 'L2', 'L3'):
        end = BAND[l][1]
        known = sum(r <= end for _, r in tk) / max(len(tk), 1)
        beyond = len({w for w, r in tk if r > end}); own = len({w for w, r in tk if BAND[l][0] < r <= end})
        if known >= 0.90 and beyond <= 4 and own >= NEED[l]: lvl = l; break
    cls[x['id']] = lvl
json.dump(cls, open(ROOT / 'data/review/cliff_classify_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
N = Counter(cls.values())
l0s = [x for st in json.load(open(ROOT / 'assets/data/sentences/l0_sentences_pt.json', encoding='utf-8'))['sets'] for x in st['sentences']]
l0seen = {w for x in l0s for w, _ in toks(x['tl'])}
seen = {l: {w for i, tk in eptok.items() if cls[i] == l for w, _ in tk} for l in LV}
allseen = set().union(*seen.values()) | l0seen
alltok = [t for tk in eptok.values() for t in tk]
audio = set(json.load(open(ROOT / 'data/tts/audio_pt.json', encoding='utf-8')).get('episodes', {}).keys()) if (ROOT / 'data/tts/audio_pt.json').exists() else set()
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', 40), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', 30),
        'L3': ('일상 회화 가능', '장면 회화(12~16줄)', 40), 'L4': ('원하는 분야의 이야기 가능', '다섯 주제로 나눔', None)}
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{min(a / b * 100 if b else 0, 100):.0f}%"></span></div><span class="mv">{a}/{b} · {(a / b * 100 if b else 0):.0f}%</span>'
dot = lambda l: f'<span class="dot {col[l]}"></span>'

# ① 레벨의 뜻과 회화 목표
r1 = ''
for l in LV:
    g = GOAL[l]
    if l == 'L0':
        r1 += f'<tr><th>{dot(l)}L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 {len(l0s)}개</td><td class="m">—</td><td class="tx">녹음 200문장(남·여)</td></tr>'
    else:
        goal = meter(0, g[2], col[l]) if g[2] else '—'
        r1 += f'<tr><th>{dot(l)}{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{N[l]}편<span class="sub">옛 {N[l]} · 새 0</span></td><td class="m">{goal}</td><td class="tx">녹음 {N[l]}편</td></tr>'
# ② 레벨별 낱말 목표
r2, cum = '', set(l0seen)
for l in LV:
    a, b = BAND[l]; ws = words[a:b]; learn = [w for w in ws if not excluded(w)]; cum |= seen[l]
    upto = sum(w in cum for w in learn); anyw = sum(w in allseen for w in learn); goal = round(len(learn) * 0.95)
    now = f'문장 {len(l0s)}개' if l == 'L0' else f'{N[l]}편'
    plan = now if l == 'L0' else (f'{N[l]}편<span class="sub">그대로</span>' if l == 'L4' else f'{N[l] + GOAL[l][2]}편<span class="sub">옛 {N[l]} + 새 {GOAL[l][2]}</span>')
    if l == 'L4':
        r2 += f'<tr><th>{dot(l)}{l}</th><td>{now}</td><td>{plan}</td><td>{fmt(len(learn))}</td><td>{len(ws) - len(learn)}</td><td>—</td><td class="m"><span class="mv">{upto}개 · 목표 없음</span></td><td>—</td><td class="m">{meter(anyw, len(learn), col[l])}</td></tr>'
    else:
        r2 += f'<tr><th>{dot(l)}{l}</th><td>{now}</td><td>{plan}</td><td>{fmt(len(learn))}</td><td>{len(ws) - len(learn)}</td><td>{fmt(goal)}</td><td class="m">{meter(upto, goal, col[l])}</td><td>{max(goal - upto, 0)}</td><td class="m">{meter(anyw, len(learn), col[l])}</td></tr>'
# ③ 구간 표
tot = sum(f)
bars_n = ''.join(f'<span class="{col[t["level"]]}" style="flex:{t["words"]}" title="{t["level"]}"></span>' for t in T)
bars_s = ''.join(f'<span class="{col[t["level"]]}" style="flex:{t["share"]}" title="{t["level"]}"><b>{t["level"]}</b></span>' for t in T) + f'<span class="rest" style="flex:{100 - T[-1]["cum"]:.1f}"></span>'
r3 = ''
for t in T:
    kn = sum(r <= t['to'] for _, r in alltok) / len(alltok) * 100
    r3 += f'<tr><th>{dot(t["level"])}{t["level"]}</th><td>{fmt(t["from"])}~{fmt(t["to"])}위</td><td>{fmt(t["words"])}</td><td>{t["share"]:.1f}%p</td><td>{t["cum"]:.1f}%</td><td>{t["per100"]:.1f}</td><td class="grp">{kn:.1f}%</td></tr>'
FEAT = {'L0': ('말의 뼈대', '관사·전치사·대명사와 ser·estar·ter·ir 같은 기본 동사, 부정·대답. 「자주 쓰는 문장」으로 배우는 범위입니다.'),
        'L1': ('기본 동사·형용사', '날마다 쓰는 동작, 가족·시간·사람을 가리키는 말, 기분을 말하는 낱말.'),
        'L2': ('생활 낱말', '집·일·몸·감정을 말하는 낱말과 자주 쓰는 부사.'),
        'L3': ('장면 낱말', '직업·장소·사건처럼 장면이 정해져야 나오는 낱말. 한 편에 한두 번만 나옵니다.'),
        'L4': ('분야 낱말', '분야에 들어가야 쓰는 낱말. 등장 횟수가 적어 순위가 우연에 가깝습니다.')}
rf = ''
for t in T:
    a, b = t['from'] - 1, t['to']; hi, lo = FULL[a], FULL[b - 1]
    pick = [w for w in words[a:b] if not excluded(w) and len(w) > 2 and ko.get(w)]
    step = max(len(pick) // 8, 1); ex = ' · '.join(pick[::step][:8])
    rf += f'<tr><th>{dot(t["level"])}{t["level"]}</th><td class="tx"><b>{FEAT[t["level"]][0]}</b></td><td class="tx">{FEAT[t["level"]][1]} 낱말 하나가 {fmt(hi)}~{fmt(lo)}번 나옵니다.</td><td class="tx" lang="pt">{e(ex)}</td></tr>'
opts = ''
for name, k in (('표 전부 ' + fmt(len(FULL)) + '개', None), ('위 3,000개', 3000), ('위 2,500개', 2500), ('위 2,000개', 2000)):
    g = FULL[:k] if k else FULL
    for i, (m, fn) in enumerate((('12-02 vi 방식', CL.levels), ('12-01 방식', levels_1201))):
        mark = ' ← 이 페이지' if (k or len(FULL)) == POP and i == 0 else ''
        opts += f'<tr><th>{name if i == 0 else ""}</th><td class="tx">{m}{mark}</td>' + ''.join(f'<td>{fmt(x)}</td>' for _, x in fn(g)) + f'<td>{(sum(g) / sum(FULL) * 100):.1f}%</td></tr>' if i == 0 else f'<tr><th></th><td class="tx">{m}</td>' + ''.join(f'<td>{fmt(x)}</td>' for _, x in fn(g)) + '<td></td></tr>'


# ④ 그래프(가로축 = 모집단 끝까지, 최대 3,000)
def svg(label, start, cuts, tail):
    W, H, L, R, Tp, B = 720, 300, 44, 706, 16, 266
    xmax = min(3000, len(f)); base = sum(f[start:])
    X = lambda r: L + (r - start - 1) / (xmax - start - 1) * (R - L); Y = lambda v: B - v / 100 * (B - Tp)
    cum, s = [], 0
    for i in range(start, xmax):
        s += f[i]; cum.append(s / base * 100)
    pts = [(X(start + 1 + i), Y(v)) for i, v in enumerate(cum)]
    o = f'<svg viewBox="0 0 {W} {H}" role="img" aria-label="{label}">'
    for v in (0, 20, 40, 60, 80, 100):
        o += f'<line x1="{L}" x2="{R}" y1="{Y(v):.1f}" y2="{Y(v):.1f}" class="g"/><text x="38" y="{Y(v) + 4:.1f}" class="ax" text-anchor="end">{v}%</text>'
    prev = start
    for i, (c, end) in enumerate(cuts + [(tail, xmax)]):
        if end <= prev: continue
        seg = pts[prev - start:end - start]
        if not seg: continue
        poly = f'{seg[0][0]:.1f},{B:.1f} ' + ' '.join(f'{x:.1f},{y:.1f}' for x, y in seg) + f' {seg[-1][0]:.1f},{B:.1f}'
        o += f'<polygon points="{poly}" fill="var(--{c})" opacity=".8"/>'
        if i < len(cuts):
            x, v = seg[-1][0], cum[end - start - 1]
            o += f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{Y(v) - 22 - (i % 2) * 12:.1f}" y2="{B:.1f}" class="cut"/><text x="{x:.1f}" y="{Y(v) - 26 - (i % 2) * 12:.1f}" class="ax" text-anchor="middle">{fmt(end)}위 · {v:.0f}%</text>'
        prev = end
    o += '<polyline points="' + ' '.join(f'{x:.1f},{y:.1f}' for x, y in pts) + '" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    for r in [start + 1] + [x for x in (1000, 2000, 3000) if start + 150 < x <= xmax] + ([xmax] if xmax % 1000 else []):
        o += f'<text x="{X(r):.1f}" y="288" class="ax" text-anchor="middle">{fmt(r)}위</text>'
    return o + '</svg>'


leg = lambda items: '<div class="leg">' + ''.join(f'<span><span class="dot {c}"></span>{n}</span>' for c, n in items) + '</div>'
g1 = svg('L0 포함', 0, [('c0', ENDS[0]), ('c1', ENDS[1])], 'c4')
g2 = svg('L0 제외', ENDS[1], [('c2', ENDS[2])], 'c4')
g3 = svg('L0·L1 제외', ENDS[2], [('c3', ENDS[3]), ('c5', ENDS[4]), ('c6', ENDS[5])], 'c4')
s01 = sum(f[:ENDS[1]]) / tot * 100; s2 = sum(f[:ENDS[2]]) / tot * 100


# ⑤ 낱말 목록
def tile(i):
    w = words[i]; x = excluded(w)
    if x: return f'<li class="x"><span class="rk">{i + 1}</span><span class="vi" lang="pt">{e(w)}</span><span class="ko">{x}</span></li>'
    k = ko.get(w, ''); k = '' if k == '-' else k
    return f'<li><span class="rk">{i + 1}</span><span class="vi" lang="pt">{e(w)}</span><span class="rd">{e(rd(w))}</span><span class="ko">{e(k)}</span></li>'


lists, prev, nex, nomean = '', 0, 0, 0
for name, end in lv:
    ws = words[prev:end]; ex = sum(1 for w in ws if excluded(w)); nex += ex
    nomean += sum(1 for w in ws if not excluded(w) and ko.get(w, '') in ('', '-'))
    sm = f'{fmt(prev + 1)}~{fmt(end)}위 · 학습 {fmt(len(ws) - ex)}개' + (f' · 제외 {ex}개' if ex else '')
    lists += f'<details class="lv"><summary>{dot(name)}<b>{name}</b><span class="sm">{sm}</span></summary><ul class="tiles">' + ''.join(tile(i) for i in range(prev, end)) + '</ul></details>'
    prev = end
out_n = len(FULL) - END
lists += f'<details class="lv"><summary><span class="dot c4"></span><b>학습범위 밖</b><span class="sm">{fmt(END + 1)}위~ · {fmt(out_n)}개 · 지우지 않고 둠(앞 400개만 보임)</span></summary><ul class="tiles">' + ''.join(f'<li class="x"><span class="rk">{i + 1}</span><span class="vi" lang="pt">{e(words[i])}</span></li>' for i in range(END, min(END + 400, len(FULL)))) + '</ul></details>'

rv_rows = f'<tr><th>{dot("L0")}L0</th><td>문장 {len(l0s)}개</td><td>— (리뷰 없이 게시)</td><td>문장 {len(l0s)}개</td><td class="tx">없음 — 리뷰 없이 게시</td></tr>'
import glob as _g
_N = ROOT / 'data/review/new_1203'
for l, pre in (('L1', 'l1_'), ('L2', 'l2_'), ('L3', 'l3_')):
    n_src = len(_g.glob(f'{_N}/src/{pre}*.txt')); n_fin = len(_g.glob(f'{_N}/final/{pre}*.json'))
    rv_rows += f'<tr><th>{dot(l)}{l}</th><td>{n_src} / {GOAL[l][2]}</td><td>0</td><td>0</td><td class="tx">밑글 {n_src}편 · 바꿔쓰기 모델로 본문 확정 {n_fin}편 — 리뷰 페이지 준비 중</td></tr>'
# 새 회화 구간별 커버률(tools/new_cover_pt.py → cover_src.json · cover_final.json)
_cv = {m: json.load(open(_N / f'cover_{m}.json', encoding='utf-8')) for m in ('src', 'final') if (_N / f'cover_{m}.json').exists()}
cov_rows = ''
for l in ('L0', 'L1', 'L2', 'L3', 'L4'):
    c = [_cv[m]['bands'][l] for m in ('src', 'final') if m in _cv]
    if not c: continue
    a, b = c[0]['range'] if isinstance(c[0]['range'], (list, tuple)) else (None, None)
    cov_rows += f'<tr><th>{dot(l)}{l}</th><td>{c[0]["range"] if a is None else f"{a}~{fmt(b)}"}</td><td>{fmt(c[0]["words"])}</td>' + ''.join(f'<td>{fmt(x["seen"])} · <b>{x["pct"]:.1f}%</b></td>' for x in c) + '</tr>'
_srcfin = {m: (_g.glob(f'{_N}/final/*.json') if m == 'final' else _g.glob(f'{_N}/src/*.txt')) for m in ('src', 'final')}
# 앱 현황(uk 12-03 공지 6655a24e: 무료 범위·화면 언어·음성·낱말 그림·빌드·사용자 결정)
import urllib.request as _u
def _get(url):
    try: return json.load(_u.urlopen(_u.Request(url, headers={'User-Agent': 'curl/8'}), timeout=20))
    except Exception: return None
_nm = lambda t: re.sub(r'\s+', ' ', re.sub(r'[«»"“”]', '', t)).strip()
_am = (_get('https://auth.talkverse.uk/art/pt/audio/manifest') or {}).get('items') or []
_ai = {(x['episode'], int(x['turn']), x['voice']): _nm(x.get('text') or '') for x in _am}
_at = {_nm(x.get('text') or '') for x in _am if x['voice'] == 'm'}
_mb = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8')); _mb = _mb if isinstance(_mb, list) else _mb.get('dialogues') or _mb.get('episodes')
_turns = [(x['id'], t) for x in _mb for t in x['turns']]
_rec = sum(1 for i, t in _turns if _ai.get((i, t['num'], 'm')) == _nm(t['tl']))
_l0rec = sum(1 for x in l0s if _nm(x['tl']) in _at)
_fin = [l for q in _g.glob(f'{_N}/final/*.json') for l in json.load(open(q, encoding='utf-8'))['lines']]
_fc = Counter(l['src'] for l in _fin)
_pics = {x['word'].lower() for x in ((_get('https://auth.talkverse.uk/art/pt/manifest') or {}).get('items') or [])}
_cw = json.load(open(ROOT / 'assets/data/cliff/words_pt.json', encoding='utf-8'))['words']
_pic_rows, _pv = '', 0
for _n, _e in zip(('L0', 'L1', 'L2', 'L3', 'L4'), ENDS[1:]):
    _ws = [x['word'].lower() for x in _cw[_pv:_e]]; _h = sum(w in _pics for w in _ws); _pv = _e
    _pic_rows += f'<tr><th>{dot(_n)}{_n}</th><td>{fmt(len(_ws))}</td><td>{fmt(_h)}</td><td>{fmt(len(_ws) - _h)}</td></tr>'
_uc = json.load(open(ROOT / 'tool/usage_catalog.json', encoding='utf-8'))['pages']
_uf = sum(1 for x in _uc if x['tier'] == 'free')
_trn = len(set(re.findall(r"\btrf?\('([^']+)'", ''.join(open(q, encoding='utf-8').read() for q in _g.glob(str(ROOT / 'lib/**/*.dart'), recursive=True)))))
_st = json.load(open(ROOT / 'data/review/app_status_pt.json', encoding='utf-8'))
app_sec = f"""<section><h2>앱 현황</h2>
<div class="tw"><table><thead><tr><th>항목</th><th style="text-align:left">지금</th></tr></thead><tbody>
<tr><th>회화 — 앱에 든 것</th><td class="tx">회화 {len(_mb)}편 {fmt(len(_turns))}턴(남·여판 — 옛 {sum(1 for x in _mb if x.get('kind') != 'new')} · 새 {sum(1 for x in _mb if x.get('kind') == 'new')}), L1~L4 로 나눔 · L0 문장 {len(l0s)}개(17묶음)</td></tr>
<tr><th>회화 — 새로 쓴 것</th><td class="tx">밑글 {len(_g.glob(f'{_N}/src/*.txt'))}편 · 본문 확정 {len(_g.glob(f'{_N}/final/*.json'))}편 {fmt(len(_fin))}줄(모델 문장 그대로 {_fc['gemma']} · Claude 가 고침 {_fc['gemma_edit']} · 밑글 {_fc['draft']}) · 바꿔쓰기는 89편에서 그만두고(사용자 12-03 밤) 남은 L3 11편은 밑글을 본문으로 확정 · 앱·서버에 넣음(12-03 밤)</td></tr>
<tr><th>무료 범위</th><td class="tx">L0 전부 · L1 절반 · L2~L4 다섯 편씩 · 언어감각 S5 까지 — 잠금은 편을 여는 화면에서</td></tr>
<tr><th>화면 목록</th><td class="tx">{len(_uc)}개(무료 {_uf} · 이용권 {len(_uc) - _uf}) · 시험 화면은 과정 안 레벨 시험으로 따로 세지 않음</td></tr>
<tr><th>화면 언어</th><td class="tx">지금 한국어 1개 · 화면 문구 약 {fmt(_trn)}개 · {_st['ui']}</td></tr>
<tr><th>음성</th><td class="tx">녹음 있는 줄: 회화 {fmt(_rec)}턴 · L0 {_l0rec}문장(남·여) / 기기 음성: 회화 {fmt(len(_turns) - _rec)}턴(학습자 이름 자리) · 낱말·여행 표현·언어감각 / 녹음 대기: 새 회화 {fmt(len(_fin))}줄(음성 작업은 멈춤 중 — 그동안 기기 음성)</td></tr>
<tr><th>마지막 빌드</th><td class="tx">{_st['build']}</td></tr>
</tbody></table></div>
<h2 style="margin-top:22px">낱말 그림 — 절벽 단어 L0~L4</h2>
<div class="tw"><table><thead><tr><th>구간</th><th>낱말</th><th>그림 있음</th><th>그림 없음</th></tr></thead><tbody>{_pic_rows}</tbody></table></div>
<h2 style="margin-top:22px">사용자가 정할 것</h2><ul>{''.join(f'<li>{html.escape(x)}</li>' for x in _st['decide'])}</ul></section>"""
now = datetime.datetime.now()
CSS = '''<style>
/* 배치: 위에 레벨의 뜻·낱말 목표, 그 아래 「낱말 수 대 덮는 몫」 두 줄 막대와 구간 표, 그래프 세 장, 구간별 낱말 타일(베트남어 페이지와 같은 틀) */
:root{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;
--c0:#d9363e;--c1:#e07a1c;--c2:#b58a00;--c3:#1f8a6b;--c4:#7d8a94;--c5:#2f6fb5;--c6:#7a55b8;--rest:#cfd6d3;
--kr:"Noto Sans KR",system-ui,sans-serif;--vi:"Noto Sans","Noto Sans KR",system-ui,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}
body{background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.65;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
main{max-width:920px;margin:0 auto;display:flex;flex-direction:column;gap:28px}
h1{font-size:28px;font-weight:900;margin:0;text-wrap:balance}
h2{font-size:18px;font-weight:700;margin:0 0 10px}
p{margin:0;max-width:62ch} .mut{color:var(--mut)}
.c0{background:var(--c0)}.c1{background:var(--c1)}.c2{background:var(--c2)}.c3{background:var(--c3)}.c4{background:var(--c4)}.c5{background:var(--c5)}.c6{background:var(--c6)}.rest{background:var(--rest)}
.bars{display:grid;grid-template-columns:auto 1fr;gap:10px 12px;align-items:center}
.bars .lab{font-size:13px;color:var(--mut);white-space:nowrap}
.bar{display:flex;height:34px;border-radius:6px;overflow:hidden;gap:2px;min-width:0}
.bar span{display:flex;align-items:center;justify-content:center;min-width:3px}
.bar b{color:#fff;font-size:12px;font-weight:700}
.dot{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:7px}
.tw{overflow-x:auto}
table{border-collapse:collapse;width:100%;min-width:640px;font-variant-numeric:tabular-nums}
th,td{padding:8px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}
thead th{font-size:12px;color:var(--mut);font-weight:500;vertical-align:bottom;white-space:normal}
tbody th,th:first-child{text-align:left} tbody th{font-weight:700}
.grp{border-left:1px solid var(--line)}
td.tx{text-align:left;white-space:normal;min-width:120px}.sub{display:block;font-size:11.5px;color:var(--mut)}
td.m{text-align:left;min-width:150px}.mt{height:8px;background:var(--rest);border-radius:4px;overflow:hidden}.mt span{display:block;height:8px}.mv{font-size:12px;color:var(--mut)}
.note{border:1px solid var(--c1);border-radius:8px;padding:10px 12px;background:var(--card)}
.lv{border-top:1px solid var(--line);padding:10px 0}
summary{cursor:pointer;display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;font-size:16px}
summary:focus-visible{outline:2px solid var(--c3);outline-offset:3px}
.sm{font-size:13px;color:var(--mut)}
.tiles{list-style:none;margin:12px 0 4px;padding:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(104px,1fr));gap:8px}
.tiles li{background:var(--card);border:1px solid var(--line);border-radius:6px;padding:7px 8px;display:flex;flex-direction:column;min-width:0}
.rk{font-size:10px;color:var(--mut);font-variant-numeric:tabular-nums}
.vi{font-family:var(--vi);font-weight:600;font-size:17px;line-height:1.3;overflow-wrap:anywhere}
.rd{font-size:12px;color:var(--mut)} .ko{font-size:12px;overflow-wrap:anywhere}
svg{width:100%;height:auto;display:block}.g{stroke:var(--line);stroke-width:1}.cut{stroke:var(--fg);stroke-width:1;stroke-dasharray:3 3}.ax{fill:var(--mut);font-size:11px;font-family:var(--kr)}.leg{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:13px;margin:8px 0 0}.fig{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:12px}.tiles li.x{opacity:.55;border-style:dashed}.tiles li.x .vi{text-decoration:line-through;text-decoration-thickness:1px}</style>'''
E4 = ' · '.join(f'{n} ~{fmt(x)}' for n, x in (('L1', ENDS[2]), ('L2', ENDS[3]), ('L3', ENDS[4]), ('L4', ENDS[5])))
page = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>포르투갈어 절벽구간과 진행률</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
{CSS}</head><body><main>
<header><h1>포르투갈어 절벽구간과 진행률</h1>
<p class="note" style="margin:10px 0"><b>{html.escape(_st["top_conv"])}</b><br><b>{html.escape(_st["top_build"])}</b></p>
<p class="mut">{now.year}년 {now.month}월 {now.day}일 {now:%H:%M} 기준입니다. 절벽구간 다섯 단계(L0 1~{fmt(ENDS[1])}위 · {E4}위, 기본형 단위)로 회화와 낱말이 어디까지 됐는지 정리했고, 아래쪽에 구간을 끊은 방법과 그래프, 낱말 목록을 붙였습니다. 회화는 유럽 포르투갈어 {len(eps)}편입니다.</p>
<p class="note" style="margin-top:10px"><b>구간 확정(사용자 12-03)</b>: 위 {fmt(POP)}개를 모집단으로 · 베트남어 방식, L0 는 하나로 합침.</p></header>
{app_sec}
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>{r1}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 {len(eps)}편은 문법 단계를 먼저 정하고 쓴 것이라, 쓸 만한 편만 L1~L3에 남기고 나머지는 L4에 두었습니다. 남긴 기준은 베트남어와 같습니다. 낱말의 90% 이상을 알고 그 레벨 밖 낱말이 4종류 이하이면서, 그 레벨 구간의 낱말을 L2는 3종류 이상, L3는 4종류 이상 쓰는 편입니다. L1~L3의 나머지는 절벽구간 낱말에 맞춰 새로 씁니다. 목표 편 수(L1 40 · L2 30 · L3 40)는 기준일 뿐이라 조금 적거나 많아도 됩니다. 앱 홈은 정규과정(언어감각 → L0 → 회화 L1~L4 → 절벽 단어) 차례로 바뀌었습니다(다음 빌드부터 보임).</p></section>
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{r2}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 가운데 실제로 한 번이라도 본 낱말 수입니다. 목표는 학습 낱말의 95%입니다. 「더 넣을 낱말」이 목표까지 남은 수이고, 새 회화로 채웁니다. L4는 주제별로 골라 배우는 단계라 낱말 목표를 두지 않습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 회화에든 나오는 낱말 수입니다. 뜻풀이가 아직 없는 학습 낱말이 {fmt(nomean)}개 있습니다.</p></section>
<section><h2>새 회화 리뷰 진행</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>쓴 편 / 목표</th><th>사용자 리뷰 마친 편</th><th>앱에 넣은 편</th><th style="text-align:left">리뷰 페이지</th></tr></thead><tbody>{rv_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">새 회화는 Claude 가 밑글 {len(_g.glob(f'{_N}/src/*.txt'))}편(L1 {len(_g.glob(f'{_N}/src/l1_*.txt'))} · L2 {len(_g.glob(f'{_N}/src/l2_*.txt'))} · L3 {len(_g.glob(f'{_N}/src/l3_*.txt'))})을 쓰고, 바꿔쓰기 모델이 줄마다 바꿔 말한 문장에서 본문을 골랐습니다. 줄마다 「모델 문장 그대로 · 모델 문장을 Claude 가 고침 · 밑글」 셋 중 하나로 표시합니다(핵심 표현이나 구간 낱말을 잃었거나 레벨 밖 낱말이 생긴 변형은 Claude 가 고쳐 살림). 아직 바꿔 쓰지 않은 편은 밑글로 셉니다. 앱·음성에는 아직 넣지 않았습니다. L0 문장은 사용자 지시(12-02)로 리뷰 없이 바로 앱에 넣었습니다.</p>
<h2 style="margin-top:22px">구간별 커버률 — L0 문장 + 남긴 옛 회화 + 새 회화</h2>
<div class="tw"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>학습 낱말</th><th>밑글로 만난 낱말</th><th>확정 본문으로 만난 낱말</th></tr></thead><tbody>{cov_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">목표는 L1~L3 각 95%입니다. L3는 새 회화 37편만으로는 모자라 보충 편이 필요합니다(사용자 결정 대기). L4는 주제별 회화로 채웁니다.</p></section>
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>구간 — L0 · L1 · L2 · L3 · L4</h2>
<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">{bars_n}</div><span class="lab">덮는 몫</span><div class="bar">{bars_s}</div></div>
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {len(eps)}편에서 아는 낱말(누적)</th></tr></thead><tbody>{r3}</tbody></table></div>
<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{rf}</tbody></table></div>
<p class="mut" style="margin-top:10px">학습 범위는 1~{fmt(END)}위이고, 그 뒤는 학습범위 밖입니다.</p>
<p class="mut" style="margin-top:6px">끊는 법: L0는 1~{ENDS[1]}위로 전체의 {s01:.0f}%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60%까지를 덮는 몫이 같게 둘로 나눈 것. L4는 그 뒤 낱말 1,200개. 「전체」는 빈도순 위 {fmt(POP)}개 낱말의 등장 횟수 합입니다.</p>
<p class="mut" style="margin-top:10px">12-01 방식은 L2 · L3 · L4를 나머지의 60 · 70 · 80%에서 끊습니다. 견줄 값: 베트남어 93 · 120 · 525 · 879 · 1,688 · 2,888(12-02 방식), 이탈리아어 38 · 51 · 259 · 847 · 1,075 · 1,389(위 2,500개, 12-01 방식). 빈도표는 포르투갈 제작 작품 176편의 대사 약 155만 낱말을 기본형으로 센 것이고, 5회 이상 나온 기본형이 {fmt(len(FULL))}개입니다.</p></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2><div class="fig">{g1}{leg([('c0', 'L0'), ('c4', '그 뒤')])}</div>
<p class="mut" style="margin-top:8px">세로는 전체 대사에서 차지하는 누적 몫입니다. 낱말 {ENDS[1]}개가 {s01:.0f}%를 덮습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {ENDS[1] + 1}위부터 남은 낱말로</h2><div class="fig">{g2}{leg([('c2', 'L1'), ('c4', '그 뒤')])}</div>
<p class="mut" style="margin-top:8px">L0가 덮는 {s01:.0f}%를 빼고 남은 {100 - s01:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {ENDS[2]}위가 L1의 끝입니다.</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {ENDS[2] + 1}위부터 남은 낱말로</h2><div class="fig">{g3}{leg([('c3', 'L2'), ('c5', 'L3'), ('c6', 'L4'), ('c4', '학습범위 밖')])}</div>
<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {s2:.0f}%를 빼고 남은 {100 - s2:.0f}%를 100%로 놓았습니다. 30%와 60%에서 끊어 L2 · L3가 되고, 그 뒤 1,200개가 L4입니다.</p></section>
<section><h2>낱말 목록 — {fmt(END)}위가 기준</h2>
<p class="mut">학습 범위 안에서 가르치지 않을 낱말 {nex}개는 지우지 않고 「○○로 제외」라고 적었고, {fmt(END + 1)}위부터는 「학습범위 밖」으로 두었습니다. 제외 표시는 음향 자막 낱말과 영어·외국어 표기를 고른 것뿐이라, 12세 기준으로 뺄 낱말은 아직 고르지 않았습니다. 독음은 규칙으로 만든 것입니다. 뜻이 비어 있는 낱말은 아직 뜻풀이를 만들지 않은 것입니다.</p>
<div style="margin-top:14px">{lists}</div></section>
</main></body></html>
'''
dst = ROOT / 'data/review/cliff_progress_pt.html'
dst.write_text(page, encoding='utf-8')
print('끝 순위', ENDS, '· 분류', dict(N), '· 제외', nex, '· 뜻 없음', nomean, '·', len(page) // 1024, 'KB →', dst)
