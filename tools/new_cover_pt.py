#!/usr/bin/env python3
"""새 회화 구간별 커버률(uk 12-03): 그 구간 낱말 중 L0 문장 + 남긴 옛 회화(L1~L3) + 새 회화에 나온 수 ÷ 구간 낱말 수. 기본형(레마)으로 센다.
  ~/.venvs/pt_nlp/bin/python tools/new_cover_pt.py [src|final] [POP=2500]   src = 밑글, final = 젬마 변형으로 고른 본문(data/review/new_1203/final)
→ data/review/new_1203/cover.json (구간별 낱말 수·나온 수·%·아직 안 나온 낱말). 구간은 진행률 페이지와 같은 임시 안(사용자 확정 전)."""
import glob, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
MODE = sys.argv[1] if len(sys.argv) > 1 else 'src'
sys.argv = [sys.argv[0]] + sys.argv[2:]
src = (ROOT / 'tools/progress_pt.py').read_text(encoding='utf-8')
ns = {'__file__': str(ROOT / 'tools/progress_pt.py')}
exec(src[:src.index("d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json'")], ns)
toks, BAND, words, EXCL = ns['toks'], ns['BAND'], ns['words'], ns['EXCL']
cls = json.load(open(ROOT / 'data/review/cliff_classify_pt.json', encoding='utf-8'))
d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8'))
eps = d if isinstance(d, list) else d.get('dialogues') or d.get('episodes')
eps = [x for x in eps if x.get('kind') != 'new']   # 옛 회화만(새 회화 100편은 data/review/new_1203 에서 따로 셈)
cast = {n.lower() for x in eps for v in x.get('speakers', {}).values() for n in re.findall(r'[^\W\d_]+', v.replace('{name}', ''))}
PICK = re.compile(r'\{([^{}|]*)\|([^{}|]*)\}')
texts = [x['tl'] for st in json.load(open(ROOT / 'assets/data/sentences/l0_sentences_pt.json', encoding='utf-8'))['sets'] for x in st['sentences']]
texts += [t['tl'] for x in eps if cls.get(x['id']) in ('L1', 'L2', 'L3') for t in x['turns']]
LINE = re.compile(r'^(\d+) \| ([A-D]) \| (.+?) \| (.+?) \| ([a-z+]+)\s*$')
new = []
for p in sorted(glob.glob(f'{ROOT}/data/review/new_1203/src/*.txt')):
    fin = Path(p.replace('/src/', '/final/').replace('.txt', '.json'))
    if MODE == 'final' and fin.exists():   # 젬마 답을 아직 못 받은 편은 밑글로 센다
        new += [l['tl'] for l in json.load(open(fin, encoding='utf-8'))['lines']]
    else:
        for ln in open(p, encoding='utf-8'):
            m = LINE.match(ln.strip())
            if m: new.append(m[3].replace('**', ''))
for p in sorted(glob.glob(f'{ROOT}/data/review/new_1203/src/*.txt')):
    for ln in open(p, encoding='utf-8'):
        if ln.startswith('cast:'):
            cast |= {n.lower() for n in re.findall(r'B=([^\W\d_]+)', ln)}
seen = set()
for t in texts + new:
    seen |= {w for w, _ in toks(PICK.sub(r'\1', t), cast)}
out = {'mode': MODE, 'new_lines': len(new), 'bands': {}}
for l in ('L0', 'L1', 'L2', 'L3', 'L4'):
    a, b = BAND[l]; ws = [w for w in words[a:b] if w not in EXCL]
    hit = [w for w in ws if w in seen]
    out['bands'][l] = {'range': [a + 1, b], 'words': len(ws), 'seen': len(hit), 'pct': round(len(hit) / max(len(ws), 1) * 100, 1), 'missing': [w for w in ws if w not in seen]}
    print(l, f'{a + 1}~{b}', len(ws), len(hit), out['bands'][l]['pct'], '%')
json.dump(out, open(ROOT / f'data/review/new_1203/cover_{MODE}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
