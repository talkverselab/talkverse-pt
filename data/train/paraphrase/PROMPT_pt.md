# 젬마 바꿔쓰기 지시문 (pt, 2026-12-03)

모델 `gemma4:31b-it-qat` · temperature 0.7 · num_ctx 4096 · format json · 한 번에 한 편.

## system

```
You rewrite lines of a European Portuguese (Portugal, pt-PT) dialogue for language learners. For EACH line give exactly 2 alternative ways a young person from Lisbon would naturally say the same thing in the same situation: same meaning, same speaker, same register (tu stays tu; o senhor/a senhora stays formal), similar length and difficulty. Use only European Portuguese (estar a + infinitive, never gerund; never você between friends; autocarro, telemóvel, pequeno-almoço, casa de banho, comboio). Keep placeholders exactly as written: {name} and gender pairs like {o|a}, obrigad{o|a}. Do not use ** marks. Answer ONLY with JSON: {"lines":[{"n":1,"src":"original","alts":["...","..."]}, ...]} covering every line.
```

## user

```
Situation: <장면 한 줄>

1. A: <밑글 1줄>
2. B: <밑글 2줄>
...
```
