#!/usr/bin/env python3
"""새 회화 줄마다 GB10 젬마로 바꿔 말한 문장 2개를 받는다(uk 12-03 공지 — 한 번에 한 편, 제한 30분, 실패하면 5분 뒤 다시).
  python3 tools/gemma_para_pt.py [편id...]   → data/review/new_1203/gemma/<id>.json (원답). 이미 있는 편은 건너뜀.
원문 = data/review/new_1203/src/<id>.txt(방 규칙 tools/grok/dialogue_prompt_pt.md 의 답 형식). 챗리쉬 서비스라 설정·모델은 건드리지 않는다."""
import glob, json, os, re, sys, time, urllib.request
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = f'{R}/data/review/new_1203'
URL = 'http://100.84.94.23:11434/api/chat'; MODEL = 'gemma4:31b-it-qat'
LINE = re.compile(r'^(\d+) \| ([A-D]) \| (.+?) \| (.+?) \| ([a-z+]+)\s*$')
SYS = ("You rewrite lines of a European Portuguese (Portugal, pt-PT) dialogue for language learners. "
       "For EACH line give exactly 2 alternative ways a young person from Lisbon would naturally say the same thing in the same situation: "
       "same meaning, same speaker, same register (tu stays tu; o senhor/a senhora stays formal), similar length and difficulty. "
       "Use only European Portuguese (estar a + infinitive, never gerund; never você between friends; autocarro, telemóvel, pequeno-almoço, casa de banho, comboio). "
       "Keep placeholders exactly as written: {name} and gender pairs like {o|a}, obrigad{o|a}. Do not use ** marks. "
       "Answer ONLY with JSON: {\"lines\":[{\"n\":1,\"src\":\"original\",\"alts\":[\"...\",\"...\"]}, ...]} covering every line.")


def parse(p):
    out = []
    for ln in open(p, encoding='utf-8'):
        m = LINE.match(ln.strip())
        if m:
            out.append({'n': int(m[1]), 'speaker': m[2], 'tl': m[3].replace('**', '').strip(), 'ko': m[4].strip(), 'emo': m[5]})
    return out


def ask(lines, ctx):
    body = '\n'.join(f"{x['n']}. {x['speaker']}: {x['tl']}" for x in lines)
    msg = [{'role': 'system', 'content': SYS}, {'role': 'user', 'content': f'Situation: {ctx}\n\n{body}'}]
    req = urllib.request.Request(URL, json.dumps({'model': MODEL, 'stream': False, 'think': False, 'format': 'json',
                                 'options': {'temperature': 0.7, 'num_ctx': 4096}, 'messages': msg}).encode(), {'Content-Type': 'application/json'})
    r = json.load(urllib.request.urlopen(req, timeout=1800))
    return json.loads(r['message']['content'])


def main():
    ids = sys.argv[1:] or sorted(os.path.basename(p)[:-4] for p in glob.glob(f'{D}/src/*.txt'))
    for i in ids:
        out = f'{D}/gemma/{i}.json'
        if os.path.exists(out):
            continue
        src = f'{D}/src/{i}.txt'; lines = parse(src)
        ctx = next((l.split(':', 1)[1].strip() for l in open(src, encoding='utf-8') if l.startswith('scene:')), '')
        for t in range(4):
            try:
                t0 = time.time(); ans = ask(lines, ctx)
                if len(ans.get('lines', [])) < len(lines):
                    raise ValueError(f"줄 수 {len(ans.get('lines', []))}/{len(lines)}")
                json.dump({'id': i, 'lines': lines, 'gemma': ans['lines'], 'sec': int(time.time() - t0)}, open(out, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
                print(time.strftime('%H:%M:%S'), i, len(lines), '줄', int(time.time() - t0), '초', flush=True); break
            except Exception as e:
                print(time.strftime('%H:%M:%S'), i, '실패', t + 1, str(e)[:200], flush=True); time.sleep(300)


if __name__ == '__main__':
    main()
