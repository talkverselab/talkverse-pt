#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 — 200문장을 상황 묶음(12문장 안팎)으로 나눠 앱 자료를 만든다 + L0 낱말 커버 재기.
  ~/.venvs/pt_nlp/bin/python tools/l0_sentences_pt.py
  data/review/l0/l0_src.txt(포르투갈어 | 뜻 [| 독음], `## n` = 옛 n일째) → assets/data/sentences/l0_sentences_pt.json

2026-12-02 처음 판: 하루 20문장 × 10일(Claude 초안, 리뷰 없이 게시 — 사용자 지시).
2026-12-03 베트남어앱 구조로 다시 묶음(vi 커밋 502328f·4667a0c): 같은 200문장·같은 id·같은 글(녹음이 글자로 찾아지므로 글을 바꾸지 말 것)을
  상황 17묶음(첫 인사·카페·가게·길…)으로 나누고 동네 지도의 장소(places)에 건다. 묶음마다 새 낱말(L0 낱말 가운데 그 묶음에서 처음 나오는 것)과
  문법 한 장(GRAMMAR 표에서 그 묶음에 많이 나오는 것 4개)을 미리 뽑아 둔다. 옛 일차 → 문장 id 표(v1_days)는 앱이 옛 진도를 옮길 때 쓴다.
