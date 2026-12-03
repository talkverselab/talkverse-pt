#!/usr/bin/env python3
"""「글자와 발음」 데이터(assets/data/alphabet/pt_letters.json) 만들기 — 2026-12-03.

베트남어 앱 글자와 발음 화면과 같은 틀: 가르치는 차례(단계 → 글자 띠) · 글자마다 왜 다른지 한 줄 · 읽는 법 · 소리 나는 곳 그림 · 예시 낱말.
- 예시 낱말: 절벽 단어표(assets/data/freq/cliff_pt_PT.csv) 순위 차례로 그 글자·소리가 든 낱말을 고른다.
  L0·L1(1~260위)을 먼저, 모자라면 그 뒤 순위, 그래도 모자라면 EXTRA(표에 없는 낱말, 뜻은 손으로).
- 한글 독음은 전부 tools/rd_pt.py 로 만든다(손으로 쓰지 않음). 칸의 「한글로」(ko)만 손으로 쓰되 rd_pt 표기 규칙을 따른다.
- 그림(svg)은 assets/images/articulation/<이름>.svg — tools/sagittal_pt.py 가 CC0 조음도에서 만든다.
사용: python3 tools/build_letters_pt.py
"""
import csv
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
import rd_pt  # noqa: E402
from rd_pt import rd  # noqa: E402

V = 'aeiouáàâãéêíóôõú'
NV = f'(?![{V}h])'  # 뒤에 모음이 오지 않음
L01 = 260  # L0·L1 = 1~260위
MAXN = 12
SKIP = {'merda', 'caralho', 'foda', 'foder', 'fodido', 'puta', 'porra', 'cabrão', 'cona', 'piça', 'gajo', 'gaja',  # 욕·속어
        'maria', 'joão', 'josé', 'zé', 'inês', 'antónio', 'chico', 'manuel', 'pedro', 'paulo', 'carlos', 'ana', 'rita',  # 사람 이름
        'ah', 'ai', 'ó', 'pá', 'hã', 'ê', 'oh', 'eh', 'matar', 'morrer', 'morte', 'padre', 'deus'}  # 감탄사·무거운 말
EXTRA = {  # 절벽 단어표 밖이지만 그 소리의 대표 낱말 — 뜻은 손으로
    'cães': '개들', 'pães': '빵들', 'lições': '수업들', 'limões': '레몬들', 'maçã': '사과', 'lã': '양털', 'três': '셋', 'cinco': '다섯',
    'zero': '영(0)', 'vezes': '번(여러 번)', 'xícara': '찻잔', 'táxi': '택시', 'exame': '시험', 'próximo': '다음', 'cidade': '도시',
    'telefone': '전화', 'português': '포르투갈어', 'lâmpada': '전구', 'chá': '차(마시는)', 'peixe': '물고기',
    'está': '(그것이) 있다 · estar', 'às': '~에(a + as)', 'corações': '마음들', 'canções': '노래들'
}

# ── 가르치는 차례(단계) ──
STEPS = [
    (1, '같은 글자, 다른 소리', '1단계 — 영어와 모양은 같은데 소리가 다른 글자. p·t·c 는 된소리, h 는 읽지 않고, 단어 첫 r 은 「ㅎ」입니다.'),
    (2, '특수 글자·두 글자 소리', '2단계 — ç·lh·nh·ch 처럼 영어에 없거나 두 글자가 한 소리인 것. 음절 끝 s 는 「쉬」가 유럽판의 표시입니다.'),
    (3, '콧소리 모음', '3단계 — ã·õ 와 모음 뒤 m·n 은 받침이 아니라 콧소리 모음입니다. 혀를 닫지 말고 코로 숨을 함께.'),
    (4, '약해지는 모음', '4단계 — 강세 없는 e 는 「으」로 약해지거나 사라지고, o 는 「우」가 됩니다. 유럽판이 빠르게 들리는 이유입니다.'),
    (5, '악센트와 강세', '5단계 — 부호는 강세 자리와 입을 여는 정도를 알려 줍니다. 부호가 없으면 끝 글자로 강세 자리를 찾습니다.'),
]


