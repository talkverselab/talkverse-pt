#!/usr/bin/env python3
"""앱에 넣는 절벽구간 자료를 만든다(2026-12-03, 베트남어앱 tools/freq/build_cliff_app_vi.py 이식). 서버 원고(script_publish)로도 나가므로 새 빌드 없이 고칠 수 있다.
  python3 tools/cliff_domains_pt.py      # 분야 표(먼저, 분야를 고쳤을 때만)
  python3 tools/build_cliff_app_pt.py
  data/cliff/pt_PT_lemma_freq.csv 1~2,063위 → assets/data/cliff/words_pt.json   {words:[{rank,word,reading,ko,x?}]}  x = 가르치지 않는 까닭(있으면 제외 낱말)
  data/freq/cliff_domains_pt.json        → assets/data/cliff/domains_pt.json  {domains:{순위: 분야 키}}
  아래 LEVELS·글                          → assets/data/cliff/levels_pt.json   소개 화면·절벽 단어 화면이 읽는다

구간(사용자 확정 2026-12-03): 모집단 = 빈도순 위 2,500개, vi 방식(tools/progress_pt.py 와 같은 계산) —
  L0 1~45 · L1 46~260 · L2 261~454 · L3 455~863 · L4 864~2,063(학습 낱말 2,063개). L0A·L0B 구분은 없앴다(uk 공지 12-03).
뜻 = assets/data/freq/lang_pt_top.csv → 비었으면 data/freq/ko_fill_pt_PT.csv. 독음 = tools/rd_pt.py rd().
제외(지우지 않고 까닭만 적음) = tools/progress_pt.py 의 EXCL(음향 자막 낱말·영어·외국어 표기) + 비속어(lib/core/word_filter.dart) + 사람 이름 + 아래 JUNK."""
import csv, json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

POP = 2500
ENDS = [45, 260, 454, 863, 2063]   # L0~L4 끝 순위(확정). 아래에서 다시 계산해 맞는지 본다.
CAP = ENDS[-1]
OUT = ROOT / 'assets/data/cliff'


def levels(f):
    """vi 방식(~/talkverse/vi/tools/freq/cliff_levels.py 와 같은 계산): L0 60% · L1 나머지의 55% · L2·L3 그 나머지의 30·60% · L4 1,200개."""
    def ends(start, targets):
        base, s, out, ti = sum(f[start:]), 0, [], 0
        for i in range(start, len(f)):
            s += f[i]
            while ti < len(targets) and s / base * 100 >= targets[ti]:
                out.append(i); ti += 1
        return out
    (b,) = ends(0, [60]); (l1,) = ends(b, [55]); l2, l3 = ends(l1, [30, 60])
    return [b, l1, l2, l3, min(l3 + 1200, len(f))]


rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
FULL = [int(r['freq']) for r in rows]
assert levels(FULL[:POP]) == ENDS, levels(FULL[:POP])

