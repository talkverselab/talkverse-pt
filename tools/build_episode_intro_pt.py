#!/usr/bin/env python3
"""회화 앞 「새 단어」·「문법 한 장」과 회화의 「누적 단어 포함」 밑줄에 쓰는 편별 자료를 미리 만든다(베트남어앱 12-02 흐름을 옮김, 2026-12-03).
  ~/.venvs/pt_nlp/bin/python tools/build_episode_intro_pt.py  → assets/data/pt-PT/episode_intro.json

- 낱말 = tools/progress_pt.py `toks()` 와 같은 방법(spaCy pt_core_news_md + 접어 떼기 + 원형 고침표 FIX)으로 원형(레마)을 잡고,
  순위는 data/cliff/pt_PT_lemma_freq.csv 의 줄 차례. 절벽 구간 L0 1~45 · L1 46~260 · L2 261~454 · L3 455~863 · L4 864~2063.
- 새 단어 = 편에 나오는 원형 가운데 L0(46위 미만)가 아니고 한국어 뜻이 있는 것(나오는 차례, 겹침 없이).
- 누적 단어 = 문장(tl)마다 [표면형, 원형] — 원형이 절벽 낱말(2063위 이내)이고 뜻이 있는 것. 앱은 문장 글자로 찾는다(성별판·옛 L1 공용).
- 문법 = 규칙 몇 개(아래 POINTS)로 대사에서 찾는다 + 턴 태그 `form:…` 를 덧붙인다. 편마다 많이 나온 것부터 5개.
편 열쇠: 성별판은 "male/<id>"·"female/<id>", 옛 L1 이야기는 "L1_<id>"(앱 DialogueService 의 id 와 같음)."""
import csv, json, re, sys
from pathlib import Path
import spacy

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

src = (ROOT / 'tools/cliff_levels_pt.py').read_text(encoding='utf-8')
ns = {'re': re, 'json': json, 'ROOT': ROOT}
exec(src[src.index('FIX = json.load'):src.index('def levels_1201')], ns)
split_clitics, norm, SOUNDS, FIX = ns['split_clitics'], ns['norm'], ns['SOUNDS'], ns['FIX']

L0_END, CLIFF_END = 45, 2063
rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))
rank = {r['word']: i + 1 for i, r in enumerate(rows)}
ko = {r['word']: r['ko'].strip() for r in csv.DictReader(open(ROOT / 'assets/data/freq/lang_pt_top.csv', encoding='utf-8-sig'))}
for r in csv.DictReader(open(ROOT / 'data/freq/ko_fill_pt_PT.csv', encoding='utf-8')):
    if not ko.get(r['word']):
        ko[r['word']] = r['ko'].strip()
# 표에 없는 뜻 — 「낱말#갈래」는 글자가 같은 다른 말(앱은 # 앞만 보인다)
ko.update({'os#c': '그들을 · 그것들을', 'lhe': '그에게 · 당신에게', 'menor': '더 작은', 'o#c': '그를 · 그것을', 'a#c': '그녀를 · 그것을', 'pelo#n': '털', 'costas': '등 (몸)', 'quarta': '수요일', 'barata': '바퀴벌레', 'desculpa#n': '핑계 · 변명', 'secar': '말리다', 'notar': '알아차리다 · 티가 나다'})
# 문장마다 잘못 잡힌 원형 고침표 {문장: {표면형: 원형 또는 null(칩을 뺌)}} — 12-26 Opus 5.6 이 문장을 모두 훑어 만듦
CHIP_FIX = json.load(open(ROOT / 'data/cliff/pt_PT_chip_fix.json', encoding='utf-8'))
EXCL = {'música', 'som', 'ruído', 'riso', 'aplauso', 'ok', 'baza', 'tuga', 'er', 'iá', 'dà', 'mister', 'miss', 'sir', 'yes', 'no_', 'man'}

nlp = spacy.load('pt_core_news_md', disable=['parser', 'ner'])
OKW = re.compile(r"[a-záàâãéêíóôõúüç]+(?:-[a-záàâãéêíóôõúüç]+)*")


def toks(text, cast=()):
    """progress_pt.py toks() 와 같은 원형 잡기 + 표면형. → [(표면형, 원형, 순위, 품사)]"""
    out = []
    for tok in nlp(split_clitics(re.sub(r'\{[a-z_]+\}', ' ', text))):
        low = tok.text.lower()
        if tok.is_space or tok.pos_ in ('PUNCT', 'SYM') or not OKW.fullmatch(low) or low in cast or low in SOUNDS:
            continue
        cands = [norm(tok.lemma_.lower(), tok.pos_), norm(low, tok.pos_)]
        if tok.pos_ == 'PROPN' and not any(c in rank for c in cands):
            continue
        k = min(cands, key=lambda c: rank.get(c, 99999))
        out.append((tok.text, k, rank.get(k, 99999), tok.pos_, str(tok.morph)))
    return out