def U(key, step, glyph, cap, name, ipa, ko, why, lines, place, svg, pat, prefer=(), approx=False, say=None, exclude=()):
    return dict(key=key, step=step, glyph=glyph, cap=cap, name=name, ipa=ipa, ko=ko, why=why, lines=list(lines), place=place, svg=svg,
                approx=approx, _pat=pat, _prefer=list(prefer), _say=say, _exclude=set(exclude))


# place: bilabial·labiodental·dental·alveolar·postalveolar·palatal·velar·uvular·vowel·none
# svg: assets/images/articulation/<svg>.svg — approx=True 이면 딱 그 소리의 그림이 없어 가장 가까운 소리의 그림
UNITS = [
    # ── 1단계: 같은 글자, 다른 소리 ──
    U('p', 1, 'p', 'P', '페', 'p', 'ㅃ', '영어 p 처럼 숨을 내뿜지 않습니다 — 「파」가 아니라 「빠」.',
      ['두 입술을 닫았다가 숨을 거의 내지 않고 터뜨립니다.', 'para 빠라, pai 빠이 — 「ㅍ」으로 읽으면 너무 셉니다.'],
      'bilabial', 'p', r'p(?!h)', ['para', 'por', 'pai', 'pessoa', 'pouco']),
    U('t', 1, 't', 'T', '떼', 't', 'ㄸ', '숨을 내뿜지 않는 「ㄸ」, ti 도 「치」가 되지 않습니다(브라질판과 다름).',
      ['혀끝을 윗니 뒤에 대고 숨을 적게.', 'tu 뚜, noite 노이뜨, tempo 뗌뿌.'],
      'dental', 't', r't', ['tu', 'ter', 'tempo', 'tudo', 'noite', 'tarde']),
    U('c', 1, 'c', 'C', '쎄', 'k', 'ㄲ', 'a·o·u 와 자음 앞의 c 는 「ㄲ」 — 영어 k 보다 숨이 적습니다.',
      ['혀 뒤를 여린입천장에 붙였다가 숨을 적게 터뜨립니다.', 'casa 까자, como 꼬무, claro 끌라루.', 'e·i 앞의 c 는 「ㅆ」(다음 칸).'],
      'velar', 'k', r'c(?![eiéêíh])', ['casa', 'como', 'coisa', 'cá', 'claro']),
    U('ce', 1, 'ce·ci', 'Ce·Ci', 'e·i 앞의 c', 's', 'ㅆ', '같은 c 인데 e·i 앞에서는 「ㅆ」 소리 — 「께」가 아닙니다.',
      ['혀끝을 윗잇몸에 가까이 대고 바람을 냅니다.', 'acontecer 아꼰뜨쎄르, certo 쎄르뚜.', 'a·o·u 앞에서 「ㅆ」을 내려면 ç(2단계)를 씁니다.'],
      'alveolar', 's_laminal', r'c[eiéêí]', ['certo', 'certeza', 'conhecer', 'acontecer', 'parecer']),
    U('g', 1, 'g', 'G', '제', 'ɡ', 'ㄱ', 'a·o·u 와 자음 앞의 g 는 「ㄱ」 — 목청이 처음부터 울립니다.',
      ['혀 뒤를 여린입천장에 붙였다 떼며 목청을 울립니다.', 'gostar 구쉬따르, agora 아고라, obrigado 오브리가두.', 'e·i 앞의 g 는 「ㅈ」(2단계).'],
      'velar', 'g', r'g(?=[aáâãoóôõuúlr])', ['gostar', 'agora', 'obrigado', 'amigo', 'logo']),
    U('d', 1, 'd', 'D', '데', 'd', 'ㄷ', 'di 가 「지」가 되지 않습니다(브라질판과 다름) — dia 는 「디아」.',
      ['혀끝을 윗니 뒤에 대고 목청을 울리며 뗍니다.', '모음 사이에서는 혀를 살짝만 대어 부드럽게: nada 나다, tudo 뚜두.'],
      'dental', 'd', r'd', ['dia', 'dar', 'dizer', 'nada', 'tudo', 'verdade']),
    U('h', 1, 'h', 'H', '아가', '—', '(소리 없음)', '낱말 첫 h 는 읽지 않습니다 — hoje 는 「호제」가 아니라 「오즈」.',
      ['h 는 소리가 없고, ch·lh·nh 처럼 다른 글자와 짝을 지을 때만 일을 합니다.', 'hora 오라, homem 오멩.'],
      'none', '', r'^h', ['hoje', 'hora', 'homem', 'haver', 'história']),
    U('r', 1, 'r', 'R', '에르', 'ɾ', 'ㄹ', '모음 사이·자음 뒤의 r 은 혀끝을 한 번 튕기는 「ㄹ」 — 영어 r 처럼 혀를 말지 않습니다.',
      ['혀끝으로 윗잇몸을 한 번 톡 칩니다(한국어 「아라」의 ㄹ).', 'para 빠라, agora 아고라, obrigado 오브리가두.', '낱말 첫 r 과 rr 은 「ㅎ」(2단계).'],
      'alveolar', 'd', rf'(?<=[{V}])r(?=[{V}])|(?<=[bcdfgptv])r', ['para', 'agora', 'hora', 'outro', 'obrigado', 'claro'], approx=True),
    U('l', 1, 'l', 'L', '엘르', 'l · ɫ', 'ㄹ', '모음 사이 l 은 「ㄹㄹ」(olá 올라), 음절 끝 l 은 혀 뒤를 들어 어둡게 냅니다.',
      ['혀끝을 윗잇몸에 대고 옆으로 소리를 흘립니다.', '음절 끝 l 은 「우」에 가깝게 들리기도 합니다: mal 말, Portugal 뿌르뚜갈.'],
      'alveolar', 'd', rf'l(?=[^{V}h]|$)', ['mal', 'algum', 'voltar', 'qual', 'talvez', 'Portugal'], approx=True),
    U('v', 1, 'v', 'V', '베', 'v', 'ㅂ', '한글로는 「ㅂ」이지만 b 와 다른 소리 — 입술을 닫지 않습니다.',
      ['윗니를 아랫입술에 가볍게 대고 목청을 울리며 바람을 냅니다.', 'vida 비다, vez 베쉬, você 부쎄.'],
      'labiodental', 'v', r'v', ['ver', 'vida', 'vez', 'vir', 'você', 'voltar']),
    U('qu', 1, 'qu·gu', 'Qu·Gu', 'q 와 u', 'k · kw', 'ㄲ · 꽈', 'que·qui·gue·gui 의 u 는 읽지 않습니다 — que 는 「꾸에」가 아니라 「끄」.',
      ['e·i 앞: u 를 읽지 않음 — aqui 아끼, ninguém 닝겡.', 'a·o 앞: u 를 읽음 — quando 꽌두, qual 꽐.'],
      'velar', 'k', r'qu|gu(?=[eiéêí])', ['que', 'quem', 'aqui', 'quando', 'qual', 'ninguém']),
    # ── 2단계: 특수 글자·두 글자 소리 ──
    U('cc', 2, 'ç', 'Ç', 'c 세디유', 's', 'ㅆ', 'c 밑에 꼬리(세디유)가 붙으면 a·o·u 앞에서도 「ㅆ」.',
      ['혀끝을 윗잇몸에 가까이 대고 바람을 냅니다.', 'começar 꾸므싸르, cabeça 까베싸, coração 꾸라싸웅.'],
      'alveolar', 's_laminal', r'ç', ['começar', 'cabeça', 'criança', 'coração']),
    U('ch', 2, 'ch', 'Ch', 'c 와 h', 'ʃ', 'ㅅ(샤·쉬)', '영어 ch(「치」)가 아니라 sh 와 같은 「쉬」 소리.',
      ['입술을 조금 내밀고 혀를 잇몸 뒤로 들어 「쉬」.', 'chegar 쉬가르, achar 아샤르, chamar 샤마르.'],
      'postalveolar', 'sh_laminal', r'ch', ['chegar', 'achar', 'chamar', 'chá']),
    U('lh', 2, 'lh', 'Lh', 'l 과 h', 'ʎ', 'ㄹ리(류·랴)', '두 글자가 한 소리 — 혀 가운데를 입천장에 붙인 「ㄹ」에 「이」를 살짝 섞습니다.',
      ['혓바닥을 센입천장에 넓게 대고 옆으로 소리를 흘립니다.', 'filho 필류, mulher 물례르, trabalho 트라발류.'],
      'palatal', 'gj', r'lh', ['filho', 'mulher', 'olhar', 'trabalho', 'velho'], approx=True),
    U('nh', 2, 'nh', 'Nh', 'n 과 h', 'ɲ', 'ㅇ+니(뉴·냐)', '두 글자가 한 소리 — 스페인어 ñ 와 같은 「니」 소리(「느허」가 아님).',
      ['혓바닥을 센입천장에 대고 코로 소리를 냅니다.', 'senhor 쎙요르, amanhã 아망양, dinheiro 딩예이루.'],
      'palatal', 'nj', r'nh', ['senhor', 'senhora', 'amanhã', 'dinheiro', 'conhecer']),
    U('j', 2, 'j·ge·gi', 'J·Ge·Gi', 'j 와 e·i 앞의 g', 'ʒ', 'ㅈ', '영어 j(「쥐」 터뜨림)가 아니라 막지 않고 흘리는 「ㅈ」 — 프랑스어 j 와 같습니다.',
      ['입술을 내밀고 혀를 잇몸 뒤로 들어 「쉬」를 목청 울려 냅니다.', 'já 자, hoje 오즈, gente 젠뜨.'],
      'postalveolar', 'sh_laminal', r'j|g(?=[eiéêí])', ['já', 'hoje', 'gente', 'ajudar', 'longe'], approx=True),
    U('rr', 2, 'rr', 'R·rr', '첫 r 과 rr', 'ʁ', 'ㅎ', '낱말 첫 r·rr·n/l/s 뒤 r 은 「ㄹ」이 아니라 목 안쪽에서 긁는 「ㅎ」.',
      ['혀 뒤를 목젖 쪽으로 들어 가래 끓듯 거칠게 냅니다.', 'carro 까후, terra 떼하, razão 하자웅.', 'caro(비싼) 까루 ↔ carro(차) 까후.'],
      'uvular', 'uvular_r', r'^r|rr|(?<=[nls])r', ['carro', 'terra', 'razão', 'rua', 'correr']),
    U('s', 2, 's·ss', 'S·ss', '첫 s 와 ss', 's', 'ㅆ', '낱말 첫 s 와 ss 는 언제나 「ㅆ」 — 모음 사이 ss 는 「ㅈ」이 되지 않게 겹쳐 쓴 것.',
      ['혀끝을 윗잇몸에 가까이 대고 바람을 냅니다.', 'sim 씽, saber 싸베르, isso 이쑤, pessoa 뻬쏘아.'],
      'alveolar', 's_laminal', rf'^s|ss|(?<=[nlr])s(?=[{V}])', ['sim', 'saber', 'isso', 'nosso', 'pessoa', 'passar']),
    U('z', 2, 's·z', 'S·Z', '모음 사이 s 와 z', 'z', 'ㅈ', '모음 사이의 s 하나는 「ㅆ」이 아니라 「ㅈ」 — casa 는 「까사」가 아니라 「까자」.',
      ['「ㅆ」 자리에서 목청을 울립니다(영어 z).', 'casa 까자, coisa 꼬이자, fazer 파제르, razão 하자웅.'],
      'alveolar', 'z_laminal', rf'(?<=[{V}])s(?=[{V}])|z(?=[{V}])', ['casa', 'coisa', 'fazer', 'dizer', 'quase', 'música']),
    U('sh', 2, '끝 s', '-s·-z', '음절 끝 s·z', 'ʃ · ʒ', '쉬 · 쥬', '음절 끝 s·z 는 「스」가 아니라 「쉬」 — 유럽판을 알아보는 첫 표시입니다.',
      ['낱말 끝과 무성 자음 앞은 「쉬」: mais 마이쉬, isto 이쉬뚜, vez 베쉬.', 'b·d·g·m·n·l·r 앞은 「쥬」: mesmo 메쥬무.', '다음 낱말이 모음으로 시작하면 「즈」로 이어 읽습니다.'],
      'postalveolar', 'sh_laminal', rf'(?<!s)s(?![{V}s])|z$', ['mais', 'depois', 'isto', 'vez', 'mesmo', 'Lisboa']),
    U('x', 2, 'x', 'X', '쉬즈', 'ʃ', 'ㅅ(샤·쉬)', '영어 x(「크스」)가 아니라 대개 「쉬」 — 낱말에 따라 「ㅆ」·「ㅈ」·「크스」도 됩니다.',
      ['첫머리·ai·ei 뒤 x 는 「쉬」: deixar 데이샤르, baixo 바이슈.', '예외는 낱말마다 외웁니다: exame 이자므, próximo 쁘로씨무, táxi 딱씨.'],
      'postalveolar', 'sh_laminal', r'^x|(?<=[ain])x|(?<=e)x(?![aeiouáéíóúâêô])', ['deixar', 'deixa', 'baixo', 'peixe', 'caixa']),
    # ── 3단계: 콧소리 모음 ──
    U('an', 3, 'ã', 'Ã', '틸 붙은 a', 'ɐ̃', '앙', '물결표(~)는 콧소리 표시 — 받침 ㅇ 처럼 들리지만 혀를 닫지 않습니다.',
      ['입을 덜 벌린 「어」를 코로 숨을 함께 내며 길게.', 'amanhã 아망양, irmã 이르망.'],
      'vowel', 'neutral', r'ã(?![oe])', ['amanhã', 'irmã', 'manhã', 'maçã', 'lã'], approx=True),
    U('ao', 3, 'ão', 'Ão', 'ão', 'ɐ̃w̃', '아웅', '두 글자지만 한 음절 — 「아오」가 아니라 짧은 「아웅」을 코로.',
      ['「어」를 코로 내다가 입술을 오므려 「우」로 닫습니다.', 'não 나웅, então 엔따웅, mão 마웅.', '-am 으로 끝나는 동사(falam)도 같은 소리입니다.'],
      'vowel', 'neutral', r'ão', ['não', 'então', 'tão', 'mão', 'razão', 'coração'], approx=True),
    U('ae', 3, 'ãe', 'Ãe', 'ãe', 'ɐ̃j̃', '아잉', '「아에」가 아니라 한 음절 「아잉」 — mãe 는 「마잉」.',
      ['「어」를 코로 내다가 혀를 올려 「이」로 닫습니다.', 'mãe 마잉, cães 까잉쉬.'],
      'vowel', 'neutral', r'ãe', ['mãe', 'cães', 'pães'], approx=True),
    U('oe', 3, 'õe', 'Õe', 'õe', 'õj̃', '오잉', '「오에」가 아니라 한 음절 「오잉」 — -ão 의 복수형(lição → lições)에 많이 나옵니다.',
      ['「오」를 코로 내다가 「이」로 닫습니다.', 'põe 뽀잉, lições 리쏘잉쉬.'],
      'vowel', 'uh_vowel', r'õe', ['põe', 'lições', 'limões', 'corações', 'canções'], approx=True),
    U('am', 3, 'am·an', 'Am·An', '자음 앞 am·an', 'ɐ̃', '앙(암·안)', '자음 앞의 m·n 은 받침이 아니라 앞 a 를 콧소리로 만드는 표시.',
      ['입을 닫거나 혀를 붙이지 말고 「어」를 코로.', 'quando 꽌두, tanto 딴뚜, também 땀벵.'],
      'vowel', 'neutral', rf'[aâ][mn](?=[^{V}h])', ['quando', 'tanto', 'também', 'andar', 'antes'], approx=True),
    U('en', 3, 'em·en', 'Em·En', '자음 앞 em·en', 'ẽ', '엥(엠·엔)', '자음 앞 em·en 도 받침이 아니라 콧소리 「에」.',
      ['「에」를 코로 숨을 함께 내며.', 'sempre 쎔프르, tempo 뗌뿌, entre 엔트르, então 엔따웅.'],
      'vowel', 'eh_vowel', rf'[eê][mn](?=[^{V}h])(?!s$)', ['sempre', 'tempo', 'entre', 'então', 'pensar'], approx=True),
    U('em', 3, '-em', '-em', '낱말 끝 em', 'ɐ̃j̃', '앵 · 엥', '낱말 끝 -em 은 「엠」이 아니라 「앵이」에 가까운 콧소리 — mãe 의 「아잉」과 같은 소리입니다.',
      ['입술을 닫지 말고 「어이」를 코로 한 음절에.', 'em 앵, bem 벵, também 땀벵, ninguém 닝겡.'],
      'vowel', 'neutral', r'[eé]m$|[eé]ns$', ['em', 'bem', 'também', 'quem', 'sem', 'ninguém'], approx=True),
    U('in', 3, 'im·in', 'Im·In', '자음 앞·끝 im·in', 'ĩ', '잉(인)', '「임」·「인」이 아니라 「이」를 코로 — sim 은 「씽」.',
      ['「이」를 코로 숨을 함께 내며 입술을 닫지 않습니다.', 'sim 씽, fim 핑, ainda 아인다.'],
      'vowel', 'i_vowel', rf'[ií][mn](?![{V}h])', ['sim', 'fim', 'assim', 'ainda'], approx=True),
    U('on', 3, 'om·on', 'Om·On', '자음 앞·끝 om·on', 'õ', '옹(온)', '「옴」·「온」이 아니라 「오」를 코로 — bom 은 「봉」.',
      ['입술을 둥글게 「오」를 코로.', 'com 꽁, bom 봉, onde 옹드.'],
      'vowel', 'uh_vowel', rf'[oô][mn](?![{V}h])', ['com', 'bom', 'onde', 'contar', 'pronto'], approx=True),
    U('un', 3, 'um·un', 'Um·Un', '자음 앞·끝 um·un', 'ũ', '웅(운)', '「움」·「운」이 아니라 「우」를 코로 — um 은 「웅」.',
      ['입술을 내밀어 「우」를 코로.', 'um 웅, algum 알궁, nunca 눙까, mundo 문두.'],
      'vowel', 'u', rf'[uú][mn](?![{V}h])', ['um', 'algum', 'nunca', 'mundo', 'nenhum'], approx=True),
    # ── 4단계: 약해지는 모음 ──
    U('re', 4, 'e', 'E', '강세 없는 e', 'ɨ', '으', '강세 없는 e 는 「에」가 아니라 「으」로 약해지거나 거의 사라집니다.',
      ['입을 거의 벌리지 않고 짧은 「으」 — 낱말 끝 e 는 거의 안 들립니다.', 'de 드, noite 노이뜨, verdade 브르다드, pequeno 쁘께누.'],
      'vowel', 'ih_vowel', None, ['de', 'que', 'noite', 'gente', 'verdade', 'pequeno'], approx=True),
    U('ro', 4, 'o', 'O', '강세 없는 o', 'u', '우', '강세 없는 o 는 「오」가 아니라 「우」 — obrigado 는 「오브리가도」가 아니라 「오브리가두」.',
      ['입술을 둥글게 내민 짧은 「우」.', 'como 꼬무, tempo 뗌뿌, poder 뿌데르, porque 뿌르끄.'],
      'vowel', 'u', None, ['obrigado', 'como', 'tempo', 'todo', 'poder', 'porque']),
    U('ra', 4, 'a', 'A', '강세 없는 a', 'ɐ', '아(약하게)', '강세 없는 a 는 입을 덜 벌린 「어」 쪽 — 한글로는 「아」로 적지만 약하게 읽습니다.',
      ['입을 반쯤만 벌린 짧은 「아/어」.', 'casa 까자 — 앞 a 는 또렷이, 뒤 a 는 약하게.'],
      'vowel', 'neutral', rf'^[^áàâãéêíóôõú]*[{V}][^{V}]+as?$', ['casa', 'para', 'nada', 'agora', 'coisa', 'hora'], approx=True),
    U('es', 4, 'es-', 'Es-', '낱말 첫 es', 'ɨʃ', '이쉬', '낱말 첫 es- 는 「에스」가 아니라 「이쉬」 — 약해진 e 와 끝 s(쉬)가 만난 소리.',
      ['e 를 짧은 「이/으」로, s 를 「쉬」로.', 'estar 이쉬따르, esperar 이쉬쁘라르.'],
      'vowel', 'ih_vowel', rf'^h?es(?![{V}])', ['estar', 'esperar', 'estás', 'espera', 'história', 'escola'], approx=True),
    # ── 5단계: 악센트와 강세 ──
    U('aa', 5, 'á', 'Á', '아센뚜 아구두', 'a', '아(강세)', '부호(´)가 있는 음절을 세게, 입을 크게 벌린 「아」.',
      ['´(아구두) = 강세 자리 + 열린 모음.', 'já 자, está 이쉬따, olá 올라.'],
      'vowel', 'a_vowel', r'á', ['já', 'lá', 'está', 'cá', 'olá', 'água']),
    U('ee', 5, 'é', 'É', 'e 아구두', 'ɛ', '에(크게)', 'é 는 입을 크게 벌린 열린 「에」(애 쪽) — ê 와 다른 소리.',
      ['입을 크게 벌린 「에」를 세게.', 'é 에, até 아떼, café 까페, pé 뻬.'],
      'vowel', 'eh_vowel', r'é(?![mn])', ['é', 'até', 'pé', 'café', 'sério']),
    U('oo', 5, 'ó', 'Ó', 'o 아구두', 'ɔ', '오(크게)', 'ó 는 입을 크게 벌린 열린 「오」 — avó(할머니)와 avô(할아버지)는 이것만 다릅니다.',
      ['「어」와 「오」 사이처럼 입을 크게.', 'só 쏘, nós 노쉬, história 이쉬또리아.'],
      'vowel', 'uh_vowel', r'ó', ['só', 'nós', 'avó', 'história', 'próximo'], approx=True),
    U('ac', 5, 'â', 'Â', 'a 시르쿵플렉수', 'ɐ', '아(작게)', '^(시르쿵플렉수)는 강세 자리 + 닫힌 모음 — â 는 입을 덜 벌린 「어」 쪽.',
      ['강세는 있지만 입을 반쯤만 벌린 「아/어」.', 'câmara 까마라, lâmpada 람빠다.'],
      'vowel', 'neutral', r'â', ['câmara', 'lâmpada'], approx=True),
    U('ec', 5, 'ê', 'Ê', 'e 시르쿵플렉수', 'e', '에(작게)', 'ê 는 입을 덜 벌린 닫힌 「에」 — é 보다 「이」 쪽.',
      ['입을 조금만 벌린 「에」를 세게.', 'você 부쎄, mês 메쉬, porquê 뽀르께.'],
      'vowel', 'eh_vowel', r'ê(?![mn])', ['você', 'quê', 'porquê', 'mês', 'três'], approx=True),
    U('oc', 5, 'ô', 'Ô', 'o 시르쿵플렉수', 'o', '오(작게)', 'ô 는 입술을 둥글게 모은 닫힌 「오」 — ó 보다 「우」 쪽.',
      ['입술을 둥글게 모아 「오」를 세게.', 'avô 아보, pôr 뽀르.'],
      'vowel', 'uh_vowel', r'ô', ['avô', 'pôr'], approx=True),
    U('iu', 5, 'í·ú', 'Í·Ú', 'i·u 아구두', 'i · u', '이 · 우(강세)', 'i·u 위의 ´ 는 소리를 바꾸지 않고 강세 자리만 알려 줍니다.',
      ['aí 아이 — 「아이」 두 음절, 뒤 「이」를 세게.', 'música 무지까, último 울띠무.'],
      'vowel', 'i_vowel', r'[íú]', ['aí', 'música', 'família', 'último']),
    U('ag', 5, 'à', 'À', 'a 그라브', 'a', '아', '`(그라브)는 강세가 아니라 a + a 가 합쳐졌다는 표시 — 소리는 a 와 같습니다.',
      ['à = a(~로) + a(그) — 「아」 한 번.', 'às 아쉬 = a + as.'],
      'vowel', 'a_vowel', r'^às?$', ['à', 'às']),
    U('st', 5, '강세', 'cA·sa', '부호 없는 강세', 'ˈ', '굵게 한 음절', '부호가 없으면 끝 글자를 봅니다 — a·e·o(s)·am·em 으로 끝나면 끝에서 둘째, 그 밖은 마지막 음절.',
      ['끝에서 둘째: CA-sa, TEM-po, o-bri-GA-do.', '마지막: fa-LAR, a-MOR, Por-tu-GAL, a-QUI.', '강세 음절만 또렷하고 나머지 모음은 4단계처럼 약해집니다.'],
      'none', '', None, ['casa', 'tempo', 'obrigado', 'falar', 'amor', 'aqui', 'Portugal', 'cidade']),
]


