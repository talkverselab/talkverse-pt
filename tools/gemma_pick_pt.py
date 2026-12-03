#!/usr/bin/env python3
"""젬마 변형에서 본문을 고른다(uk 12-03: 본문 = 젬마 문장, 버릴 것은 Claude 가 살려 확정, 다시 보내지 않음).
  ~/.venvs/pt_nlp/bin/python tools/gemma_pick_pt.py            → data/review/new_1203/final/<id>.json + todo.tsv(Claude 가 고칠 줄)
줄마다:
  1) 젬마 변형 중 기계 검사 통과 + 그 줄의 핵심 표현(**굵게**)·구간 낱말(L1~L3, 기본형)이 남고 + 레벨 밖 낱말이 새로 생기지 않은 것 → 「젬마 그대로」
  2) 아니면 fix/<id>.json 의 Claude 결정(text·from=gemma_edit|draft·base=변형 번호) → 「젬마를 Claude 가 고침」 또는 「밑글」
  3) 결정이 없으면 todo.tsv 에 올리고 본문은 비워 둔다(pending).
뜻이 달라졌거나 문법이 깨진 변형만 버린다 — 레벨 밖 낱말·사라진 표현·구간 낱말은 버리지 않고 고친다."""
import glob, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; D = ROOT / 'data/review/new_1203'
sys.path.insert(0, str(ROOT / 'tools'))
src = (ROOT / 'tools/progress_pt.py').read_text(encoding='utf-8')
ns = {'__file__': str(ROOT / 'tools/progress_pt.py')}; sys.argv = sys.argv[:1]
exec(src[:src.index("d = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json'")], ns)
toks, BAND = ns['toks'], ns['BAND']
import gemma_review_pt as GR  # noqa: E402
LINE = re.compile(r'^(\d+) \| ([A-D]) \| (.+?) \| (.+?) \| ([a-z+]+)\s*$')
PICK = re.compile(r'\{([^{}|]*)\|([^{}|]*)\}')
BOLD = re.compile(r'\*\*(.+?)\*\*')
LO, HI = BAND['L1'][0], BAND['L3'][1]
END = {'L1': BAND['L1'][1], 'L2': BAND['L2'][1], 'L3': BAND['L3'][1]}
low = lambda s: re.sub(r'[^\wÀ-ÿ{}|]+', ' ', s.lower()).strip()


def lem(t, cast):
    return {w: r for w, r in toks(PICK.sub(r'\1', t), cast)}


def main():
    D.joinpath('final').mkdir(exist_ok=True); D.joinpath('fix').mkdir(exist_ok=True)
    todo, tot = [], {'gemma': 0, 'gemma_edit': 0, 'draft': 0, 'pending': 0}
    # 구간 낱말이 과정 전체(L0 문장 + 남긴 옛 회화 + 새 밑글)에 몇 줄 나오는지 — 2줄 이하인 낱말만 「잃으면 안 됨」(커버률이 떨어지는 것)
    from collections import Counter
    cv = json.load(open(D / 'cover_src.json', encoding='utf-8'))
    allcast = set()
    for q in glob.glob(f'{D}/src/*.txt'):
        allcast |= {n.lower() for n in re.findall(r'B=([^\W\d_]+)', open(q, encoding='utf-8').read())}
    texts = [m[3].replace('**', '') for q in glob.glob(f'{D}/src/*.txt') for m in (LINE.match(x.strip()) for x in open(q, encoding='utf-8')) if m]
    texts += [x['tl'] for st in json.load(open(ROOT / 'assets/data/sentences/l0_sentences_pt.json', encoding='utf-8'))['sets'] for x in st['sentences']]
    old = json.load(open(ROOT / 'assets/data/pt-PT/dialogues/male.json', encoding='utf-8')); old = [x for x in (old if isinstance(old, list) else old.get('dialogues') or old.get('episodes')) if x.get('kind') != 'new']
    kept = json.load(open(ROOT / 'data/review/cliff_classify_pt.json', encoding='utf-8'))
    texts += [t['tl'] for x in old if kept.get(x['id']) in ('L1', 'L2', 'L3') for t in x['turns']]
    CNT = Counter(w for t in texts for w in set(lem(t, allcast)))
    for p in sorted(glob.glob(f'{D}/gemma/*.json')):
        g = json.load(open(p, encoding='utf-8')); i = g['id']
        head = open(D / f'src/{i}.txt', encoding='utf-8').read().splitlines()
        level = head[0].split(' | ')[1].strip(); end = END.get(level, HI)
        cast = {n.lower() for n in re.findall(r'B=([^\W\d_]+)', next((l for l in head if l.startswith('cast:')), ''))}
        bold = {int(m[1]): BOLD.findall(m[3]) for m in (LINE.match(l.strip()) for l in head) if m}
        fx = json.load(open(D / f'fix/{i}.json', encoding='utf-8')) if (D / f'fix/{i}.json').exists() else {}
        by = {int(x.get('n', 0)): x for x in g['gemma']}; lines = []
        for l in g['lines']:
            n = l['n']; base = lem(l['tl'], cast)
            need = {w for w, r in base.items() if LO < r <= HI and CNT[w] <= 2}
            alts = [a for a in ((by.get(n) or {}).get('alts') or []) if isinstance(a, str)][:2]
            cand = []
            for k, a in enumerate(alts):
                st, why = GR.check(l['tl'], a, alts[0] if k == 1 else None)
                al = lem(a, cast)
                lost = [e for e in bold.get(n, []) if low(PICK.sub(r'\1', e)) not in low(PICK.sub(r'\1', a))] + sorted(need - set(al))
                out = sorted(w for w, r in al.items() if r > end and w not in base)
                cand.append({'k': k, 'text': a.strip(), 'st': st, 'why': why, 'lost': lost, 'out': out})
            row = {'n': n, 'speaker': l['speaker'], 'draft': l['tl'], 'ko': l['ko'], 'emo': l['emo'], 'alts': cand}
            good = next((c for c in cand if c['st'] == 'ok' and not c['lost'] and not c['out']), None)
            if str(n) in fx:
                t = fx[str(n)]['text']; same = low(t) == low(l['tl'])   # 고친 결과가 밑글과 같으면 「밑글」로 표시
                row.update(tl=t, src='draft' if same else fx[str(n)]['from'], base=None if same else fx[str(n)].get('base'))
            elif good:
                row.update(tl=good['text'], src='gemma', base=good['k'])
            else:
                row.update(tl='', src='pending')
                todo.append('\t'.join([i, str(n), l['tl'], ' ‖ '.join(f"{c['k']}:{c['st']}:{c['text']} [{c['why']}{' 잃음=' + ','.join(c['lost']) if c['lost'] else ''}{' 밖=' + ','.join(c['out']) if c['out'] else ''}]" for c in cand)]))
            tot[row['src']] += 1; lines.append(row)
        json.dump({'id': i, 'level': level, 'model': 'gemma4:31b-it-qat', 'lines': lines}, open(D / f'final/{i}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    open(D / 'todo.tsv', 'w', encoding='utf-8').write('\n'.join(todo) + '\n')
    print('줄', tot, '· 고칠 줄', len(todo))


if __name__ == '__main__':
    main()