# 뜻
ko = {r['word']: r['ko'].strip() for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_pt_top.csv', encoding='utf-8-sig'))}
for r in csv.DictReader(open(ROOT / 'data/freq/ko_fill_pt_PT.csv', encoding='utf-8')):
    if ko.get(r['word'], '') in ('', '-'):
        ko[r['word']] = r['ko'].strip()

# 제외 — progress_pt.py 의 EXCL 두 줄을 그대로 읽는다(한 곳에서만 고치게)
src = (ROOT / 'tools/progress_pt.py').read_text(encoding='utf-8')
ns = {}
exec('\n'.join(l for l in src.splitlines() if l.startswith(('EXCL = ', 'EXCL.update('))), ns)
EXCL = dict(ns['EXCL'])
dart = (ROOT / 'lib/core/word_filter.dart').read_text(encoding='utf-8')
OFFENSIVE = set(re.findall(r"'([^']+)'", dart[dart.index('kOffensiveWords'):dart.index('};')]))
JUNK = {'vo': '분석 찌꺼기로 제외', 'ponhar': '분석 찌꺼기로 제외', 'tragar': '분석 찌꺼기로 제외', 'legendagem': '자막 표기로 제외'}
# 옛 철자 → 지금 철자(1990 협정, uk 12-26). 순위 번호는 그대로 두고, 새 철자가 뒤에 또 나오면 그쪽을 뺀다. 앱의 lib/core/word_renames.dart 와 같게 둘 것.
RENAME = {'óptimo': 'ótimo', 'há-de': 'há de', 'hei-de': 'hei de', 'exactamente': 'exatamente', 'acção': 'ação', 'direcção': 'direção', 'espectáculo': 'espetáculo',
          'director': 'diretor', 'projecto': 'projeto', 'acto': 'ato', 'inspector': 'inspetor', 'actriz': 'atriz', 'directo': 'direto', 'actividade': 'atividade',
          'objectivo': 'objetivo', 'fim-de-semana': 'fim de semana'}
DUP = '앞에 나온 낱말과 같아 제외'


def why(r):
    w = r['word']
    if w in EXCL: return EXCL[w]
    if w in JUNK: return JUNK[w]
    if w in OFFENSIVE or '비속어' in ko.get(w, ''): return '비속어로 제외(12세 기준)'
    if ko.get(w, '').startswith('(이름)'): return '사람 이름으로 제외'
    return None


words, have = [], set()
for i, r in enumerate(rows[:CAP]):
    k = ko.get(r['word'], '')
    name = RENAME.get(r['word'], r['word'])
    w = {'rank': i + 1, 'word': name, 'reading': rd(name), 'ko': '' if k == '-' else k}
    x = why(r) or (DUP if name in have else None)
    have.add(name)
    if x: w['x'] = x
    words.append(w)
missing = [w['word'] for w in words if not w['ko'] and 'x' not in w]
assert not missing, f'뜻 없는 학습 낱말: {missing}'
OUT.mkdir(parents=True, exist_ok=True)
json.dump({'words': words}, open(OUT / 'words_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

doms = json.load(open(ROOT / 'data/freq/cliff_domains_pt.json', encoding='utf-8'))['domains']
assert len(doms) == CAP, len(doms)
json.dump({'_meta': '절벽 단어의 분야(순위 → 분야 키). 원본 data/freq/cliff_domains_pt.json(tools/cliff_domains_pt.py).', 'domains': doms},
          open(OUT / 'domains_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

LEVELS = [   # 뜻·형식 = 사용자 확정 문구(2026-12-03)
    ('L0', '화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', '말의 뼈대입니다. 관사·전치사·대명사와 ser·estar·ter·ir 같은 기본 동사, 부정과 대답입니다.',
     'não · sim · estar · ter · ir · querer · tudo'),
    ('L1', '챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', '기본 동사와 형용사입니다. 날마다 쓰는 동작, 가족·시간·사람을 가리키는 말, 기분을 말합니다.',
     'coisa · casa · pai · falar · obrigado · dinheiro · comer'),
    ('L2', '친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', '생활 낱말입니다. 집·거리·일·감정을 말하는 낱말과 자주 쓰는 부사입니다.',
     'quarto · rua · polícia · comprar · jantar · cidade · festa'),
    ('L3', '일상 회화 가능', '장면 회화', '장면 낱말입니다. 가게·식당·병원처럼 장면이 정해져야 나오는 말과 직업·물건 이름입니다.',
     'café · hotel · janela · roupa · telemóvel · hospital · restaurante'),
    ('L4', '원하는 분야의 이야기 가능', '다섯 주제로 나눔', '분야 낱말입니다. 여행·일·음식 같은 분야에 들어가야 쓰는 말입니다.',
     'praia · farmácia · aeroporto · passaporte · autocarro · sopa'),
]
tot = sum(FULL)
levels_out, prev = [], 0
for (key, meaning, form, feature, ex), end in zip(LEVELS, ENDS):
    seg = words[prev:end]
    levels_out.append({'key': key, 'from': prev + 1, 'to': end, 'words': end - prev, 'learn': sum('x' not in w for w in seg),
                       'cum': round(sum(FULL[:end]) / tot * 100, 1), 'meaning': meaning, 'form': form, 'feature': feature, 'examples': ex})
    prev = end

# 브라질판(참고) — 같은 방법, 같은 모집단 크기. 학습 자료는 아직 유럽판만.
br = list(csv.DictReader(open(ROOT / 'data/cliff/pt_BR_top5000_lemma.csv', encoding='utf-8-sig')))
BRF = [int(r['count']) for r in br]
BR_ENDS = levels(BRF[:POP])

fmt = lambda n: f'{n:,}'
L = levels_out
doc = {
    'lead': f'포르투갈 사람들이 주고받는 말에서 자주 나오는 낱말은 아주 적습니다. 처음 {L[0]["to"]}개가 대사의 {round(L[0]["cum"])}%를 차지하고, '
            f'{L[1]["to"]}개면 {round(L[1]["cum"])}%입니다. 그 뒤로는 낱말을 아무리 더 외워도 들리는 비율이 조금씩만 오릅니다. '
            '이 급한 경사를 「절벽」이라 부르고, 절벽이 꺾이는 자리마다 단계(L0~L4)를 나눴습니다.',
    'levels': levels_out,
    'cap': CAP,
    'br': {'ends': BR_ENDS, 'note': f'브라질판은 브라질에서 만든 작품만 따로 세어 같은 방법으로 나눴습니다(L0~L4 끝 {" · ".join(fmt(x) for x in BR_ENDS)}위). 브라질판 학습 자료는 준비 중입니다.'},
    'method': [
        '말뭉치: 포르투갈에서 만든 영화·드라마의 대사를 기본형으로 센 것, 낱말 약 146만 개입니다. 문장부호·숫자는 뺐습니다.',
        '단위: 기본형 하나를 1개로 셉니다. falo·falas·falou는 모두 falar 하나입니다.',
        '빈도: 각 낱말의 등장 횟수 ÷ 전체 등장 횟수. 가중치는 없습니다.',
        '끊는 법: 자주 나오는 순서로 위 2,500개를 모집단으로 놓고, L0는 그 합의 60%에 닿는 자리. L1은 L0를 뺀 나머지의 55%. '
        'L2·L3는 L0·L1을 뺀 나머지의 60%까지를 덮는 몫이 같게 둘로. L4는 그 뒤 낱말 1,200개입니다. 표의 누적은 대사 전체에 대한 값입니다.',
        f'학습 범위는 {fmt(CAP)}개까지입니다. 음향 자막 낱말, 영어·외국어 표기, 사람 이름, 12세 기준에 맞지 않는 말은 목록에 「제외」로 남겨 두고 가르치지 않습니다.',
    ],
    'use': [
        '자주 쓰는 문장: L0 낱말을 문장으로 익힙니다.',
        '회화: 단계마다 형식이 다릅니다. L1은 짧은 채팅, L2는 연애 위주의 긴 채팅·대화, L3는 장면 회화, L4는 주제별 회화입니다.',
        f'절벽 단어: L0부터 L4까지 단계마다 분야별로 20개 안팎씩 묶었습니다. 「회화 단어 포함」을 누르면 이 앱의 회화에 나오지만 {fmt(CAP)}위 밖인 낱말이 뒤에 붙습니다.',
        '회화 화면에서는 문장의 밑줄 친 말을 누르면 단어창이 열립니다.',
    ],
}
json.dump(doc, open(OUT / 'levels_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(words), '낱말 · 제외', sum('x' in w for w in words), [(l['key'], l['words'], l['learn'], l['cum']) for l in levels_out], '· 브라질판', BR_ENDS)