def reduced(w):
    """rd_pt.word() 와 같은 차례로 모음 약화를 계산 → {'e','o','es'} 중 일어난 것."""
    key = w.lower()
    out = set()
    r = rd(key)
    if key in rd_pt.EXC:  # 예외 낱말: 끝 e(s)·o(s) 가 「으」·「우」로 적혔는지만 본다
        if re.search(r'[^aeiou]es?$', key) and re.search('[\u3131-\ud7a3]$', r) and (ord(r.rstrip('쉬')[-1:] or '가') - 0xAC00) // 28 % 21 == 18:
            out.add('e')
        if re.search(r'[^aeiouã]os?$', key) and r.rstrip('쉬').endswith(('우', '무', '뚜', '두', '쑤', '꾸', '구', '누', '루', '부', '수', '주')):
            out.add('o')
        return out
    t = rd_pt.tokens(key)
    vs = [i for i, x in enumerate(t) if x[0] == 'V']
    before = list(t)
    if len(vs) > 1 and not key.endswith('z') and not re.search('[áàâéêíóôú][^aeiou]*$', key):
        last = vs[-1]
        tail = t[last + 1:]
        if not tail or tail == [('S',)]:
            if t[last][1] == 'ㅗ':
                t[last] = ('V', 'ㅜ')
            elif t[last][1] == 'ㅔ':
                t[last] = ('V', 'ㅡ')
    if key.startswith('es') and len(vs) > 1 and t and t[0][1:] == ('ㅔ',):
        t[0] = ('V', 'ㅣ')
        out.add('es')
    rd_pt.reduce_pretonic(key, t)
    for a, b in zip(before, t):
        if a != b and a[0] == 'V':
            if a[1] == 'ㅔ' and b[1] == 'ㅡ':
                out.add('e')
            if a[1] == 'ㅗ' and b[1] == 'ㅜ':
                out.add('o')
    return out


