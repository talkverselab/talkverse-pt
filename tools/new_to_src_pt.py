#!/usr/bin/env python3
"""새 회화 100편(확정 본문) → 회화 원본 data/dialogues_src/pt-PT/new_1203.json (사용자 12-03 밤 「회화만 쓰고 마무리」).
  python3 tools/new_to_src_pt.py && python3 tools/build_dialogues.py data/dialogues_src/pt-PT/*.json && python3 tools/cliff_tag_pt.py
입력: data/review/new_1203/final/<id>.json(본문·뜻·감정) + src/<id>.txt(제목·장면·화자·핵심 표현).
레벨 → 원본 region: L1 → R1(짧은 채팅) · L2 → R2 · L3 → R3, 주제(island): chat → friends · love → love · scene → life.
반전(twist)은 이 편들에 없다(kind 'new' — build_dialogues 가 반전 검사를 건너뜀). cast 는 화자 이름이 목소리 이름이면 그것, 아니면 성별로 고정 배정."""
import json, re, zlib
from pathlib import Path
R = Path(__file__).resolve().parent.parent; D = R / 'data/review/new_1203'
REG = {'L1': 'R1', 'L2': 'R2', 'L3': 'R3'}
ISL = {'chat': 'friends', 'love': 'love', 'scene': 'life'}
EMO = {'chat': '💬', 'love': '💘', 'scene': '☕'}
VOICE = {'남': ['duarte', 'tiago'], '여': ['ines', 'beatriz', 'marta', 'fernanda']}
LINE = re.compile(r'^(\d+) \| ([A-D]) \| (.+?) \| (.+?) \| ([a-z+]+)\s*$')
out = []
for p in sorted(D.glob('final/*.json')):
    f = json.loads(p.read_text(encoding='utf-8')); i = f['id']
    head = (D / f'src/{i}.txt').read_text(encoding='utf-8').splitlines()
    title = head[0].split(' | ', 2)[2].strip()
    meta = {l.split(':', 1)[0]: l.split(':', 1)[1].strip() for l in head if re.match(r'^(cast|scene|expr|dict):', l)}
    speakers, cast = {'A': '{name}'}, {}
    for k, name, rest in re.findall(r'([B-D])=([^,·]+),\s*([남여])', meta.get('cast', '')):
        name = name.strip(); speakers[k] = name
        v = re.sub(r'[^a-z]', '', name.lower().replace('ê', 'e'))
        pool = VOICE[rest]
        cast[k] = v if v in pool else pool[zlib.crc32(i.encode()) % len(pool)]
    exprs = [l.split(':', 1)[1].split(' | ')[0].strip() for l in head if l.startswith('expr:')]
    kind = i.split('_')[1]
    turns = [{'speaker': l['speaker'], 'tl': l['tl'], 'ko': l['ko'], 'note': '', 'tags': [], 'emotion': l['emo']} for l in f['lines']]
    out.append({'id': i, 'written_by': f['written_by'], 'region': REG[f['level']], 'island': ISL[kind], 'kind': 'new', 'level_new': f['level'],
                'purpose': [ISL[kind]], 'domain': [ISL[kind]], 'title': title, 'emoji': EMO[kind], 'scene': meta.get('scene', ''),
                'speakers': speakers, 'cast': cast, 'register': 'casual', 'twist': 0, 'twist_type': '', 'flags': [],
                'goal': '', 'expressions': exprs, 'turns': turns})
(R / 'data/dialogues_src/pt-PT/new_1203.json').write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(len(out), '편', sum(len(x['turns']) for x in out), '줄')