# 표면형만 보고 정하는 것(활용표가 다른 말로 묶은 꼴)
SELF = {'melhor': 'melhor', 'menor': 'menor', 'ótimo': 'ótimo', 'ótima': 'ótimo', 'si': 'si', 'daqui': 'daqui', 'lhe': 'lhe',
        'precisas': 'precisar', 'eras': 'ser'}


def chips(tl, tk):
    """toks() 결과의 원형을 문장에 맞게 고친다 — 관사·전치사 a 와 대명사 a·o 가르기, 문장별 고침표."""
    fix = CHIP_FIX.get(tl, {})
    hy = {m.lower() for m in re.findall(r'-(l?[oa]s?)(?![^\W\d_])', tl, re.I)}
    out = []
    for s, b, r, pos, morph in tk:
        low = s.lower()
        if s in fix:
            b = fix[s]
            if b is None:
                continue
        elif low in ('o', 'a', 'os', 'as') and pos == 'PRON' and b in ('o', 'a') or low in ('lo', 'la', 'los', 'las') or low in hy:
            b = 'os#c' if low.endswith('s') else 'a#c' if 'a' in low else 'o#c'
        elif low in ('a', 'as'):
            b = 'a'
        elif low in ('à', 'às'):
            b = 'à'
        elif low in ('ao', 'aos'):
            b = 'ao'
        elif low == 'nos' and (pos == 'PRON' or re.search(r'-nos(?![^\W\d_])', tl, re.I)):
            b = 'nos'
        elif low in SELF:
            b = SELF[low]
        else:
            out.append((s, b, r, pos, morph))
            continue
        # 표에 순위가 없는 말도 고침표가 고른 것은 보인다(순위 0 → 앱에서 순위 줄 없음)
        out.append((s, b, min(rank.get(b.split('#')[0], CLIFF_END), CLIFF_END), pos, morph))
    # 접어를 떼면서 바뀐 표면형(buscá-lo → buscar + o)은 문장에 있는 꼴로 되돌린다
    fixed = []
    for s, *rest in out:
        if not re.search(r'(?<![^\W\d_])' + re.escape(s) + r'(?![^\W\d_])', tl, re.I):
            if s.endswith('r'):
                m = re.search(re.escape(s[:-2]) + r'[áêéíô](?=-l)', tl, re.I)
            else:
                m = re.search(r'(?<=-)l' + re.escape(s) + r'(?![^\W\d_])', tl, re.I)
            s = m.group(0) if m else s
        fixed.append((s, *rest))
    return fixed