def main():
    rows = list(csv.DictReader(open(ROOT / 'assets/data/freq/cliff_pt_PT.csv', encoding='utf-8')))
    words = [(int(r['rank']), r['word'], r['ko']) for r in rows if r['word'] not in SKIP and '-' not in r['word']]
    gloss = {w: ko for _, w, ko in words}
    rank = {w: n for n, w, _ in words}
    out_units = []
    for u in UNITS:
        pat = re.compile(u['_pat']) if u['_pat'] else None
        key = u['key']

        def ok(w):
            lw = w.lower()
            if lw in u['_exclude']:
                return False
            if key in ('re', 'ro'):
                return ({'re': 'e', 'ro': 'o'}[key]) in reduced(lw)
            if key == 'es':
                return bool(pat.search(lw)) and rd(lw).startswith('이')
            if key == 'x':
                return bool(pat.search(lw)) and lw not in ('exame', 'exemplo', 'próximo', 'táxi', 'texto', 'sexo')
            if key == 'ra':
                return bool(pat.search(lw)) and len(re.findall(f'[{V}]+', lw)) >= 2 and lw not in rd_pt.EXC
            return bool(pat and pat.search(lw))

        chosen = []
        for w in u['_prefer']:
            lw = w.lower()
            if lw in gloss or lw in EXTRA:
                chosen.append(w)
            else:
                print(f'  ! {key}: 우선 낱말 {w} 뜻 없음 — 뺌', file=sys.stderr)
        for lim in (L01, 10 ** 9):
            for n, w, _ in words:
                if len(chosen) >= MAXN:
                    break
                if n <= lim and w not in [c.lower() for c in chosen] and ok(w):
                    chosen.append(w)
        ex = []
        for w in chosen[:MAXN]:
            lw = w.lower()
            ex.append({'w': w, 'ko': gloss.get(lw) or EXTRA[lw], 'rd': rd(w), 'r': rank.get(lw, 0)})
        d = {k: v for k, v in u.items() if not k.startswith('_')}
        d['say'] = u['_say'] or (ex[0]['w'] if ex else u['glyph'])
        d['examples'] = ex
        out_units.append(d)
        l01 = sum(1 for e in ex if 0 < e['r'] <= L01)
        print(f"{u['step']} {u['glyph']:8} {len(ex):2}개(L0·L1 {l01}) " + ' '.join(f"{e['w']}={e['rd']}" for e in ex))
    data = {
        'meta': {
            'note': '글자와 발음(pt-PT) — tools/build_letters_pt.py 가 만든다. 손으로 고치지 말 것. 예시 낱말 r = 절벽 단어표 순위(0 = 표 밖), rd = tools/rd_pt.py.',
            'steps': [{'id': i, 'label': l, 'lead': lead} for i, l, lead in STEPS],
        },
        'units': out_units,
    }
    p = ROOT / 'assets/data/alphabet/pt_letters.json'
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'→ {p.relative_to(ROOT)} · {len(out_units)}칸')


if __name__ == '__main__':
    main()
