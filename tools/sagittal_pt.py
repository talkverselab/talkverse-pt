#!/usr/bin/env python3
"""「글자와 발음」 입 단면 그림 — CC0 조음도(Richard Wright · Dan McCloy, 위키미디어 공용)를 앱 에셋으로 옮긴다(2026-12-03).
원본: ~/talkverse/grammar-anim/phon/src/commons/sagittal_cc0/ (CC0 세트만 — CC BY-SA 세트는 쓰지 않는다).
베트남어 앱과 같은 손질: 고정 크기·메타데이터 지우기, 혀(마지막 path)를 분홍으로 겹쳐 그림. 사용: python3 tools/sagittal_pt.py"""
import re
from pathlib import Path

SRC = Path.home() / 'talkverse/grammar-anim/phon/src/commons/sagittal_cc0'
DST = Path(__file__).resolve().parent.parent / 'assets/images/articulation'
# 앱 이름 ← 원본 파일(IPA)
FILES = {
    'p': 'IPA p', 't': 'IPA t', 'd': 'IPA d', 'k': 'IPA k', 'g': 'IPA g', 'v': 'IPA v',
    's_laminal': 'IPA s laminal', 'z_laminal': 'IPA z laminal', 'sh_laminal': 'IPA ʃ laminal',
    'gj': 'IPA ɟ', 'nj': 'IPA ɲ', 'uvular_r': 'IPA ʁ',
    'a_vowel': 'IPA a', 'eh_vowel': 'IPA Ɛ', 'i_vowel': 'IPA i', 'ih_vowel': 'IPA Ɪ', 'uh_vowel': 'IPA Ʊ', 'u': 'IPA u', 'neutral': 'Neutral',
}
CLIP = '<clipPath id="tg"><path d="M 96,118 L 147,118 L 149,150 L 140,168 L 112,176 L 96,170 Z"/></clipPath>'


def convert(src: str) -> str:
    s = re.sub(r'\s+(height|width)="[^"]*mm"', '', src)
    s = re.sub(r'<metadata.*?</metadata>\s*', '', s, flags=re.S)
    s = re.sub(r'<defs.*?</defs>\s*', '', s, flags=re.S)
    # 혀·아래턱 = 「m 122.2375,244.47499」로 시작하는 path. 마지막 path 가 아닌 그림이 있다(ʃ·s·z laminal 은 마지막이 윗입천장).
    d = next(x for x in re.findall(r'<path\b[^>]*?\sd="([^"]+)"', s, flags=re.S) if x.startswith('m 122.2375,244.47499'))
    tongue = f'  {CLIP}\n  <path id="tongue" d="{d}" clip-path="url(#tg)" style="fill:#f59fb0;stroke:none"/>\n'
    return s.replace('</svg>', tongue + '</svg>')


def main():
    DST.mkdir(parents=True, exist_ok=True)
    for name, f in FILES.items():
        (DST / f'{name}.svg').write_text(convert((SRC / f'{f} Sagittal Section.svg').read_text(encoding='utf-8')), encoding='utf-8')
    (DST / 'README.md').write_text(
        '입 단면 조음도(옆에서 본 얼굴과 입 안, 얼굴이 오른쪽을 봄 — 화면에서 뒤집어 왼쪽을 보게 함). '
        'CC0(Richard Wright · Dan McCloy, 위키미디어 공용 「IPA … Sagittal Section」). tools/sagittal_pt.py 가 만든다. 「글자와 발음」의 소리 나는 곳.\n',
        encoding='utf-8')
    print(f'{len(FILES)}장 → {DST}')


if __name__ == '__main__':
    main()