# ─── 문법 사항 ─────────────────────────────────────────────────────────────
NOTE = '외우지 마세요. 문법 사항은 읽고 넘어가세요. 계속 반복해서 나올 거예요. 그러다 보면 외워질 거예요.'
POINTS = [
    ('tu', 'tu 말투 — 동사 끝 -s', '친구·연인에게는 tu 로 말해요. 동사가 -s 로 끝나요(estás, tens, queres). 대개 tu 는 빼고 동사만 써요.'),
    ('senhor', 'o senhor / a senhora = 당신(존댓말)', '낯선 사람·가게·일터에서는 o senhor(남)·a senhora(여)로 부르고 동사는 3인칭(quer, tem)을 써요.'),
    ('neg', 'não + 동사 = 안 ~', '동사 바로 앞에 não 를 놓으면 「안 ~」이 돼요. 대답 Não. 은 「아니요」.'),
    ('question', '묻는 말 — o que · onde · quando · como', '묻는 말은 문장 앞에 놓아요. 포르투갈 말로는 é que 를 자주 붙여요(O que é que…?). 「왜」는 porquê / porque é que.'),
    ('estar_a', 'estar a + 동사원형 = ~하는 중', '지금 하고 있는 일은 estar a + 동사원형(Estou a trabalhar). 포르투갈식이에요(브라질은 -ndo).'),
    ('ir_inf', 'ir + 동사원형 = ~할 거야', '가까운 미래는 ir 의 현재형 + 동사원형(Vou comer, Vamos ver). 미래형보다 훨씬 자주 써요.'),
    ('ter_de', 'ter de / ter que + 동사원형 = ~해야 해', '해야 하는 일은 ter de(또는 ter que) + 동사원형(Tenho de ir).'),
    ('gostar_de', 'gostar de = ~을 좋아하다', 'gostar 뒤에는 늘 de 가 붙어요. de + o = do, de + a = da(Gosto do Porto).'),
    ('contr', '전치사 + 관사 합치기(do · na · ao · pelo)', 'de·em·a·por 가 관사 o·a 를 만나면 한 낱말이 돼요: de+o=do, em+a=na, a+o=ao, por+a=pela.'),
    ('clitic_post', '대명사를 동사 뒤에 붙임(chama-se)', '보통 문장에서는 me·te·se·lhe 같은 대명사를 동사 뒤에 - 로 붙여요(Chamo-me…, Diz-me).'),
    ('clitic_pre', 'não·que 뒤에서는 대명사가 앞으로', 'não, que, já, também 같은 말 뒤에서는 대명사가 동사 앞으로 와요(Não me digas, Já te disse).'),
    ('perf', '과거 — ~했어(완료)', '한 번 끝난 일은 완료 과거(pretérito perfeito): falei, comi, fui, fiz. 1인칭은 -ei·-i 로 끝나요.'),
    ('impf', '과거 — ~하곤 했어 · ~였어(계속)', '배경·습관·그때의 상태는 미완료 과거(imperfeito): era, tinha, estava, morava. 공손하게 부탁할 때도 써요(Queria um café).'),
    ('cond', '~할 텐데 · ~하고 싶은데(조건법)', '동사원형 + -ia 꼴(gostaria, seria, faria). 바라는 것을 부드럽게 말할 때 써요.'),
    ('conj', '접속법 — que·se·talvez 뒤', '바람·가정·불확실한 일은 접속법(que venhas, se tivesses, talvez seja). 지금은 「이런 꼴도 있구나」만.'),
    ('dimin', '-inho / -inha = 작고 정다운 느낌', '낱말 끝에 -inho·-inha 를 붙이면 작거나 귀엽고 정다운 느낌이 돼요(beijinho, cafezinho, obrigadinho).'),
]
ORDER = {p[0]: i for i, p in enumerate(POINTS)}
TAGMAP = {'form:o-senhor': 'senhor', 'form:estar a': 'estar_a', 'form:estar-a': 'estar_a', 'form:perfeito': 'perf', 'form:pretérito': 'perf',
          'form:imperfeito': 'impf', 'form:condicional': 'cond', 'form:conjuntivo': 'conj', 'form:conjuntivo-imperfeito': 'conj',
          'form:futuro-conjuntivo': 'conj', 'form:tu': 'tu'}

B = r'(?<![\wÀ-ÿ])'
E = r'(?![\wÀ-ÿ])'
RX = {
    'senhor': re.compile(B + r'(?:o senhor|a senhora|os senhores|as senhoras)' + E, re.I),
    'neg': re.compile(B + r'não' + E + r'(?=\s+[\wÀ-ÿ])', re.I),
    'question': re.compile(B + r'(?:o que|onde|quando|como|porquê|porque é que|quanto|quanta|quantos|quantas|qual|quais|quem)' + E + r'[^.!?…]*\?', re.I),
    'estar_a': re.compile(B + r'(?:estou|estás|está|estamos|estão|estava|estavas|estávamos|estavam|estive|tou|tás|tá|tava) a [a-zà-ÿ]+(?:ar|er|ir|ôr)' + E, re.I),
    'ir_inf': re.compile(B + r'(?:vou|vais|vai|vamos|vão|ia|ias|íamos|iam) (?:[a-zà-ÿ]+(?:ar|er|ir|ôr))' + E, re.I),
    'ter_de': re.compile(B + r'(?:tenho|tens|tem|temos|têm|tinha|tinhas|tínhamos|tinham|tive) (?:de|que) [a-zà-ÿ]+(?:ar|er|ir|ôr)' + E, re.I),
    'gostar_de': re.compile(B + r'gost[a-zà-ÿ]* (?:de|do|da|dos|das)' + E, re.I),
    'contr': re.compile(B + r'(?:do|da|dos|das|na|nas|num|numa|ao|aos|à|às|pelo|pela|pelos|pelas|deste|desta|disso|disto|nisso|nisto|daqui|dali)' + E, re.I),
    'clitic_post': re.compile(r'[a-zà-ÿ]+-(?:me|te|se|lhe|lhes|nos|vos|o|a|os|as|lo|la|los|las|no|na)(?:-[a-zà-ÿ]+)?' + E, re.I),
    'clitic_pre': re.compile(B + r'(?:não|que|já|também|nunca|quem|onde|porque) (?:me|te|lhe|lhes|vos|se) [a-zà-ÿ]+', re.I),
    'dimin': re.compile(B + r'[a-zà-ÿ]{2,}(?:inho|inha|inhos|inhas|zinho|zinha)' + E, re.I),
}
NOT_DIMIN = {'vinho', 'vizinho', 'vizinha', 'caminho', 'carinho', 'cozinha', 'sobrinho', 'sobrinha', 'linha', 'minha', 'minhas', 'tinha', 'tinhas', 'vinha', 'vinhas', 'rainha',
             'galinha', 'farinha', 'marinho', 'espinho', 'adivinha', 'sozinho', 'sozinha', 'ninho', 'pinho', 'moinho', 'rapazinho', 'mesquinho', 'focinho', 'sardinha', 'sardinhas',
             'padrinho', 'madrinha', 'patinho', 'caminhos', 'vinhos', 'cozinhas', 'linhas', 'definha', 'adivinho', 'avizinha', 'convinha', 'continha', 'mantinha', 'detinha', 'obtinha',
             }