L0 낱말 = 빈도표(data/cliff/pt_PT_lemma_freq.csv) 1~45위. 재는 값 = 그 낱말 중 문장에 한 번이라도 나온 것 / 전체.
낱말 맞추기는 빈도표를 셀 때와 같은 규칙(tools/cliff_levels_pt.py 의 split_clitics·norm)."""
import csv, json, re, sys
from collections import Counter
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

L0_END = 45

# 동네 지도의 장소 — ix·iy = 그림 지도 자리, ko map_places.json 그대로(서버 art/map/pt/l0_town.jpg, 모든 나라 같은 배치). 이름만 포르투갈 동네에 맞춤. x·y = 옛 빌드의 코드 지도 자리
PLACES = [
    {'id': 'home', 'name': '집', 'emoji': '🏠', 'x': 0.88, 'y': 0.5, 'ix': 0.213, 'iy': 0.175},
    {'id': 'store', 'name': '가게', 'emoji': '🛍️', 'x': 0.68, 'y': 0.62, 'ix': 0.428, 'iy': 0.175},
    {'id': 'cafe', 'name': '카페', 'emoji': '☕', 'x': 0.3, 'y': 0.62, 'ix': 0.63, 'iy': 0.2},
    {'id': 'office', 'name': '회사', 'emoji': '🏢', 'x': 0.5, 'y': 0.44, 'ix': 0.819, 'iy': 0.15},
    {'id': 'school', 'name': '학교', 'emoji': '🏫', 'x': 0.8, 'y': 0.22, 'ix': 0.199, 'iy': 0.392},
    {'id': 'subway', 'name': '지하철역', 'emoji': '🚇', 'x': 0.55, 'y': 0.16, 'ix': 0.43, 'iy': 0.475},
    {'id': 'bus', 'name': '트램 정류장', 'emoji': '🚋', 'x': 0.22, 'y': 0.3, 'ix': 0.574, 'iy': 0.692},
    {'id': 'park', 'name': '공원', 'emoji': '🌳', 'x': 0.14, 'y': 0.78, 'ix': 0.169, 'iy': 0.734},
]

# 상황 묶음 — (id, 이름, 장소, 문장 번호). 차례 = 배우는 차례(쉬운 것부터). 문장 번호 = s001… 의 수.
# 첫 묶음은 옛 1일째(s001~s020) 안에서만 골랐다 — 옛 판에서 1일째를 끝낸 사람이 첫 묶음을 끝낸 것으로 옮겨지게.
SITUATIONS = [
    ('sit01', '첫 인사', 'office', [1, 2, 3, 4, 5, 6, 7, 8, 9, 19, 20, 18]),
    ('sit02', '고마워요·미안해요', 'bus', [10, 11, 12, 13, 14, 15, 16, 156, 157, 96, 125, 40]),
    ('sit03', '처음 만난 사람', 'office', [21, 22, 23, 24, 25, 26, 27, 114, 164, 162, 161, 163]),
    ('sit04', '못 알아들었을 때', 'school', [28, 29, 30, 41, 47, 48, 49, 50, 51, 52, 53, 93]),
    ('sit05', '카페에서 주문', 'cafe', [42, 43, 103, 107, 108, 115, 116, 117, 118, 58, 119, 120]),
    ('sit06', '가게에서 고르기', 'store', [101, 102, 104, 105, 106, 109, 110, 111, 112, 97, 98, 100]),
    ('sit07', '어디야? 지금 가!', 'bus', [61, 62, 63, 64, 65, 66, 67, 77, 78, 69, 70, 113]),
    ('sit08', '동네 둘러보기', 'park', [79, 80, 68, 44, 45, 165, 169, 76, 75, 74, 38, 36]),
    ('sit09', '약속 잡기', 'cafe', [56, 57, 46, 167, 168, 84, 85, 71, 72, 73, 34, 145]),
    ('sit10', '집에서 뭐 해?', 'home', [81, 82, 83, 55, 87, 88, 89, 90, 91, 92, 59, 60]),
    ('sit11', '내 생각 말하기', 'cafe', [31, 32, 33, 35, 37, 152, 153, 154, 148, 149, 150, 151]),
    ('sit12', '누가 그랬어?', 'school', [121, 122, 123, 124, 126, 127, 128, 129, 130, 131, 132, 134]),
    ('sit13', '진지한 이야기', 'park', [54, 135, 136, 137, 138, 139, 140, 158, 160, 194, 183, 159]),
    ('sit14', '왜 안 와? 이유와 조건', 'home', [141, 142, 143, 144, 146, 147, 155, 94, 95, 181, 133]),
    ('sit15', '오랜만에 만난 친구', 'bus', [170, 171, 39, 172, 173, 174, 166, 197, 178, 175, 176, 182]),
    ('sit16', '친구 집에 초대', 'home', [191, 192, 185, 186, 187, 99, 184, 188, 189, 190, 193, 199]),
    ('sit17', '헤어질 때', 'subway', [17, 177, 86, 196, 200, 179, 180, 198, 195]),
]

# L0 낱말(1~45위)의 새 단어 카드 뜻 — 기본형으로 보여 준다
GLOSS = {
    'o': '그 (정관사 o·a·os·as)', 'de': '~의 · ~에서', 'ser': '~이다 (정체·출신)', 'que': '~라는 것 · 무엇', 'não': '아니 · 안 ~',
    'eu': '나', 'a': '~에게 · ~로', 'um': '하나 · 어떤 (부정관사)', 'e': '그리고', 'em': '~에 · ~에서', 'estar': '~에 있다 · ~한 상태다',
    'ter': '가지다 · 있다', 'ele': '그 · 그 사람 (ela 그 여자)', 'se': '만약 ~면', 'ir': '가다', 'para': '~로 · ~을 위해', 'tu': '너',
    'por': '~으로 · ~때문에', 'meu': '나의 (minha)', 'com': '~와 함께', 'fazer': '하다 · 만들다', 'dizer': '말하다', 'saber': '알다',
    'mas': '하지만', 'querer': '원하다', 'como': '어떻게 · ~처럼', 'poder': '~할 수 있다', 'mais': '더', 'ver': '보다', 'muito': '많이 · 아주',
    'já': '벌써 · 이제 · 곧', 'bem': '잘 · 좋게', 'isso': '그것', 'sim': '응 · 네', 'seu': '당신의 · 그의 (sua)', 'haver': '있다 (há)',
    'bom': '좋은 (boa)', 'este': '이 · 이것 (esta)', 'teu': '너의 (tua)', 'todo': '모든 (tudo 전부)', 'aqui': '여기', 'só': '오직 · ~만',
    'lá': '저기 · 거기', 'dar': '주다', 'nós': '우리',
}

# 문법 한 장 — 묶음 문장에 나온 횟수가 많은 것부터 4개(같은 사항이 묶음마다 되풀이되는 것이 뜻한 바, vi episode_grammar_intro 와 같음).
# (id, 제목, 설명, 정규식 — 소문자 문장에 맞춘다. 첫 번째로 잡힌 말을 예문에서 굵게)
GRAMMAR = [
    ('ser', 'ser — ~이다', '누구·무엇인지, 어디 출신인지는 ser. sou(나) · és(너) · é(그·당신) · somos(우리) · são(그들). 과거 foi(~였다).',
     r'\b(sou|és|é|somos|são|era|seja)\b'),
    ('estar', 'estar — 있다 · 지금 상태', '어디에 있는지, 지금 어떤 상태인지는 estar. estou · estás · está · estamos. Está bem = 좋아·알겠어.',
     r'\b(estou|estás|está|estamos|estão|estive|estava)\b'),
    ('estar_a', 'estar a + 동사원형 — ~하는 중', '포르투갈(유럽)에서는 「estar a + 원형」으로 지금 하고 있는 일을 말한다. Estou a ver um filme = 영화 보는 중.',
     r'\b(estou|estás|está|estamos|estava) a [a-zà-ü]+r\b'),
    ('e_que', '의문사 + é que', '묻는 말 뒤에 é que 를 붙이는 것이 입말에서 아주 흔하다. 뜻은 그대로. Onde é que estás? = Onde estás?',
     r'\b(que|onde|como|quem|porque|quanto) é que\b'),
    ('nao', 'não — 동사 바로 앞', '부정은 동사 바로 앞에 não 하나. Não sei = 몰라. 대답으로 Não. 만 써도 된다.',
     r'\bnão\b'),
    ('neg2', 'não … nada / ninguém', '「아무것도·아무도」는 não 와 함께 쓴다(이중 부정이 정상). Não há nada = 아무것도 없어.',
     r'\b(nada|ninguém)\b'),
    ('ter_de', 'ter de + 동사원형 — ~해야 한다', 'tenho de ir = 가야 해. 부정 não tens de = ~안 해도 돼.',
     r'\b(tenho|tens|tem|temos) de\b'),
    ('ir', 'ir — 가다 · ~할 거다', 'vou · vais · vai · vamos. 뒤에 동사원형이 오면 「~할 거야」: Vou ver = 볼게. Vamos lá! = 자, 가자!',
     r'\b(vou|vais|vai|vamos|vão)\b'),
    ('poder', 'poder — ~할 수 있다 · ~해도 돼?', 'posso · podes · pode · podemos + 동사원형. Podes …? 는 부탁, Posso …? 는 허락을 묻는 말.',
     r'\b(posso|podes|pode|podemos|puder)\b'),
    ('querer', 'querer — 원하다', 'quero · queres · quer. 주문할 때 Quero um café, por favor. 뒤에 동사원형이 오면 「~하고 싶다」.',
     r'\b(quero|queres|quer|queria|quiseres)\b'),
    ('saber', 'saber — 알다', 'sei(나) · sabes(너) · sabe. Não sei = 몰라. 과거 sabia = 알고 있었다.',
     r'\b(sei|sabes|sabe|sabia)\b'),
    ('clitic', '대명사를 동사 뒤에 — chamo-me', '긍정문에서는 me·te·lhe 를 동사 뒤에 붙임표로 붙인다: Chamo-me Alex. Dá-me isso. 부정·의문사 뒤에서는 앞으로: Não me digas.',
     r'\b[a-zà-ü]+-(me|te|lhe|nos|o|a)\b'),
    ('poss', 'o meu · a minha — 소유어 앞 관사', '포르투갈(유럽)에서는 소유어 앞에 관사를 붙인다: o meu(내 것) · a minha casa(우리 집) · o teu(네 것).',
     r'\b(o|a|os|as) (meu|minha|teu|tua|seu|sua)\b'),
    ('contr', 'de · em + 관사 = 줄임말', 'de+o = do, de+a = da, em+o = no, em+a = na, de+isto = disto, de+aqui = daqui. 늘 붙여 쓴다.',
     r'\b(do|da|dos|das|no|na|nos|nas|disto|disso|daqui|nisto)\b'),
    ('senhor', 'o senhor · a senhora — 존댓말', '처음 보는 어른·가게 손님에게는 tu 대신 o senhor(남자) · a senhora(여자) 와 3인칭 동사: O senhor é daqui?',
     r'\b(o senhor|a senhora|ao senhor)\b'),
    ('ja', 'já · ainda — 벌써 / 아직', 'já = 벌써·이제·곧(Já vou! 지금 가!) · ainda = 아직(Ainda não 아직 아니야).',
     r'\b(já|ainda)\b'),
    ('imp', 'tu 에게 하는 명령 — Vem cá!', '친구에게 시킬 때는 3인칭 현재형과 같은 꼴: vem(와) · fica(있어) · diz(말해) · dá(줘) · vê(봐) · fala(말해). 부정은 não digas 처럼 꼴이 바뀐다.',
     r'(^|[.!] )(vem|fica|diz|dá|vê|fala|faz|vai|deixa)\b'),
    ('se', 'se — 만약 ~면', 'Se puder, eu vou = 갈 수 있으면 갈게. se 뒤의 미래 일은 접속법 꼴(puder·quiseres·houver)이 된다.',
     r'\bse (eu|puder|quiseres|houver|não|calhar)\b|^se\b'),
    ('past', '과거 — fiz · foi · disse', '끝난 일은 완료 과거: fiz(내가 했다) · fez · disse(말했다) · deu(줬다) · foi(갔다/였다). Já fiz tudo = 다 했어.',
     r'\b(fiz|fez|foi|fui|disse|deu|estive|via|víamos)\b'),
    ('haver', 'há — ~이 있다 · ~전부터', '「있다」를 사람 없이 말할 때 há: O que é que há por aqui? 시간 앞에서는 「~전부터」: há um dia.',
     r'\b(há|houver)\b'),
    ('isto', 'isto · isso — 이것 / 그것', '가까운 것은 isto, 상대 쪽·방금 말한 것은 isso. 변하지 않는다. de+isto = disto.',
     r'\b(isto|isso|disto|disso|nisto)\b'),
    ('gostar', 'gostar de — 좋아하다', '좋아하는 것 앞에 꼭 de: Gosto de ti. de+isto = Gosto disto.',
     r'\bgost[a-z]* (de|disto|disso|nada)\b'),
]
GMAX = 4
# 새 단어 카드: L0 낱말(1~45위)을 먼저, 남는 자리에 그 묶음에서 처음 나오는 200위 안 낱말(뜻은 절벽 단어표, 고칠 것만 아래). 묶음당 최대 WMAX.
WMAX, EXTRA_END = 8, 200
KO_FIX = {'achar': '생각하다 (Acho que … ~인 것 같아)', 'senhor': '남자분 (o senhor = 당신, 존댓말)', 'obrigado': '고마워 (여자는 obrigada)',
          'coisa': '것 · 일', 'ficar': '머물다 · ~하게 되다', 'mal': '나쁘게 · 잘못', 'favor': '부탁 (por favor 부탁해요)', 'vez': '번 · 회',
          'cá': '여기 (이쪽)', 'algum': '어떤 · 몇몇', 'chamar': '부르다 (chamar-se 이름이 ~이다)', 'esse': '그 · 그것 (essa)',
          'razão': '이유 · 옳음 (ter razão 말이 맞다)', 'claro': '분명한 · 물론', 'mesmo': '같은 · 바로 그', 'tanto': '그만큼 (tanto faz 상관없어)',
          'até': '~까지 (Até já! 이따 봐)'}
RD_FIX = {'senhor': '쓰뇨르'}

src = (ROOT / 'tools/cliff_levels_pt.py').read_text(encoding='utf-8')
ns = {'re': re, 'json': json, 'ROOT': ROOT}
exec(src[src.index('FIX = json.load'):src.index('def levels_1201')], ns)
split_clitics, norm = ns['split_clitics'], ns['norm']
rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
L0 = [r['word'] for r in rows[:L0_END]]
rank = {r['word']: i + 1 for i, r in enumerate(rows)}
CLIFF_KO = {r['word']: r['ko'] for r in csv.DictReader(open(ROOT / 'assets/data/freq/cliff_pt_PT.csv', encoding='utf-8'))}
assert set(L0) <= set(GLOSS), set(L0) - set(GLOSS)
nlp = spacy.load('pt_core_news_md', disable=['parser', 'ner'])

# 1) 원고 읽기(옛 일차 그대로 — id 는 원고 차례)
days, cur = [], None
for line in open(ROOT / 'data/review/l0/l0_src.txt', encoding='utf-8'):
    line = line.strip()
    if line.startswith('## '):
        cur = []
        days.append(cur)
    elif line and not line.startswith('#'):
        tl, ko, *r = line.split('|')
        n = sum(len(d) for d in days) + 1
        cur.append({'id': f's{n:03d}', 'tl': tl, 'rd': r[0] if r else rd(tl), 'ko': ko})
by = {x['id']: x for d in days for x in d}

# 2) 상황 표 검사 — 200문장이 빠짐없이 한 번씩
ids = [f's{n:03d}' for _, _, _, ns_ in SITUATIONS for n in ns_]
dup = [k for k, v in Counter(ids).items() if v > 1]
miss = sorted(set(by) - set(ids))
bad = sorted(set(ids) - set(by))
assert not dup and not miss and not bad, (dup, miss, bad)
assert {p for _, _, p, _ in SITUATIONS} <= {p['id'] for p in PLACES}


def lemmas(tl):
    out = []
    for tok in nlp(split_clitics(tl)):
        low = tok.text.lower()
        if tok.is_space or tok.pos_ in ('PUNCT', 'SYM') or not re.fullmatch(r"[a-záàâãéêíóôõúüç]+(?:-[a-záàâãéêíóôõúüç]+)*", low):
            continue
        out.append(min([norm(tok.lemma_.lower(), tok.pos_), norm(low, tok.pos_)], key=lambda c: rank.get(c, 99999)))
    return out


# 3) 묶음마다 새 낱말·문법 한 장
seen_words, sets, shown = set(), [], Counter()
seen, beyond, ntok = Counter(), Counter(), 0
for sid, title, place, nums in SITUATIONS:
    sents = [by[f's{n:03d}'] for n in nums]
    words, extra = [], []
    for x in sents:
        for k in lemmas(x['tl']):
            seen[k] += 1
            ntok += 1
            r = rank.get(k, 99999)
            if r > L0_END:
                beyond[k] += 1
            if k in seen_words or r > EXTRA_END:
                continue
            if r <= L0_END:
                seen_words.add(k)
                words.append({'w': k, 'ko': GLOSS[k], 'rd': rd(k), 'l0': True})
            elif (KO_FIX.get(k) or CLIFF_KO.get(k)) and k not in {e['w'] for e in extra}:
                extra.append({'w': k, 'ko': KO_FIX.get(k) or CLIFF_KO[k], 'rd': RD_FIX.get(k) or rd(k)})
    for e in extra[:max(0, WMAX - len(words))]:
        seen_words.add(e['w'])
        words.append(e)
    hits = []
    for gi, (gid, gt, gko, pat) in enumerate(GRAMMAR):
        rx = re.compile(pat)
        cnt, ex, word = 0, None, ''
        for x in sents:
            ms = list(rx.finditer(x['tl'].lower()))
            if not ms:
                continue
            cnt += len(ms)
            if ex is None:
                ex = x['id']
                m = ms[0]
                word = x['tl'][m.start():m.end()].strip(' .!')
        if cnt:
            # 앞 묶음에서 이미 여러 번 보인 사항은 뒤로(같은 장이 묶음마다 되풀이되지 않게, 그래도 많이 나오면 다시 보인다)
            hits.append((-cnt / (1 + shown[gid]), gi, {'id': gid, 'title': gt, 'ko': gko, 'ex': ex, 'word': word}))
    hits.sort(key=lambda h: (h[0], h[1]))
    for h in hits[:GMAX]:
        shown[h[2]['id']] += 1
    sets.append({'id': sid, 'title': title, 'place': place, 'words': words, 'grammar': [h[2] for h in hits[:GMAX]], 'sentences': sents})

hit = [w for w in L0 if seen[w]]
n = sum(len(s['sentences']) for s in sets)
meta = (f'L0 자주 쓰는 문장(유럽 포르투갈어) — 2026-12-02 Claude 초안(리뷰 없이 게시 — 사용자 지시), 2026-12-03 상황 {len(sets)}묶음으로 다시 묶음'
        f'(베트남어앱 구조). 문장 id·글은 처음 판 그대로(녹음이 글자로 찾아진다). L0 낱말 = 빈도 1~{L0_END}위. 독음은 규칙으로 만든 것.')
out = {'_meta': meta, 'written_by': 'c', 'l0_words': len(L0), 'l0_covered': len(hit), 'l0_missing': [w for w in L0 if not seen[w]],
       'places': PLACES, 'v1_days': [[x['id'] for x in d] for d in days], 'sets': sets}
json.dump(out, open(ROOT / 'data/review/l0/l0_sentences_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
(ROOT / 'assets/data/sentences').mkdir(exist_ok=True)
app = {k: out[k] for k in ('_meta', 'written_by', 'places', 'v1_days', 'sets')}  # written_by: c=Claude 만 씀(uk 12-03 밤, 화면에 안 보임)
json.dump(app, open(ROOT / 'assets/data/sentences/l0_sentences_pt.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(f'문장 {n} · 상황 {len(sets)}묶음 ({", ".join(str(len(s["sentences"])) for s in sets)}) · L0 낱말 {len(hit)}/{len(L0)} = {len(hit) / len(L0) * 100:.1f}% · 빠진 낱말 {out["l0_missing"]}')
print(f'문장 낱말 {ntok} 중 L0 낱말 {sum(seen[w] for w in L0) / ntok * 100:.1f}% · L0 밖 낱말 {len(beyond)}종: {beyond.most_common(20)}')
for s in sets:
    print(f' {s["id"]} {s["title"]}: 새 낱말 {[w["w"] for w in s["words"]]} · 문법 {[(g["id"], g["word"]) for g in s["grammar"]]}')
