#!/usr/bin/env python3
"""젬마 바꿔쓰기 학습셋(uk 12-03 공지 172447bd, 사용자 「페러프레이징한거 학습셋으로 남겨놓아줘」).
  python3 tools/paraphrase_trainset_pt.py   → data/train/paraphrase/pt.jsonl + PROMPT_pt.md, M6 ~/talkverse/train/paraphrase/ 로 복사
한 줄 = 새 회화 한 턴. 입력 = data/review/new_1203/{gemma,final}/<id>.json(gemma_para_pt → gemma_pick_pt 결과).
source: g=젬마 그대로 · gc=젬마를 Claude 가 고침 · d=밑글 그대로. dropped = 본문에 쓰지 않은 변형과 그 이유(기계 검사·잃은 표현·레벨 밖 낱말)."""
import glob, json, os, shutil, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = f'{R}/data/review/new_1203'
OUT = f'{R}/data/train/paraphrase'; COPY = os.path.expanduser('~/talkverse/train/paraphrase')
sys.path.insert(0, f'{R}/tools')
SRC = {'gemma': 'g', 'gemma_edit': 'gc', 'draft': 'd'}


def why(a, chosen):
    if a['st'] == 'drop':
        return a['why']
    w = []
    if a['st'] == 'hold':
        w.append(a['why'])
    if a['lost']:
        w.append('잃은 표현 ' + ', '.join(a['lost']))
    if a['out']:
        w.append('레벨 밖 ' + ', '.join(a['out']))
    return '; '.join(w) or ('다른 변형을 고름' if chosen else '밑글을 씀')


def main():
    os.makedirs(OUT, exist_ok=True)
    rows, n = [], {'g': 0, 'gc': 0, 'd': 0, 'pending': 0, 'dropped': 0}
    for p in sorted(glob.glob(f'{D}/final/*.json')):
        f = json.load(open(p, encoding='utf-8')); i = f['id']
        g = json.load(open(f'{D}/gemma/{i}.json', encoding='utf-8'))
        raw = {int(x.get('n', 0)): [a for a in (x.get('alts') or []) if isinstance(a, str)] for x in g['gemma']}
        date = '2026-12-03'
        for l in f['lines']:
            s = SRC.get(l['src'])
            if not s:
                n['pending'] += 1; continue
            used = l.get('base') if s in ('g', 'gc') else None
            dropped = [{'text': a['text'], 'why': why(a, used is not None)} for a in l['alts'] if a['k'] != used]
            n[s] += 1; n['dropped'] += len(dropped)
            rows.append({'lang': 'pt', 'dialogue': i, 'turn': l['n'], 'level': f['level'], 'speaker': l['speaker'],
                         'base': l['draft'], 'ko': l['ko'], 'variants': raw.get(l['n']) or None, 'final': l['tl'], 'source': s,
                         'dropped': dropped, 'review': None, 'model': f.get('model', 'gemma4:31b-it-qat'), 'date': date})
    with open(f'{OUT}/pt.jsonl', 'w', encoding='utf-8') as o:
        for r in rows:
            o.write(json.dumps(r, ensure_ascii=False) + '\n')
    import gemma_para_pt as GP
    open(f'{OUT}/PROMPT_pt.md', 'w', encoding='utf-8').write(
        '# 젬마 바꿔쓰기 지시문 (pt, 2026-12-03)\n\n'
        f'모델 `{GP.MODEL}` · temperature 0.7 · num_ctx 4096 · format json · 한 번에 한 편.\n\n'
        '## system\n\n```\n' + GP.SYS + '\n```\n\n'
        '## user\n\n```\nSituation: <장면 한 줄>\n\n1. A: <밑글 1줄>\n2. B: <밑글 2줄>\n...\n```\n')
    os.makedirs(COPY, exist_ok=True)
    for x in ('pt.jsonl', 'PROMPT_pt.md'):
        shutil.copy(f'{OUT}/{x}', f'{COPY}/{x}')
    print(len(rows), '줄', n)


if __name__ == '__main__':
    main()