PRES_IRR = {'estou', 'sou', 'vou', 'dou', 'tou', 'sei', 'hei'}
PERF_IRR = set('fui foste foi fomos foram tive tiveste teve tivemos tiveram estive estiveste esteve estivemos estiveram fiz fizeste fez fizemos fizeram disse disseste dissemos '
               'disseram vi viste viu viram pude pudeste pôde puderam quis quiseste quiseram soube soubeste souberam trouxe trouxeste trouxeram vim vieste veio vieram dei deste deu '
               'demos deram pus puseste pôs puseram houve'.split())
IMPF_IRR = set('era eras éramos eram tinha tinhas tínhamos tinham vinha vinhas vínhamos vinham punha punhas punham'.split())
COND_IRR = set('diria dirias diríamos diriam faria farias faríamos fariam traria trarias'.split())
TU_IRR = set('és estás tens vais vens dás vês fazes dizes sabes podes queres tás trazes pões lês'.split())


def verb_lemma(low, tok_lemma):
    v = FIX.get(low) or tok_lemma
    return v if re.fullmatch(r"[a-zà-ÿ]+(?:ar|er|ir|ôr|or)", v or '') else None


def tense(low, v):
    """낱말 하나의 시제 표시 — 'perf'·'impf'·'cond'·'tu' 또는 None. 규칙 활용 어미만 본다(틀리면 빠지는 쪽으로)."""
    if low in PRES_IRR:
        return None
    if low in PERF_IRR:
        return 'perf'
    if low in IMPF_IRR:
        return 'impf'
    if low in COND_IRR:
        return 'cond'
    if low in TU_IRR:
        return 'tu'
    if v is None or low == v:
        return None
    if low.startswith(v) and low[len(v):] in ('ia', 'ias', 'íamos', 'iam'):
        return 'cond'
    stem, kind = v[:-2], v[-2:]
    if len(stem) < 2 or not low.startswith(stem[:-1]):
        return None
    end = low[len(stem):] if low.startswith(stem) else None
    if kind == 'ar':
        # -ei(falei · fiquei · cheguei · comecei) — 미래 falarei(원형 + ei)는 아님
        if low.endswith('ei') and low != v + 'ei' and len(low) >= 4:
            return 'perf'
        if end in ('aste', 'ou', 'ámos', 'aram'):
            return 'perf'
        if end in ('ava', 'avas', 'ávamos', 'avam'):
            return 'impf'
        if end == 'as':
            return 'tu'
    elif kind in ('er', 'ir'):
        if end in ('i', 'este', 'iste', 'eu', 'iu', 'eram', 'iram'):
            return 'perf'
        if end in ('ia', 'ias', 'íamos', 'iam'):
            return 'impf'
        if end == 'es':
            return 'tu'
    return None


