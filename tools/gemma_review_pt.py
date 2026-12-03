#!/usr/bin/env python3
"""젬마 변형 1차 검토(기계) → data/review/new_1203/para/<id>.json. 사람(Claude) 검토는 이 파일의 hold 줄을 읽고 고치거나 버린다.
  python3 tools/gemma_review_pt.py            전 편
  python3 tools/gemma_review_pt.py --hold     hold 로 남은 변형만 출력(편·줄·원문·변형·이유)
버림(drop): 다른 글자(한자·키릴·한글…)·원문과 같음·두 변형이 같음·{자리} 가 원문과 다름·길이가 원문의 0.4배 미만/2.2배 초과·브라질 말이 확실한 것.
보류(hold): 브라질 말 의심(gerúndio 꼴·oi·legal·tá legal)·말투가 바뀐 듯(tu ↔ o senhor)·물음/느낌표가 사라짐 — Claude 가 읽고 정한다."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = f'{R}/data/review/new_1203'
FOREIGN = re.compile(r'[^\sA-Za-zÀ-ÖØ-öø-ÿ0-9.,;:!?¿¡\'"«»“”‘’…()\-–—/{}|ºª%€]')
BR_SURE = re.compile(r'\b(ônibus|celular|trem|banheiro|café da manhã|a gente|pra|pro|vocês? tá|tô)\b', re.I)
BR_MAYBE = re.compile(r'\b(oi|legal|cara|\w+ndo)\b', re.I)
NOT_GER = {'quando', 'mundo', 'segundo', 'fundo', 'lindo', 'linda', 'vindo', 'tremendo', 'redondo', 'profundo', 'estupendo', 'horrendo', 'comendo'} - {'comendo'}
FORMAL = re.compile(r'\b(o senhor|a senhora|senhor|senhora)\b', re.I)
TU = re.compile(r'\b(tu|te|teu|tua|teus|tuas|contigo)\b|-te\b', re.I)
PH = re.compile(r'\{[^{}]*\}')


def check(src, alt, other):
    if not alt or not alt.strip():
        return 'drop', '빈 답'
    if FOREIGN.search(alt):
        return 'drop', '다른 글자 ' + ''.join(sorted(set(FOREIGN.findall(alt))))[:10]
    a, s = alt.strip(), src.strip()
    if a.lower() == s.lower():
        return 'drop', '원문과 같음'
    if other and a.lower() == other.strip().lower():
        return 'drop', '두 변형이 같음'
    if a.count('{name}') != s.count('{name}') or any('|' not in x and x != '{name}' for x in PH.findall(a)) or a.count('{') != a.count('}'):
        return 'drop', '자리 표시가 다름'   # 성별 쌍 {o|a} 는 바꿔 말하며 없어지거나 생겨도 된다
    r = len(a) / max(len(s), 1)
    if r < 0.4 or r > 2.2:
        return 'drop', f'길이 {r:.1f}배'
    m = BR_SURE.search(a)
    if m and not BR_SURE.search(s):
        return 'drop', '브라질 말 ' + m.group(0)
    why = []
    for m in BR_MAYBE.finditer(a):
        w = m.group(0).lower()
        if w in NOT_GER or re.search(r'\b' + re.escape(w) + r'\b', s, re.I):
            continue
        why.append('브라질 의심 ' + w)
    if bool(FORMAL.search(a)) != bool(FORMAL.search(s)) or (TU.search(a) and not TU.search(s) and FORMAL.search(s)):
        why.append('말투 바뀜?')
    if s.rstrip()[-1:] in '?!' and a.rstrip()[-1:] not in '?!…':
        why.append('물음/느낌 사라짐')
    return ('hold', ', '.join(why)) if why else ('ok', '')


def main():
    if '--hold' in sys.argv:
        for p in sorted(glob.glob(f'{D}/para/*.json')):
            d = json.load(open(p, encoding='utf-8'))
            for l in d['lines']:
                for v in l['alts']:
                    if v['st'] == 'hold':
                        print(f"{d['id']}\t{l['n']}\t{l['tl']}\t{v['text']}\t{v['why']}")
        return
    tot = {'ok': 0, 'hold': 0, 'drop': 0}
    for p in sorted(glob.glob(f'{D}/gemma/*.json')):
        g = json.load(open(p, encoding='utf-8')); out = f"{D}/para/{g['id']}.json"
        if os.path.exists(out):
            d = json.load(open(out, encoding='utf-8'))
            for l in d['lines']:
                for v in l['alts']:
                    tot[v['st']] += 1
            continue
        by = {int(x.get('n', 0)): x for x in g['gemma']}
        lines = []
        for l in g['lines']:
            alts = (by.get(l['n']) or {}).get('alts') or []
            alts = [a for a in alts if isinstance(a, str)][:2]
            res = []
            for k, a in enumerate(alts):
                st, why = check(l['tl'], a, alts[1 - k] if len(alts) == 2 and k == 1 else None)
                res.append({'text': a.strip(), 'st': st, 'why': why}); tot[st] += 1
            lines.append({**l, 'alts': res})
        json.dump({'id': g['id'], 'model': 'gemma4:31b-it-qat', 'lines': lines}, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print('변형', tot)


if __name__ == '__main__':
    main()
