#!/usr/bin/env python3
"""학습 자료 뜻풀이 번역 원고 → 서버 묶음. (vi a7b98dc 를 포르투갈어앱으로 옮김, 2026-12-03)

  python3 tools/i18n/pack_content.py            # 묶음만 만들어 수를 본다(build/i18n_content/<코드>.json)
  python3 tools/i18n/pack_content.py --upload   # 서버 script/pt/i18n_content/<코드>.json 에 올린다
  python3 tools/i18n/pack_content.py --upload en ja   # 코드를 적으면 그 언어만(끝난 언어부터 올리기, uk 공통 판정 12-08 ②)

원고 = data/i18n/content_tr/<코드>/*.json {한국어: 번역}. 앱(lib/core/ui_lang.dart)은 고른 언어의 묶음만 받아
화면 문구 묶음 뒤에 얹는다. 화면 문구와 같은 키는 화면 문구가 이기고, 낱말 뜻은 "c" 칸에 따로 실어 낱말 화면(UiLang.trWord)에서만 쓴다(12-08).
`{name}` 이 든 문장은 앱이 이름을 넣은 뒤에 그리므로 틀(t)로 보낸다.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')


def ph_key(x):
    # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return '|' + x.rsplit('|', 1)[1] if '|' in x else x


def main():
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['s'])
    out_dir = ROOT / 'build/i18n_content'
    out_dir.mkdir(parents=True, exist_ok=True)
    tr_root = ROOT / 'data/i18n/content_tr'
    only = {a for a in sys.argv[1:] if not a.startswith('-')}
    if not tr_root.exists():
        sys.exit('번역 원고가 아직 없음 — data/i18n/content_tr/<코드>/<갈래>.json (지침 data/i18n/TRANSLATE_CONTENT_BRIEF.md)')
    for d in sorted(tr_root.iterdir()):
        if not d.is_dir(): continue
        if only and d.name not in only: continue
        s, t, c, empty, han, ph = {}, [], {}, 0, 0, 0
        for p in sorted(d.glob('*.json')):
            for ko, tr in json.loads(p.read_text(encoding='utf-8')).items():
                if not tr: empty += 1; continue
                if ko in ui:
                    # 화면 문구가 이긴다(「보통」= Normal). 낱말 뜻은 "c" 칸에 따로 실어 낱말 화면(trWord)에서만 쓴다(「나」= I)
                    if not HAN.search(PH.sub('', tr)): c[ko] = tr
                    continue
                if HAN.search(PH.sub('', tr)): han += 1; continue
                if sorted(map(ph_key, PH.findall(ko))) != sorted(map(ph_key, PH.findall(tr))): ph += 1; continue
                if '{name}' in ko:
                    t.append([ko.replace('{name}', '{0}'), tr.replace('{name}', '{0}')])
                else:
                    s[ko] = tr
        f = out_dir / f'{d.name}.json'
        f.write_text(json.dumps({'s': s, 't': t, 'c': c}, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        print(f'{d.name}: 문장 {len(s)} · 겹친 낱말 뜻 {len(c)} · 이름 틀 {len(t)} · 빈 값 {empty} · 한글 남아 뺌 {han} · 자리표 달라 뺌 {ph} · {f.stat().st_size // 1024}KB')
        if '--upload' in sys.argv:
            r = subprocess.run(['npx', '-y', 'wrangler@4', 'r2', 'object', 'put', f'talkverse-art/script/pt/i18n_content/{d.name}.json', '--file', str(f),
                                '--content-type', 'application/json; charset=utf-8', '--remote'], cwd=ROOT, capture_output=True, text=True)
            if r.returncode != 0: sys.exit(f'올리기 실패 {d.name}\n{r.stdout[-300:]}{r.stderr[-300:]}')
            print('  올림')


if __name__ == '__main__':
    main()