def grammar_of(turns):
    """turns = [(num, tl, tags, toks)] → [{id, turn, word, n}] 많이 나온 것부터 5개."""
    hits = {}

    def add(pid, num, word):
        h = hits.setdefault(pid, {'id': pid, 'turn': num, 'word': word, 'n': 0})
        h['n'] += 1

    for num, tl, tags, tk in turns:
        text = re.sub(r'\{[a-z_]+\}', 'X', tl)
        found = set()
        for pid, rx in RX.items():
            for m in rx.finditer(text):
                w = m.group(0)
                if pid == 'dimin' and w.lower() in NOT_DIMIN:
                    continue
                if pid == 'question':
                    w = re.match(r'(?:o que|porque é que|[^\s?]+)', w, re.I).group(0)
                if pid == 'contr' and w.lower() in ('na', 'nas') and re.search(B + w + r' [a-zà-ÿ]+(?:ar|er|ir)' + E, text, re.I):
                    continue
                if pid not in found:
                    add(pid, num, w)
                    found.add(pid)
                break
        for surf, base, _, pos, morph in tk:
            low = surf.lower()
            t = tense(low, verb_lemma(low, base) if pos in ('VERB', 'AUX') or low in FIX else None)
            if t is None and 'Mood=Sub' in morph and pos in ('VERB', 'AUX') and low not in ('vá', base) and 'VerbForm=Inf' not in morph:
                t = 'conj'
            if t and t not in found:
                add(t, num, surf)
                found.add(t)
        if re.search(B + r'tu' + E, text, re.I) and 'tu' not in found:
            add('tu', num, 'tu')
            found.add('tu')
        for tag in tags:
            pid = TAGMAP.get(tag)
            if pid and pid not in found:
                add(pid, num, '')
                found.add(pid)
    out = sorted(hits.values(), key=lambda h: (-h['n'], ORDER[h['id']]))
    return out[:5]


def episode(turns_raw, cast):
    words, seen, turns, cum = [], set(), [], {}
    for t in turns_raw:
        tl = t.get('tl') or t.get('es') or ''
        tk = toks(tl, cast)
        ck = chips(tl, tk)
        turns.append((t.get('num', 0), tl, t.get('tags') or [], tk))
        cum[tl] = [[s, b] for s, b, r, _, _ in ck if r <= CLIFF_END and ko.get(b) and b not in EXCL]
        for s, b, r, pos, _ in ck:
            if b in seen or r <= L0_END or b in ('à', 'ao', 'nos') or not ko.get(b) or b in EXCL or pos == 'PROPN':
                continue
            seen.add(b)
            words.append([b, s])
    return {'new': words, 'grammar': grammar_of(turns)}, cum


def main():
    eps, cum, used = {}, {}, set()
    for g in ('male', 'female'):
        data = json.load(open(ROOT / f'assets/data/pt-PT/dialogues/{g}.json', encoding='utf-8'))
        for x in data:
            cast = {n.lower() for v in x.get('speakers', {}).values() for n in re.findall(r'[^\W\d_]+', v.replace('{name}', ''))}
            e, c = episode(x.get('turns') or [], cast)
            eps[f"{g}/{x['id']}"] = e
            cum.update(c)
    l1 = json.load(open(ROOT / 'assets/data/dialogues/L1.json', encoding='utf-8'))
    cast = {str(v.get('name', '')).lower() for v in (l1.get('characters') or {}).values()}
    for x in l1.get('episodes') or []:
        if not x.get('turns'):
            continue
        e, c = episode(x['turns'], cast)
        eps[f"{l1.get('level', 'L1')}_{x['id']}"] = e
        cum.update(c)
    for e in eps.values():
        used.update(b for b, _ in e['new'])
    for v in cum.values():
        used.update(b for _, b in v)
    words = {b: [ko[b], rd(b.split('#')[0]), 0 if '#' in b else rank.get(b, 0)] for b in sorted(used)}
    out = {
        '_meta': 'tools/build_episode_intro_pt.py 가 만듦 — 회화 앞 새 단어(new: [원형, 표면형])·문법 한 장(grammar)·누적 단어 밑줄(cum: 문장 → [표면형, 원형]). '
                 'words: 원형 → [뜻, 독음, 순위]. 순위 = data/cliff/pt_PT_lemma_freq.csv, L0 = 1~45 는 새 단어에서 뺌.',
        'note': NOTE,
        'points': [{'id': i, 'title': t, 'ko': k} for i, t, k in POINTS],
        'words': words,
        'episodes': eps,
        'cum': cum,
    }
    path = ROOT / 'assets/data/pt-PT/episode_intro.json'
    path.write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    n_new = [len(e['new']) for e in eps.values()]
    n_gr = [len(e['grammar']) for e in eps.values()]
    from collections import Counter
    gc = Counter(h['id'] for e in eps.values() for h in e['grammar'])
    print(f'{path.relative_to(ROOT)}: 편 {len(eps)} · 낱말 {len(words)} · 새 단어 편당 평균 {sum(n_new) / len(n_new):.1f}(최대 {max(n_new)}) · '
          f'문법 없는 편 {n_gr.count(0)} · 크기 {path.stat().st_size // 1024}KB')
    print('문법 사항별 편 수:', dict(gc.most_common()))


if __name__ == '__main__':
    main()
