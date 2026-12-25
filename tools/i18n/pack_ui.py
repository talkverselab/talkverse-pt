#!/usr/bin/env python3
"""화면 문구 번역 묶음 만들기 — data/i18n/tr/<코드>.json(번역 원고) → assets/data/i18n/<코드>.json(앱·서버 원고). vi tools/i18n/pack_ui.py 이식.

  python3 tools/i18n/pack_ui.py          # 검사하고 묶음을 쓴다

검사: 원본(data/i18n/ui_src.json)에 없는 키는 버리고, 자리표가 원문과 다른 틀·한글이 남은 번역은 빼고 알린다(앱에서는 한국어로 나온다).
data/i18n/zh-Hant_simplified_todo.json 이 있으면 그 키는 zh-Hant 묶음에 넣지 않는다(간체 초벌 — 번체로 고치면 그 파일을 지운다).
묶음 형식 {"s": {한국어: 번역}, "t": [[한국어 틀, 번역 틀]]} — 틀은 긴 것부터(먼저 맞는 것을 쓴다).
새 문구가 생기면 tools/i18n/extract_ui.py → 빠진 키만 번역해 tr/<코드>.json 에 더함 → 이 도구 → tools/script_publish.py --publish.
"""
import glob
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣]')
PH = re.compile(r'\{\d+\}')

# 지금 코드에는 없지만 이미 나간 앱이 쓰는 문구 — 앱은 서버 묶음을 통째로 쓰므로 빼면 옛 앱에서 한국어로 나온다
KEEP = {'그림 {0}장을 받지 못했어요. 다음에 앱을 켤 때 다시 받아요.'}  # 빌드 56 까지의 내려받기 화면


def main():
    src = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
    S, T = set(src['s']) | KEEP, set(src['t'])
    todo = ROOT / 'data/i18n/zh-Hant_simplified_todo.json'
    zh_skip = set(json.loads(todo.read_text(encoding='utf-8'))['keys']) if todo.exists() else set()
    out_dir = ROOT / 'assets/data/i18n'
    out_dir.mkdir(parents=True, exist_ok=True)
    for p in sorted(glob.glob(str(ROOT / 'data/i18n/tr/*.json'))):
        code = Path(p).stem
        d = json.loads(Path(p).read_text(encoding='utf-8'))
        skip = zh_skip if code == 'zh-Hant' else set()
        s = {k: v for k, v in d.get('s', {}).items() if k in S and k not in skip and v and not HAN.search(v) and v != k}
        tt = d.get('t', {})
        tt = tt.items() if isinstance(tt, dict) else tt
        t, bad = [], 0
        for k, v in tt:
            if k not in T or k in skip or not v: continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)) or HAN.search(v):
                bad += 1; continue
            t.append([k, v])
        t.sort(key=lambda x: -len(PH.sub('', x[0])))
        han = sum(1 for k, v in d.get('s', {}).items() if k in S and v and HAN.search(v))
        (out_dir / f'{code}.json').write_text(json.dumps({'s': s, 't': t}, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8')
        print(f'{code}: 문장 {len(s)}/{len(S)} · 틀 {len(t)}/{len(T)} · 뺀 틀 {bad} · 한글 남아 뺀 문장 {han}' + (f' · 간체 초벌 뺌 {len(skip)}' if skip else ''))


if __name__ == '__main__':
    main()
