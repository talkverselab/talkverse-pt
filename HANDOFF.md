# HANDOFF — talkverse-pt (포르투갈어유니버스) · 2026-12-14

## ▶ 12-26 lab 계정으로 옮김 — 재개함, 대기 중(맥미니6, 사용자 지시)
- 하던 일 없음. 마지막 일(uk WORDCHECK2)은 커밋 4178569·서버 rev 27 까지 끝났고 uk 에 답함. 돌던 백그라운드 작업 없음. 
- 재개하면: uk 새 전달이 있는지 보고, 없으면 대기. 빌드는 사용자가 시킬 때만(다음 안드로이드 `--build-number=57`). 다음 빌드부터 보이는 커밋: b3bd01a·f6f8ea6·ca0512c·4807a46·3531a62·a85050f·aa52460·d43a3f6·a295f68·4178569.
- 다음 아이폰 올리기 전에 `tools/ios_release.sh` 가 `** EXPORT SUCCEEDED **` 로만 성공을 판단하게 고칠 것.
- 기다리는 것: 새 그림(fato·juro·passe, 장면 8장), 필수 회화 숨김 풀기, 기기 확인.
- 번역·점검 스크립트는 `/private/tmp/claude-501/s/247884566883/scratchpad/`(재부팅하면 사라질 수 있음).

## ▶ 12-25 세션을 world 계정으로 옮김 — 재개함, 대기 중(맥미니6, 사용자 지시)
- **하던 일 없음.** 빌드 56 까지 끝나고 커밋·푸시됨(dc8c4b0), 서버 원고 rev 21. 도는 에이전트·백그라운드 명령 없음.
- 맥미니6 이 「재개」라고 보내면: ① NOTICES 맨 위에서 새 지시 확인 ② 사용자·uk 의 다음 말 기다림. 스스로 시작할 남은 일은 없음.
- 기다리는 것: 필수 회화 10편 공개(숨김 풀기)·그림·음성, 다시 그릴 장면 8편, 다시 녹음 1줄, L1 맨 위 줄 화면 컷, 빌드 56 PC 백업(PC 재개 뒤), 기기에서 켜 보는 확인.
- 사용자 허용(12-25): 서버 읽기·쓰기는 묻지 않고, **지우기만 uk 승인**. 정할 것은 고르는 창 + 알림으로 이 창에서 직접 묻기. 하위 에이전트는 Fable, 번역·제미나이 검수만 Opus 5.6. 기억 파일은 `~/.claude-debug/projects/-Users-talkverse-talkverse-pt/memory/` 에 있음(world 에서 안 보이면 여기를 읽기).

## ▶ 12-26 단어장 이상 낱말 넷째 회(uk WORDFIX4)
- 뺌: imbecil(욕) — `word_filter.dart` + words_pt.json 의 x(서버로도 나감). 그대로 둔 것: mama(보통 말로 「가슴」)·rogai·mataste·voltaste(활용형은 두기로 함)·prestar(앱의 뜻은 이미 맞음).
- 뜻과 다른 그림 숨김 추가(`ArtService._wrongArt`, 다음 빌드부터): prestar·como·tocar·cabo. 새 그림이 오면 목록에서 뺄 것.

## ▶ 12-26 회화 그림이 대사보다 앞서가던 것 고침(다음 빌드부터)
- 두 줄에 한 컷 → 대사 줄을 컷 수로 고르게 나눔(`ArtService.cutNo`, vi·fr 과 같은 규칙, uk CUT_SPLIT_20261226). 장면 그림을 쓰는 곳은 `episode_play_pane` 의 `SceneCut` 하나. 9줄이 넘는 그림 있는 편 8편이 어긋나 있었다.

## ▶ 12-26 WORDCHECK2 뒤에 더해진 항목(마~자) 확인
- 고침(모두 앱 코드라 다음 빌드부터): 퀴즈 보기에서 뜻이 일부라도 겹치는 낱말 빼기(`sameMeaning`) · 청크 검색이 고른 화면 언어의 뜻에서도 찾기(`meaningHits`) · 번호·횟수와 이어 붙인 제목(여행 단원·자판·문법 시험·말하기·이야기 목록·검색 출처)과 소리 설명을 조각마다 `tr` 로 옮긴 뒤 잇기. 이어 붙일 때는 반드시 조각마다 `tr`.
- 「차」 회화 메모: 앞의 그림 글자는 `UiLang.tr` 이 떼고 찾아 대부분 괜찮았고, 「-ar」·숫자로 시작하는 8개와 감각 코스의 「 로 시작하는 4개만 한국어로 남아 `tr(note)` 뒤에 붙이게 고침.
- 없던 것: 칩 뜻 번역 빠짐 · 새 단어 목록의 옛 낱말 · 표현 메모가 엉뚱한 줄에 달림(1,804개 가운데 0) · 번역 한 칸 밀림(uk shift_scan).

## ▶ 12-26 엉뚱한 뜻이 나오는 오류 확인 (uk WORDCHECK2, rev 27)
- **낱말 뜻은 반드시 `trWord`**: 단어 퀴즈(문제·보기)·주제별 단어·L0 단어 카드·단어 칩이 화면 문구 번역을 먼저 써서 영어 화면에 este 「이」= Teeth, companhia 「회사」= Office 로 나왔다. 고침(다음 빌드부터). 퀴즈 보기는 옮긴 뜻이 같은 것도 뺀다. 시험 `test/word_gloss_test.dart`(20개 언어 × 모든 낱말 뜻 + 화면 코드 훑기).
- **회화 단어 칩 원형**: 2,111문장을 Opus 5.6 으로 두 번 훑어 원형 813곳(678문장)을 바로잡음. 전치사 a·대명사 a/o/lo/la 는 `tools/build_episode_intro_pt.py` `chips()` 의 규칙, 나머지는 `data/cliff/pt_PT_chip_fix.json`(문장 → 표면형 → 원형, null = 칩 뺌). 회화 문장을 고치면 이 도구를 다시 돌리고 고침표의 문장 글자도 맞출 것. words 열쇠의 「#」 뒤는 글자가 같은 다른 말의 갈래(앱은 앞만 보임). 앱 묶음 자료라 다음 빌드부터.
- 뜻이 좁아 회화에서 틀리게 읽히던 낱말 41개의 뜻을 넓힘(perceber 이해하다, pois 그렇지, café 커피 · 카페 …), c17·c18 로 20개 언어 번역. 다음 묶음은 c19.
- desde 읽기 「데쥬드」는 그대로 둠: 유성음 앞 s 를 「쥬」로 적는 것은 글자 화면에서 가르치는 앱 전체 표기(mesmo 메쥬무 등 회화 268곳)라 한 낱말만 바꾸면 어긋난다.

## ▶ 12-26 글자가 같은 한국어 뜻 때문에 섞인 번역 가르기 (rev 26)
- uk HOMOGRAPH_20261226. 낱말 번역은 한국어 뜻 글자로 찾는다(`UiLang.trWord`) → 뜻이 같게 적힌 낱말은 같은 번역이 나온다. Opus 5.6 으로 20개 언어 × 절벽 2,039개와 그 밖의 낱말 499개(여행·글자 화면·L0·편 새 단어)를 훑어 틀리게 나오는 것만 고침.
- 한국어 뜻을 가른 낱말: 절벽 57개(c15), 그 밖 18개(c16 13개 + 이미 있던 뜻으로 맞춘 것). 예 madeira 나무 (재료)·árvore 나무 (식물), processo 절차, engenheiro 엔지니어, ponte 다리 (건너는), medicamento 약 (먹는). 한 언어에서만 틀린 번역 95곳은 그 언어 파일에서 바로 고침. 옛 뜻의 번역은 깔린 앱을 위해 남아 있음.
- 번역 빠진 낱말: 절벽 0 / 2,039(20개 언어 모두). 문장 칩용 사전(lang_pt_top.csv)은 461 / 2,505.
- **새 낱말 뜻을 쓸 때**: 이미 다른 낱말이 쓰는 한국어 뜻이면 괄호나 「·」로 갈라 적을 것.

## ▶ 12-26 단어표 고침 — 뜻·읽기·철자·속된 말 (rev 25, 앱 코드는 다음 빌드)
- uk WORDTABLE_FIX_20261226. 뜻 36개(활용꼴은 「(그가) 생각한다 · achar」 꼴로, fato = 양복, jogar = 하다, pus = 놓았다 …), 옛 철자 16개 → 지금 철자, 읽기 43개(철자 바뀐 것 포함), 뺀 낱말 6개(mijar 속어 · ponhar·tragar 분석 찌꺼기 · 겹친 ótimo·exatamente·atividade). 순위 번호는 그대로.
- 철자 표 = `tools/build_cliff_app_pt.py` RENAME 과 `lib/core/word_renames.dart`(같게 둘 것): 그림은 옛 철자 것을 이어 쓰고, 퀴즈의 틀린 낱말 기록도 이어 준다. 뜻이 바뀌어 그림이 안 맞는 fato·juro·passe 는 그림 없이(`_wrongArt`) — 새 그림이 오면 뺄 것.
- 바뀐 뜻과 제외 까닭 41개 번역 = 묶음 c14, 「필요하다」는 g1 에서 동사 뜻으로 고침. 자료 번호 5(학습 기록은 남음).
- 읽기 규칙을 고침(`tools/rd_pt.py`: ex+모음 = 이즈, l 로 닫힌 음절·끝 겹모음의 강세). **남은 점**: 회화 대사 53줄·여행 2줄·L0 문장 3줄·글자 화면 4곳의 읽기는 옛 규칙 그대로라 낱말 카드와 조금 다름(queria·pessoa·voltar 등) — 다시 만들면 새 규칙으로 바뀜.
- 안 고침: senhor·conhecer 의 nh 읽기(앱 전체 표기), 비어 있다는 영어 뜻(그림 목록의 en 칸 — 앱은 번역 묶음을 써서 화면에는 나옴), prestar·poder 등 그림 목록 en 만의 문제.

## ▶ 12-26 말하기 통과 기록이 자료 갱신 뒤에도 남게 (다음 빌드에 실림)
- 옛 L1 회화 40문장의 말하기 통과 기록이 `speak_best_<턴 id>` 라 자료 번호(version.json db)가 오르면 끊기던 것 → `speak_best_<레벨/편/번호>`(`SeedLoader.speakKey`). 옛 기록은 켤 때 다시 채우기 전에 한 번 옮긴다. 회화 원고 쪽(`speak_best_<편 id>_<번호>`)은 원래 안전해 그대로.
- 낱말·동사·턴 다시 채우기를 한 트랜잭션으로 묶음(중간에 꺼져도 기록이 남음). 시험 `test/seed_progress_test.dart`(전체 100개 통과). 기기 확인·빌드 안 함. 자료 번호는 올리지 않음.

## ▶ 12-26 낱말 그림은 낱말로만 찾기 · 내려받기 멈춤 다듬기 (다음 빌드에 실림)
- uk 공지 12-26 00:05. `art_service.dart` 의 순위로 찾는 길을 없앰. pt 는 빌드 56(51d5092)에서도 어느 화면도 순위를 넘기지 않아 **실제로 틀린 그림은 0개**였음(순위로 찾았다면 어긋났을 낱말 467개). 시험 `test/word_art_test.dart`.
- 낱말표(절벽 2,063·회화 5)에 사람 이름 없음. 사전용 `lang_pt_top.csv` 에만 oscar 하나 — 학습 낱말로는 안 나와 그대로 둠.
- 공지 12-25 23:50 ①⑤: 받기·멈춤을 빨리 되풀이하면 멈췄는데 다시 받던 것, 나갔다 곧바로 다시 열어 받을 때 끊길 수 있던 것 고침.

## ▶ 12-25 밤 「나중에」 뒤 다시 묻지 않기 · 설정에서 이어 받기 (rev 24, 다음 빌드에 실림)
- uk 공지 12-25 23:00. 「나중에」·「그만 받고 앱 열기」를 고른 그림 버전은 켤 때 다시 묻지 않고(`art_later_v1`), 그림이 바뀌면 다시 물음. 프로필 · 설정 → 「그림 내려받기」에 남은 장수·크기, 이어 받기·그만 받기. 화면을 나가면 받기도 멈춤. 멈춘 직후 다시 눌러도 새로 받음.
- 표시 크기: 서버 파일을 재서 단어 그림 20KB·장면 55KB(태블릿 158KB) — 휴대폰 전체 약 46 → 38MB. 회화 음성은 미리 받지 않으므로 「그림」 그대로.
- `tools/i18n/pack_ui.py` 의 `KEEP` = 코드에서는 없어졌지만 나간 앱(빌드 56)이 쓰는 문구. 문구를 지울 때 여기 넣어야 옛 앱에서 한국어로 안 나옴.
- 시험 `test/sync_ask_test.dart`. 기기에서 켜 보지는 않음.

## ▶ 12-25 밤 내려받기 안내문의 「나중에」를 단추 글자와 같게 (rev 23)
- fil·lo·ms·th(uk 요청)와 mn(같은 문제라 함께). 앱 묶음·`data/i18n/tr`·서버 모두. 20개 언어 모두 단추 글자와 같음. 앱 묶음은 다음 빌드에 실림.

## ▶ 12-25 밤 통합 앱 L0 지도 경로 · 늦게 온 원고 (다음 빌드에 실림)
- 통합 앱에서 L0 동네 지도가 안 나오던 것(assetPath 빠짐) 고침. 빠진 곳을 찾는 시험 `test/embed_assets_test.dart`.
- 늦게 온 서버 원고: L0·언어감각·여행 단어·낱말 시험은 원고 번호가 바뀌면 다시 읽고, 열려 있는 목록(회화·단계·커리큘럼·L0·언어감각·여행 단어·절벽 단어)은 `ScriptSync.arrived` 를 듣고 다시 그림(`core/script_reload.dart`). 학습 중인 화면은 일부러 그대로 둠.
- uk 공지 20:45 의 ④⑥⑧ 은 f6f8ea6 에서 이미 해당 없음/고침.

## ▶ 12-25 밤 켤 때 로고만 오래 보이던 것 고침 (다음 빌드에 실림)
- uk 20:45 공지(본보기 ko 8c71c99·ja f8c86c8). `embedInit` 은 기기 안 설정만 읽고 바로 돌아오고, 낱말 채우기·서버 원고(3초까지)·그림 목록(10초까지)은 `_startupWork` 가 뒤에서 함께 함. 그동안 `StartingScreen`(「Português」와 도는 표시). 3초 뒤에 온 서버 원고는 번역 묶음까지 다시 읽음(`UiLang.reload`).
- 함께 고침: `ScriptSync.init` 을 동시에 부르면 다 읽기 전에 돌아가던 것, 서버 원고를 한 연결로 받기. 낱말은 원래 한 묶음으로 저장하고 있었음.
- 시험 `test/startup_gate_test.dart`(통합 앱·답 없는 인터넷 포함). 기기에서 시간은 재 보지 않음 — 빌드 뒤 새로 설치해 확인할 것. 그림 목록이 느리면 도는 표시가 10초까지 보일 수 있음.

## ▶ 12-25 통합 앱 첫 화면 언어 고침 (다음 빌드에 실림)
- 통합 앱에서 언어를 고르기 전 내려받기 화면이 한국어로 나오던 것: `UiLang.init` 이 통합 앱일 때만 기기 언어 짐작을 건너뛰었음 → 단독 앱과 같게 짐작함. 시험 `test/ui_lang_first_run_test.dart`. 안드로이드 56·TestFlight 2612251823 에는 안 들어 있음(단독 앱은 원래 정상). 에뮬레이터 확인은 안 함.

## ▶ 12-25 저녁 필수 회화 1편 전화번호 고침 (rev 22, 숨김)
- 사용자 결정 「끝자리를 말하지 않게」: tv_01 의 7·8·9번 줄과 장면·목표만 바꿈(대사 Fable, 제미나이 검수에서 marco 반영, 번역 Opus 5.6 묶음 c13). 말하는 자리는 일곱 자리까지. 숫자 4·5 는 이 편에 안 나옴. 이전 판 = 커밋 51d5092(rev 21). 필수 회화는 녹음이 아직 없어 다시 녹음 목록에 더할 것 없음.
- **아이폰 TestFlight 2612251823**(0.1.0, 안드로이드 56 과 같은 51d5092) — 12-25 18:25 업로드 성공, 애플 처리 뒤 TestFlight 에 보임(처리 끝은 확인 안 함). 심사 제출 안 함. 기다리는 동안 원고가 바뀌어도 섞이지 않게 `git worktree` 로 51d5092 를 따로 꺼내 빌드했고 지움. PC 백업(APK 56·IPA)은 PC 재개 뒤 — 파일은 임시 폴더에만 있어 없어졌으면 APK 는 Zealot 에서 받고 IPA 는 건너뜀.

## ▶ 12-25 문화 점검 뒤 고침 (rev 21) · 구독 · 첫 실행 순서
- 사용자 결정(고르는 창): 낱말 8개 뜻풀이만 고침(puto·rapariga·rabo 에 브라질 안내, violar·mama·gaja·virgem·mijar 순하게), l3_scene_23 9번 줄 「Ora pois!」 → 「Ah!」, 장면 그림 8편은 다시 그릴 목록에. 서버 rev 21 + 20개 언어 번역 올림. 이전 판 = 커밋 4e249ad(rev 20).
- 다시 녹음할 줄 `~/talkverse/READY/rerecord/pt.tsv`(1줄, 그때까지 그 줄은 기기 음성), 다시 그릴 장면 `~/talkverse/READY/pt_scene_redraw_20261225.md`(그림 아직 없음). 문화 점검 표 `~/talkverse/READY/culture/pt.md` — 하 등급은 손대지 않음, 공용 낱말 그림은 uk 가 맡음.
- 안드로이드: 같은 언어의 다른 기간 구독이 살아 있으면 바꾸기로 삼(이중 구독 방지), Play 가 돌려준 구독은 지금부터 3일 열기. **스토어 실구매로는 확인 못 함.** 첫 실행 = 내려받기 → 화면 언어 → 홈. 둘 다 빌드 56 부터.
- **빌드 56** = 51d5092, Zealot https://apps.talkverse.uk/KtegX/1521 (사용자 「빌드도 바로 하라고 해」, uk 전달. SHA-1 9cc4bc93… 확인). **M6 로컬 빌드**(build_turn.sh, Flutter 3.50.1) — CI 실행 번호는 아직 55 라 다음 CI 빌드도 56 이 됨 → 다음에는 로컬에서 `--build-number=57` 로 하거나 CI 번호를 먼저 맞출 것. GitHub `latest` 릴리스(앱 안 「앱 업데이트」)는 55 그대로. PC 백업은 PC 재개 뒤, iOS 없음. 기기에서 켜 보는 확인과 화면 컷은 아직.

## ▶ 12-25 필수 회화 10편: 검수·20개 언어 번역·서버 올림 끝(rev 19, 숨김)
- 원고 `data/dialogues_src/pt-PT/tv_1221.json`(tv_01~10, Fable 작성 → 제미나이 검수 12곳 반영, 고친 줄·받지 않은 제안 = `data/review/tv_gemini_apply_20261225.json`). 앱 묶음 175편, 모두 hidden:true. 08·10 은 L2.
- 번역: `data/i18n/content_tr/<코드>/c11.json` 306줄 × 20개 언어(Opus 5.6), 검사 빠짐 0.
- 서버 rev 20(언어감각 1급 「점원」→Cristina, 이전 판 = 커밋 e24583d). rev 19 = 필수 회화 01~10(모두 숨김) + 번역 묶음 20개. 올린 뒤 다시 읽어 저장소와 같음 확인. 숨김을 푸는 것은 사용자 지시 때.
- 되돌리기: rev 18 묶음 = 커밋 1fccdcf 의 `assets/data/pt-PT/dialogues/{male,female}.json`(서버본과 sha1 같음 확인).
- 필수 회화의 그림·음성은 아직 없음. 옛 그림 요청서 `~/talkverse/READY/pt_tv_scene_request_20261214.md` 는 옛 원고 기준이라 쓰지 말 것. 빌드·화면 컷은 사용자가 「빌드」라고 할 때.
- 아티팩트 「포르투갈어 필수 회화」 https://claude.ai/artifact/47dnbY3d7cdzrt1EB63Kep (검수 반영판. 12-21 주소 5qajNx… 는 다른 계정의 검수 전 판이라 고칠 수 없음).
- 한글 표기 「티아구」(원고) vs 「치아구」(CHARACTERS.md) 통일 남음.
- 회화 장면 그림 계획 119편: `~/talkverse/grammar-anim/anim/conv_new/plans_1221/pt.json`.

## ▶ 12-14 토크버스 필수 회화 5편 + 태그 읽는 빌드(uk TV_ESSENTIAL_ROLLOUT_20261214, 사용자 지시) — uk 보고 뒤 대기
- **빌드 55** = 2fcb2c5, Zealot https://apps.talkverse.uk/KtegX/1447 (SHA-1 9cc4bc93… 확인·BUILD_DONE·PC 백업). iOS 안 올림.
- 5편 `tv_01~05`(숫자·시간·요일·돈·큰 숫자, 14줄씩): 원고 `data/dialogues_src/pt-PT/tv_1214.json`. **Claude 가 씀**(PC Grok 크롬 작업 Grok-Chrome-pt-9260 이 없어짐 — zh·ja 와 같은 방식) → 제미나이 검수 1회(M4 크롬 9226, 프롬프트·답 `data/review/tv_gemini_*_20261214.txt`) 반영. 남긴 판단: 4편 1줄 「Quanto custam…?」(목표 표현이라 유지), 2편 10줄 「Sais agora?!」(초급에 쉬운 쪽).
- 묶음 넣기: build_dialogues 는 tv_1214.json 만 넘겨 편 파일(R3/life)을 만들고, 성별 묶음에는 5편만 덧붙임(모든 원고를 다시 돌리면 다른 165편이 바뀜 — 묶음 쪽에 뒤에 붙은 칸들이 있음).
- 앱: `Dialogue.series`·`essential`, 단계 목록 `groupLevel()` 이 series 편을 맨 위 줄(⭐ 토크버스 필수 회화)로, 카드에 「★ 필수」(EssentialBadge). **`hidden: true` 편은 건너뜀** — 그림이 오면 서버 원고에서 hidden 만 지우고 `script_publish.py --publish`(빌드 불필요). 시험 test/essential_series_test.dart(series 떼면 생활 줄로 내려감), 컷 integration_test/essential_1214_test.dart(showHidden).
- 서버 원고 rev 18. 그림 요청서 `~/talkverse/READY/pt_tv_scene_request_20261214.md`(5편 35컷).
- **화면 컷 남음(12-14 12:20 공지 — 빌드는 사용자가 말할 때 한 번에)**: 다음 일괄 빌드 때 `integration_test/essential_1214_test.dart` 로 L1 맨 위 줄(ko·en) 찍기. 기다리던 찍기 스크립트는 잠금을 잡기 전에 멈춤(잠금·시뮬레이터 안 건드림).
- **Fable 재작성 대기(12-14 11:00 공지 — 원고는 Fable 하위 에이전트만)**: 호출이 한도로 실패(「resets Dec 19 at 1pm」) → Opus 로 대신 쓰지 않고 uk 에 알림. 12-19 13시 뒤 Agent model fable 로 다시 씀 → 제미나이 검수(Opus 하위 에이전트) → `script_publish.py --publish`(빌드 불필요) → 그림 요청서 다시 쓰고 첫 줄 「Fable 작성 원고」 → uk 에 「pt 필수 회화 Fable 재작성 끝」. 지금 서버의 5편은 Opus 원고(hidden).
- **번역 멈춤(12-14 공지)**: 뱃지 두 문구는 vi 묶음 것(vi 묶음에 vi 가 없어 vi 만 ko 값). 5편 제목·장면·뜻 20개 언어 번역 **남음** — uk 가 재개를 알릴 때까지 하지 않음. 음성(MOSS/CPM)도 시작 안 함.

## ▶ 12-13 외부 리뷰 수정·L0 그림 지도 끝(uk RELAY_from_uk_20261213.md, 사용자 지시) — uk 닫기 알림 기다림
- **최종 빌드 54** = cc3392c, Zealot https://apps.talkverse.uk/KtegX/1393 (SHA-1 9cc4bc93… 확인·BUILD_DONE·PC 백업 D:\OneDrive\app project\talkverse-pt). iOS 는 안 올림(통합 앱은 uk).
- 고친 것: 구매·복원 예외/20초 제한, 영수증은 400 만 버림, 기한 지난 구독은 「복원됨」 아님, 종합 이용권 공용 칸은 덮지 않고 합침, 이용 기록 = 공용 원본 복사(로그인 때만, 로그아웃·탈퇴 때 clear), 로그인·탈퇴 요청 15초 제한, 탈퇴 창에 「구독은 스토어에서 따로 해지」, 결제창 X·해지 안내 「설정」·혜택 풀어 쓴 말·빈 묶음 숨김·실패 화면에도 복원 결과, 환불 = 「스토어 정책」, 그림 내려받기는 묻고 시작·「나중에」는 멈춤·실패 수 알림·본문 60초 제한, 시작 대기 15→5초·준비 단계 실패해도 계속, 뒤로 가면 소리·마이크 멈춤, 듀오 옆 여백(core/platform.dart), 연속 학습 칩 실제 일수, 홈 L0~L4·절벽 단어 → 쉬운 말, 말하기 = 설명 뒤 권한·설정 열기·다시 시도·진행 중 뒤로 가면 확인, pt-PT 목소리 없으면 설치 안내, spanish_decor → pt_decor.
- 안드로이드: REQUEST_INSTALL_PACKAGES·설치 채널·업데이트 화면 뺌, Gradle 9.3.1·AGP 9.1.1·Kotlin 2.4.0(1eac4f4). **android/gradle.properties 는 이번에 커밋함**(Flutter 가 넣은 builtInKotlin·newDsl false 두 줄이 이 조합에 필요 — de 와 같음). pubspec.lock 은 로컬 Flutter 3.50.1 이 바꾼 것을 되돌림(CI 는 3.47.7).
- **L0 지도**: 코드 지도 → 서버 그림 art/map/pt/l0_town.jpg(assets/images/map). 장소 id·자리 = ko map_places.json(ix·iy), 옛 빌드용 x·y 는 옛 코드 지도 자리. 쓰는 장소 8(집·가게·카페·회사·학교·지하철역·트램 정류장·공원), 묶음 17 그대로(광장→회사, 거리→트램 정류장, 역→지하철역). 장소 이름은 화면 문구(L0Place.names)로 20개 언어 — 낱말 뜻(회사=company)보다 이기게 뜻풀이 묶음을 다시 올림(pack_content --upload).
- 화면 컷: tools/pane_shots.py 를 flutter test 로 바꿈(3.50 drive 는 print 안 넘김), 시뮬레이터 TV-iPhone(FAA5F574…). integration_test/review_1213_test.dart.
- **남김**: 구독 기한을 기기에서 계산(서버 기한 필요) · 안드로이드 구독 바꿀 때 기존 구매 정보 · PrivacyInfo.xcprivacy·Info.plist 권한 문구 언어별(pbxproj 를 고쳐야 함) · 키 없을 때 디버그 키 서명 폴백(서명 설정 안 건드림) · release.yml 이 아직 latest.json 을 만듦(앱 안 업데이트는 뺐으니 무해).
- 원어민 확인 안 된 새 문구 33개(특히 my·km·lo, iOS·Android 설정 메뉴 이름 hi·kk·fil·id).

- **12-13 회화 음성(문법 세션, 사용자 12-11 「VoxCPM 회화 음성 맡아서」)**: 새 회화 100편(1,170턴·2,340줄·조각 1,769) 계획 data/tts/plan/ 만듦(check_plan 0) → 2060 VoxCPM2 + 후처리 2단계로 생성 중, 작업 폴더 ~/tts_work/pt/run_1213(go.sh·run.log·done.txt, 멈춤 = touch PAUSE). 옛 65편 MOSS 음성은 그대로. tools/tts 에 TTS_ENGINE=vox·TTS_POST·TTS_EPS 추가(ar 2042a69 와 같게, 환경변수 없으면 종전과 같음).
## ▶ 12-10 오후 영어 화면 네 곳 확인 끝(uk 전달 EN_SCREEN_CHECK.md) — 세션 닫음
- **최종 빌드 52** = 4138c0b, Zealot https://apps.talkverse.uk/KtegX/1302 (SHA-1 확인·BUILD_DONE; PC 백업은 PC 이전 중이라 미룸). 빌드 51 = 52b3319(/1298).
- 고친 것: 언어감각 대사 뜻·💡·회차 제목·각주가 번역을 거침(표시 붙은 뜻은 번역 뒤 나눔), 회차 알약 줄바꿈, 글자 화면 한글 이름·한글 소리 칸·한국어 비교 상자는 한국어 화면에서만, 큰/작은 글자 → 대문자/소문자, 소리 시트 예시 뜻, 문법 부제, 영상 아래 「영상은 한국어로 되어 있어요」(한국어 화면 제외), 「한국어와 다른 곳」 → 다른 화면 언어에선 「내 언어와 다른 곳」(내용은 그대로), 영어 「1 episode/session」 단수(trf).
- 어근·접사·활용 화면은 앱에 없음(동사 활용 메뉴 12-08 제거). 컷 = READY/shots/pt/en_check(8장 + en_check.jpg), READY/pt.md 끝 한 줄.
- 원어민 확인 안 된 번역 추가: 대문자/소문자(my·lo·km·mn), 새 두 줄(kk·km·lo·mn·my·uz).

## ▶ 12-10 세션 닫음(uk 전달, 사용자 지시 — 화면 리뷰 끝난 세션은 일단 닫기)
- **최종 빌드 50** = 저장소 17c2929, Zealot https://apps.talkverse.uk/KtegX/1219 (SHA-1 9cc4bc93… 확인·PC 백업·BUILD_DONE). iOS 는 이번에도 안 올림(디스크·단독 iOS 멈춤).
- **서버 원고 rev 17**(assets/data/script_rev.json). 화면 문구는 앱 안 묶음(assets/data/i18n/<코드>.json)으로 들어감 — 12-10 에 바꾼 화면 문구는 서버에 따로 올릴 것 없음.
- **화면 리뷰: uk 3차 통과**(READY/shots/pt/REVIEW.md). 컷 = READY/shots/pt(빌드 50, 37장, README 3차). 3차 뒤 요청 2건(혜택 「언어감각 S6부터」, 로그인 동의 문구+약관·방침 링크) 반영·컷 확인함.
- 12-10 고친 것: 이용권 창이 「연결하는 중」에서 멈춤(제한 8+12초 → 12초 한 번, 창을 열 때 아직 못 받았으면 받기 시작·겹침 방지) · 이름 빈칸 ○○ → 기본 이름 Alex/Stella(한국어 화면 알렉스/스텔라), 대사 뜻은 번역한 뒤 이름 채움.
- **남은 작은 것**: ① 원어민 확인 안 된 번역 — 이름 음역(km·lo·my·mn·hi·th), 「서울」(lo·km), S6·로그인 동의 문구(my·mn·kk·uz), 앞서의 정관사 뜻풀이(km·lo·my·mn·kk·hi)와 my·km·lo 줄거리 ② 커밋 안 한 설정·생성 파일 14개(analysis_options·gradle.properties·ios/macos/linux/windows 생성 파일, pbxproj 포함) — 일부러 그대로 둠, pbxproj 는 git checkout 금지 ③ 아래 옛 목록의 원문 확인 항목(r2_love_c3 등)·옛 회화 술 대사 2줄.
- **다시 열면 할 일**: ~/talkverse/NOTICES.md 12-10 이후 공지부터 읽고 pt 해당분 처리. 화면 찍기는 줄 서기→찍기→시뮬레이터 끄기→`wait_turn.sh pt done` 을 한 스크립트로(예: 20초 대기·25분 제한·trap 으로 끄기와 done). `wait_turn.sh` 만 따로 걸어 두지 말 것(12-09 잠금 9시간 사고).
- M6 디스크 여유 ~8GB(12-10) — 빌드는 CI 로, 로컬 build/ 는 지움.


기준 = `~/talkverse/VI_STANDARD.md`·`~/talkverse/NOTICES.md`·이 파일. 저장소의 CLAUDE.md 는 12-02 밤 사용자 지시로 지움(새로 만들지 않음).

## ▶ 12-03 저녁 상태
## ▶ 12-08 재개(NOTICES 12-08) — 점검표 ~/talkverse/READY/pt.md 냄, uk 판정 대기. 뜻풀이 id 에이전트 돌림(Sonnet). th 에이전트는 자동 모드 권한 검사가 두 번 막아 못 띄움 — 사용자 허락 뒤 th 부터. 남은 15 = th ms fil my km lo hi uz kk mn de fr it nl vi.

## ▶ 12-04 상태 — 토큰 부족으로 추가 작업 중지(uk 전달). 다시 시작은 사용자가 말할 때
- 메뉴 번역표 반영 끝(MENU_DONE 72a6dea). 요일 띠 일요일 칸 = 키 `일(요일)`.
- 뜻풀이(c 묶음 5,089줄 = 회화·낱말): **en·ja·zh-Hant·es 끝**(커밋). 남은 16 = th id ms fil my km lo hi uz kk mn de fr it nl vi — Sonnet 에이전트 언어당 1개·동시 2개, 지침 data/i18n/TRANSLATE_CONTENT_BRIEF.md, 검사 tools/i18n/check_content.py.
- **서버에 안 올림·빌드 안 함·TR_DONE 안 적음.** 다 끝나면 `pack_content.py --upload` → 빌드·Zealot → TR_DONE → uk 한 줄. g 묶음(문법·글자 701줄)은 범위 밖.
- 원문 확인 필요(고치지 않음): r2_love_c3 여성판 「Era a minha primo」, 「Isto está pesada」, 「Divertime」, 「Não faça mal」, 낱말 mil 뜻 「천 · 1」, praia 뜻 「바다」, 낱말 목록의 비속어(12세 검토). es 번역은 중남미식 중립에 스페인식 표현이 섞임.

## ▶ 12-03 밤 상태
- **세션 닫음(허브 전달)**. 다음 할 일: ① 메뉴 Fable 다시 옮기기 — 12-08 09:00 이후, `data/i18n/redo/` 목록 중 efa8021 값과 같은 키만(lo·uz·kk·mn·de·fr·it·nl 0) ② MOSS 는 uk 가 모아 돌림(moss_pending/pt.tsv) ③ iOS 빌드(디스크 30GB 이상일 때) ④ 뜻풀이 번역(나중, Sonnet) ⑤ 옛 회화 술 대사 2줄 ⑥ 키 `일`·`어` 겹침 고치기 ⑦ 사용자 결정: L0 녹음 9조각·L3 보충 편.
- **회화 마무리(사용자 「회화만 쓰고 마무리」)**: 새 회화 100편 앱·서버 반영(4004b57, rev 13, 회화 165편·화면 193) → Android 40(Zealot KtegX/946·PC 백업·SHA-1 확인), CONV_DONE·BUILD_DONE 적음. MOSS 대기 2,380줄 = ~/talkverse/train/moss_pending/pt.tsv(새 2,340·low 40) — 그동안 기기 음성. iOS 는 디스크 부족으로 아직. 다음 지시 대기.
- **전체 멈춤(uk 전달, 사용자 「언어세션에 지금 하던 작업 다 멈추고」)**: 돌던 것 없음(번역 에이전트 2개는 Fable 한도로 이미 멈춤, 음성·빌드·올리기 없음). 다음 지시가 올 때까지 아래 일도 시작하지 않는다.
- 화면 언어 20개(5702773·efa8021): 틀 + 화면 문구 861/863 × 20개 언어. 빌드 39(Zealot KtegX/937·PC 백업, SHA-1 확인). 서버 원고 rev 12(i18n·cliff·L0·여행).
- **메뉴 전부 Fable 로 다시(사용자 「메뉴전부다시」)**: vi·옛 사전에서 온 문구 목록 = `data/i18n/redo/<코드>.json`. 일부만 끝남(lo·uz·kk·mn·de·fr·it·nl 은 0) — Fable 한도 **12-08 09:00 KST** 까지. 이어 갈 때: 목록의 키 중 efa8021 값과 같은 것만 Fable 로 새로 번역 → `python3 tools/i18n/pack_ui.py` → `script_publish.py --publish` → script_rev 커밋 → uk 에 「메뉴 다시 옮김 — n문구 × 20」.
- 알려진 문제: 키 `일`(요일 일요일·주제 work)·`어`(낱말 단위·발음표 â)가 겹쳐 번역 언어에서 한쪽이 어긋나 보임(코드에서 키 나누기 필요).
- 뜻풀이: 원문 4,393줄 8묶음·지침만(a7cab18) — 번역은 나중(Sonnet, 영어 먼저).
- 새 회화 100편 본문 확정(89 cg·11 c, d73e8b4), 앱에는 아직 안 넣음. 글쓴이 표시 written_by(3856278), 목록 ~/talkverse/train/written_by/pt.tsv. 바꿔쓰기 학습셋 data/train/paraphrase/pt.jsonl.
- iOS 는 M6 여유 30GB 미만이라 못 올림.

- 커밋됨: 정규과정 vi 방식 앱(41be9e2) — 홈 차례·L0 17묶음·글자와 발음·부록·새 단어/문법 한 장·무료 편 free·편 화면 잠금·코스는 열 수 있는 편만. **빌드 못 함**(M6 여유 6.7GB < 30GB) — 공간 생기면 Android·iOS·Zealot·PC 백업, 그 뒤 script_publish --publish(cliff/·sentences·wordsets 새로 올라감) + script_rev 커밋.
- 새 회화: 89편 본문 확정(9bb75e1, final/), 남은 L3 27~37 11편은 uk 「젬마 시작」 받고 세 편씩(en → es → pt). ⚠ 12-03 14:35~15:59 걸어 둔 이어 달리기가 차례 없이 돌아 멈춤·uk 보고함 — 이어 달리기를 걸지 말 것.
- 커버률(확정 본문): L1 95.8 · L2 91.1 · L3 69.7 · L4 18.5% → 아티팩트 갱신함.
- 남은 일: 옛 회화 술 대사 2줄(r3_life_b3 #5 와인, r4_culture_b1 #4)과 음성 다시 만들기, 업적 탭(vi a7cb28e), 결제 화면 문구(vi af2e4ad), scene_temp 그림.
- 결정 대기(사용자): L0 녹음 9개 다시 만들기 · L3 보충 편.

## ▶ 12-03 vi 일주일 체크리스트 맞추기(사용자 pt 창 결정)
- 체크리스트 `~/talkverse/vi/docs/WEEK_CHECKLIST_20261203.md`(vi 읽기만). 사용자 답: **iOS 도 함께 빌드**(단독 iOS 멈춤 해제) · **화면은 지금 vi 대로**(홈 차례·L0~L4·무료 범위) · OPI 메뉴 **안 만듦** · L0 **vi 구조로**(12문장 묶음·상황 지도) · **구간 = 상위 2,500 · vi 방식 확정**(L0 1~45 · L1 ~260 · L2 ~454 · L3 ~863 · L4 ~2,063) · 부록 = **키보드 연습 + 여행 포르투갈어** · 옛 회화 65편의 한국 이름·출신도 **지금 고침**(음성 다시) · 글자와 발음 **지금 만듦**.
- uk 12-03: L0A·L0B 를 L0 하나로(학습 기록·저장 키는 잃지 않게, 옛 빌드가 읽는 서버 자료는 깨지지 않게).

## 운영 사실(12-02 CLAUDE.md 에서 옮김)
- **이름·ID**: Zealot 앱 이름 「포르투갈어유니버스」(바꾸면 Zealot 에 새 앱이 생김). Android applicationId `com.talkverse.portuguese_universe`, iOS 번들 ID `com.talkverse.portugueseUniverse`. 로그인 client_id `pt`. 공개 저장소 `talkverselab/talkverse-pt` — 자막·말뭉치 제공처·작품 이름과 원문은 어디에도 넣지 않는다.
- **서명 키 — 새로 만들지 말 것**: SHA-1 `9cc4bc932638be43a3982df20b71c4750288476b`(alias `androiddebugkey`). CI 는 리포 시크릿 `ANDROID_DEBUG_KEYSTORE_BASE64` 로 복원해 서명. 백업 = Doppler `keys/prd` 의 `SIGNKEY_*`(내용이 같은 다른 앱 이름으로 저장 — `SIGNKEY_INDEX` 참조) + PC `D:\backup\signing_keys\talkverse-pt\`. 로컬 `android/key.properties`·`signing-key.jks` 는 이미 같은 키(커밋 금지). **M4·M6 의 `~/.android/debug.keystore` 는 다른 키 — 복사하지 말 것.** 설치 실패 시 앱을 지우지 말고 `apksigner verify --print-certs` 로 SHA-1 부터 확인.
- **빌드·배포**: master 푸시 → GitHub Actions `release.yml` 이 서명 APK + `latest.json` 을 `latest` 릴리스에 올림(빌드 번호 = 실행 번호, `**.md` 만 바뀐 푸시는 빌드 안 함 — `[skip ci]` 도). 앱 안 「앱 업데이트」로 설치. Zealot = CI APK 를 받아 올림: `gh release download latest -R talkverselab/talkverse-pt -p '*.apk'` → `~/Library/Android/sdk/build-tools/36.0.0/apksigner verify --print-certs` 로 SHA-1 확인 → `~/bin/zealot-upload <apk> "포르투갈어유니버스" -c "<한 줄>"`(또는 `bash tools/zealot_push.sh`). PC 백업 `scp` → `pc:"D:/OneDrive/app project/talkverse-pt/talkverse-pt-latest.apk"`. iOS 는 `tools/ios_release.sh`(11-23부터 단독 iOS 멈춤). 폰 케이블 설치는 `adb -s R3CY20HDN2K install --user 0 -r <apk>`(듀얼 프로필에 두 번 깔리지 않게).
- **서버 원고 올리기**: `python3 tools/script_publish.py --publish` — 회화 성별판 묶음·문법·언어감각·커리큘럼 중 앱 안 기준표(`assets/data/script_rev.json`)와 달라진 파일만 올리고 rev 를 올린다. 규격 `docs/CONTENT_SYNC.md` §6.
- **회화 프롬프트 새로 씀(12-03, 사용자 pt 창 확인 — 전자책 세션 전달 「섀도잉 교재 기준으로 처음부터」)**: 옛 `write_grok_pt.md`·`rewrite_grok_pt.md` 지움 → 방 규칙 `tools/grok/dialogue_prompt_pt.md` + 편 주문 `tools/grok/episode_prompt_pt.md`. 섀도잉 교재식 = 두 사람이 번갈아·따라 말하기 좋은 길이·핵심 표현 4~6개(포르투갈어 풀이+뜻)·받아쓰기 줄 2개, 레벨 L1~L4(NOTICES 12-02). 교재 이름·본문은 공개 저장소에 넣지 않음. 옛 실행기 `new_run.sh`·`rewrite_run.sh`·`new_specs_1119.py` 는 옛 뼈대 형식이라 Grok 이 풀리면 새 형식 실행기를 따로 만든다.
- **출시국 43개국 — `~/talkverse/LAUNCH_COUNTRIES.md`**(12-02 확정, uk 12-03 전달): 첫 출시는 한국 1개국, 중국 본토 제외, 스토어 등록·설명문의 나라는 이 목록대로, 인도는 현지 가격. pt 에 걸리는 점: 포르투갈·브라질이 둘 다 목록에 있다 — 유럽판(pt-PT)이 지금 콘텐츠, 브라질판(pt-BR)은 판 선택 미구현이라 브라질 출시 전에 판 선택이 필요(스토어 설명에 「유럽 포르투갈어」 명시).
- **발음 자료(12-02 문법 세션 전달, 참고만)**: `~/talkverse/grammar-anim/phon/`(안내 `data/README.md`) — 음소 목록 `data/INVENTORY.md`(자동 추출·검수 전, 쓰기 전에 pt 항목 직접 검수, 틀리면 문법 세션에 한 줄), 조음도 SVG `src/commons/sagittal_cc0/`(CC0, 앱에는 이것 우선; `articulation_named/` 는 CC BY-SA 출처 표시 필요). 발음 메뉴(준비중)를 만들 때 쓴다.
- **표시 언어**: UI 문구는 `tr()`/`trf()` 로 감싸고 `lib/core/l10n_dict.dart` 의 En·Ja·Zh 사전에 한 줄씩 넣는다(콘텐츠는 번역 대상 아님). 화면 바닥 여백은 `bottomInset(context)`, 플랫폼 판단은 `lib/core/platform.dart`.

## ▶ 12-01 화면 표기·베트남어 기준 반영(9db169c, Android 빌드 33)
- **한 것(VI_STANDARD §1~§4, 화면 글자만 — 내부 키 R1~R5·`r1_` 편 id·경로·page id 그대로)**:
  - 절벽 구간 R1~R5 → **L0A·L0B·L1·L2·L3**(`lib/core/level_label.dart` `kCliffNames`·`cliffLabel`, 단어 화면 칩·단원 띠·앱 소개 표와 글·메뉴 부제, 4개 표시 언어 사전).
  - 회화 단계: R1~R4 = **L1~L4**. **R0(12편)은 「입문」(이름은 사용자 결정 대기), R5(7편)는 「L5」 — 사용자 12-01 「L5라고 하고 남겨는 놔, 되도록이면 쓰지 마」: 편은 그대로 두고 새 L5 편은 만들지 않는다(낱말은 2,800개로 충분하다는 판단)** — 「L4 까지만·L0 에는 회화 없음」에 맞추되 편은 옮기지 않음(옮기는 것은 사용자 확정 뒤).
  - 언어감각: 급 이름 **S1~S10**(`senseLabel`), 무료 **S5 까지**(앱 기본 5, `assets/curriculum_pt.json` rev 4 > 서버 rev 3). 결제·프로필 문구 「언어감각 S6부터」.
  - 화면 열람 기록: `lib/usage_log.dart`(공용 v2 복사)·`lib/services/usage.dart`. 기록 자리 = 회화 편(회화 메뉴·커리큘럼 연습, 잠긴 편은 안 셈)·언어감각 회차·문법 스텝. 「프로필」에 열람률 칸, 결제 화면에 「환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.」
  - 화면 목록 `tool/usage_catalog.json` **76개(무료 33·유료 43)** = 회화 65 + 언어감각 10 + 문법 스텝. 만들기 `python3 tools/usage_catalog_pt.py`. **서버 올리기는 uk**(알림 보냄).
  - 시험 48개 통과, CI 빌드 33 서명 SHA-1 확인, Zealot https://apps.talkverse.uk/KtegX/806, PC 백업. iOS 는 단독 빌드 멈춤(11-23)이라 안 올림.
- **회화와 절벽 구간 어긋남(재기만 함, spaCy 기본형·고유명사 제외)** — 누적 낱말로 읽히는 비율:

  | 회화 | 낱말 | L0A | L0B | L1 | L2 | L3(2,000위) |
  |---|---|---|---|---|---|---|
  | R0 입문 | 295 | 58% | 66% | 80% | 91% | 96% |
  | R1 → L1 | 573 | 46% | 55% | 73% | 83% | 93% |
  | R2 → L2 | 662 | 47% | 52% | 63% | 76% | 87% |
  | R3 → L3 | 511 | 48% | 54% | 66% | 79% | 88% |
  | R4 → L4 | 635 | 54% | 58% | 70% | 81% | 90% |
  | R5 심화 | 587 | 45% | 50% | 60% | 74% | 90% |

  「L1 회화」는 L1 까지의 낱말(217위)로 73%만 읽힌다. 포르투갈어 회화 단계는 낱말 빈도가 아니라 문법 단계로 나눈 것이라 단계가 올라가도 비율이 오르지 않는다.
- **안 한 것**: §6 맞춤 회화(메뉴 꺼 둠 `kCustomScriptLive=false`, 사용자가 켜라고 한 언어 아님 — 해당 없음). 옛 「이야기」 5편(DB 시드, 내부 레벨 L1)은 화면에 `INICIANTE 1`·「이야기」로만 보여 손대지 않음. 맞춤 회화 화면의 단계 단추는 숨김 상태.
- **지움**: 시험이 만든 `build/`·`.dart_tool/`(내장 여유 18GB 라서).

- **12-02 저녁 학습자 이름 Alex(남)·Stella(여), 출신 문장 금지(전 언어, uk 전달)**: L0 2문장 고침(Eu sou a Ana → Chamo-me Alex · Sou da Coreia → Não sou daqui), 앱 「Minjun & Inês 스토리」→「Alex & Inês」, 이름 입력 예시 「Alex, Stella」, Grok 작성 규칙(write/rewrite_grok_pt.md 7번)에 같은 줄. 옛 회화 대사는 그대로(사용자 말 있을 때).

## 12-02 L0 「자주 쓰는 문장」 초안(사용자 지시, uk 전달)
- Claude 초안 **200문장**(하루 20문장 × 10일, 뒤로 갈수록 길어짐): 원본 `data/review/l0/l0_src.txt`(포르투갈어 | 뜻), 묶음 `data/review/l0/l0_sentences_pt.json`(독음은 `rd_pt` 규칙). 만들기·재기 `~/.venvs/pt_nlp/bin/python tools/l0_sentences_pt.py`.
- L0 낱말(빈도 1~55위) **55/55 = 100%** 가 문장에 나옴(목표 95%). 문장 낱말의 약 85%가 L0 낱말.
- **12-02 저녁 바로 게시(사용자 「L0는 리뷰없이 바로 게시, 음성도 바로 반영」)**: 스스로 한 번 훑어 3곳 고침(connosco, querer·estas 독음). 앱 화면 `lib/screens/l0_course_screen.dart`(vi 틀: 하루 20문장, 2일차부터 누적 복습 플래시카드·달성률·칭찬만), 홈 「기초」 첫 칸 「L0 자주 쓰는 문장」, 묶음 `assets/data/sentences/l0_sentences_pt.json`, 무료. 열람 기록 `l0/day1`~`l0/day10`, 화면 목록 86개(free 43·pro 43).
- 음성: 지금은 기기 TTS. 녹음은 uk 가 만듦(음성에 시간창 없음 — 12-02 사용자, 3090 순서 짐프리 → 문법 영상 → 음성에서 비면 시작) — 문장 목록 = `assets/data/sentences/l0_sentences_pt.json`(id s001~s200, `tl`). 녹음 연결 끝: 서버 음성 목록에서 편 id `l0_day<N>` 줄을 문장 글자로 찾아 있으면 녹음, 없으면 기기 TTS(`DialogueAudio.sentenceLine`·`speakSentence`). **녹음 끝(12-03 06:54~07:39, 3090)**: 10편 400조각(남·여) 서버 목록에 올라감, 재생성 2차 뒤 미달 9조각은 가장 나은 판(qa.json ok=false). 다시 만들기 = `python3 tools/tts/l0_ep.py` → `TTS_ONLY=l0_ TTS_TRIES=2 ~/.venvs/tts_zh/bin/python tools/tts/run_all.py ~/tts_work/pt 5`(done.txt 의 l0_ 줄을 지우고).
- 그림: 그리지 않음(사용자가 pt 창에서 직접 말할 때까지). 독음은 규칙으로 만든 것이라 사람이 다 보지는 않았다.

## ▶ 12-02 지금 상태 — 구간 결정 대기
- 아티팩트는 언어마다 한 개 「포르투갈어 절벽구간과 진행률」 = **https://claude.ai/artifact/Etpq7awAtX5umzj5U66DrS**(12-02 저녁 계정이 바뀌어 새로 게시, slug 708335fa-7e30-44b5-963a-afcd3a91e7db. 옛 주소 NowDF74BuStHFY3bgVJhma 는 옛 계정에만 있음) (진행률 아티팩트를 따로 만들지 않음). 12-02 낮 베트남어 페이지와 같은 형식으로 다시 만듦(사용자 지시): 생성 도구 `~/.venvs/pt_nlp/bin/python tools/progress_pt.py [모집단]` → `data/review/cliff_progress_pt.html` 을 새 주소에 올린다(claude-artifacts publish_files, slug 지정). 「새 회화 리뷰 진행」 구역 있음(12-02 저녁 공지). 임시 안 = 위 2,500개·12-02 방식(32·45·260·454·863·2,063), 「확정 전」 표시. 옛 회화 65편 임시 분류 `data/review/cliff_classify_pt.json`(L1 8 · L2 0 · L3 3 · L4 54 — vi 기준). 사용자가 요청했던 「낱말 누적 단위」 표·회화 단계별 표는 형식을 맞추면서 빠짐(값은 `data/review/cliff_levels_pt.json`).
- **사용자 결정 대기: pt 모집단(표 전부·3,000·2,500·2,000)과 끊는 법(12-02 vi 방식 30·60%+1,200개 / 12-01 방식 60·70·80%)**. 여덟 가지 값은 아티팩트 「고를 안」 표와 `data/review/cliff_levels_pt.json` 의 `options`. 이탈리아어는 위 2,500개·12-01 방식.
- 정해지면: ① 아티팩트 전체를 그 값으로 다시 ② 같은 페이지 앞쪽에 레벨의 뜻과 회화 목표·레벨별 낱말 목표(회화별=편마다 커버율은 넣지 않음 — 사용자 12-02. 차례: 레벨의 뜻·회화 목표 → 레벨별 낱말 목표 → 절벽구간 표·끊는 법 → 그래프 → 낱말 목록) — NOTICES 「12-02 레벨의 뜻과 회화 다시 쓰기」·「12-02 아티팩트는 언어마다 한 개」.
- 기다릴 것: 새 회화 Grok 작성, 앱 화면(레벨별 회화·절벽 단어·소개 글) 바꾸기 — uk 공지 뒤.

## 12-01 밤 절벽구간 다시 셈 — 이탈리아어와 같은 방식(사용자 지시, it 창 → 전달)
- **끝 순위 38·55·385·1,580·2,132·2,990**(전체 누적 54.7/59.8/81.9/92.8/94.6/96.4%). 아래 「12-01 절벽구간 분석」의 값(41…2,808 / 38…2,546)은 옛 5,000어 표 기준이라 이 값으로 대신한다. 앱 구간은 그대로.
- 자료: 포르투갈 제작 작품 176편·파일 288개 전부·글자 낱말 1,549,652. 표 = 5회 이상 기본형 **8,002개** 전부(자르지 않음), 분모 = 표 합 1,458,308. 위 5,000개로 자르면 36·52·340·1,291·1,700·2,297.
- 규칙: 문장 속 기본형(spaCy md), 접어는 떼어 따로, 전치사+관사 축약형은 전치사 하나로, 가짜 기본형 고침(`data/cliff/pt_PT_lemma_fix.json`), 고유명사 60%·감탄 소리·잡음·5회 미만 뺌, 이름으로 잘못 잡힌 흔한 낱말 15개 되살림. 표 `data/cliff/pt_PT_lemma_freq.csv`.
- 다시 세는 스크립트는 저장소 밖: M6 `~/cliff_work/pt/`(agg.py 등), GX10 `~/pt_freq/`(받기·세기, 자막 원본 14MB — 지울 후보). 분석 `tools/cliff_levels_pt.py`(pt_core_news_md 필요).
- 회화 65편: 그 구간까지 아는 낱말 50·56·83·95·96·97%, 통째 줄 3·5·38·74·80·84%, 담은 구간 낱말 100·100·64·18·6·3%. 낱말 누적 100·200·300·500·700·1,000·1,500·2,000·2,500개 → 66·75·80·85·88·91·94·96·96%.
- 아티팩트(같은 주소) 그래프는 사용자 지시로 2,500위까지만 그림.

## 12-01 절벽구간 분석 아티팩트(분석만 — 앱 구간·단원·기록 키는 그대로)
- 아티팩트 https://claude.ai/artifact/NowDF74BuStHFY3bgVJhma (비공개 — 다른 사람이 보려면 사용자가 공유). 다시 만들기: `~/.venvs/pt_nlp/bin/python tools/cliff_levels_pt.py` → `data/review/cliff_levels_pt.json`(페이지 HTML 은 scratchpad 에서 만들어 저장소에 없음 — 고치려면 아티팩트를 읽어 와서).
- **끝 순위 38·56·394·1,483·1,932·2,546**(12-01 저녁 고침: 고유명사로 잘못 잡혀 따로 세어진 활용형 103개를 기본형에 합치고 사람 이름·잡음 211개를 뺀 표 4,686어, 분모 = 표 합. 다듬기 전 값은 41·61·469·1,705·2,174·2,808). **말뭉치 전체를 분모로 하면 53·80·826·4,681, L3·L4 는 표 밖** — 표 길이에 따라 값이 달라지므로 어느 분모로 할지 uk·사용자 결정 필요(uk 에 알림). 앱의 지금 값은 55·83·217·656·2,000.
- 회화 65편(682줄): 그 구간까지 아는 낱말 48·53·79·92·93·94%, 통째로 읽히는 줄 2·4·30·63·68·72%, 구간 낱말을 담은 비율 100·100·65·22·7·4%. 낱말 누적 단위(100·200·300·500·700·1,000·1,500·2,000·2,500개)로 아는 비율 62·71·76·82·85·88·92·93·94%.
- 사용자 12-01: 「2800단어도 충분하고 넘치는 단어수」.

## ▶ 11-28 세션 닫힘(사용자 지시: 베트남어·일본어만 남기고 언어 세션 닫음, uk 전달) — 다시 열면 여기부터
- **먼저 `~/talkverse/CHANGES.md`** 를 읽는다(전 앱 변경 기록·uk 공지는 이제 그 문서에 적힘).
- **지금 걸린 멈춤(풀리는 것은 사용자가 말할 때)**: 음성(11-24 「하던거 하고 멈춰」) · Grok 전부(11-26) · 단어 작업은 베트남어만(11-25) · 회화 그림은 공개 65편 것만(11-25) · 단독 iOS/TestFlight(11-23, Android·Zealot 만).
- **하던 일**: 없음. 돌던 백그라운드 작업(음성·그림·빌드) 없음 — 닫기 전 남은 옛 `flutter test` 컴파일러와 음성 로그 `tail` 을 끔.
- **마지막 커밋** 7f515c8 「데이팅앱 → 언어교류앱」(12세 등급, r2_love_c1 장면·목표 15곳, 서버 원고 **rev 11**). 대사에는 데이팅앱을 가리키는 말 없음. 남긴 것: 장면 「언어교류앱 매칭 직후」의 「매칭」, 내부 분류값 purpose `"dating"`(화면에 안 나옴).
- **다음 할 일(신호가 오면)**: ① 음성 불합격 33조각(23편) 재생성 — 아래 「11-24 음성」 ② Grok 재개 시 `data/review/grok/out/` 의 답들 정리.
- **커밋 안 한 변경(일부러 둠)**:
  - 플랫폼 폴더(android·ios·linux·macos·web·windows) 와 `.gitignore`·`analysis_options.yaml` 수정 — 이 세션 이전부터 있던 것, **`ios/Runner.xcodeproj/project.pbxproj` 는 checkout 금지**. `ios/Podfile`·`Podfile.lock`·swiftpm 폴더·`macos/Podfile` 도 미추적.
  - `data/review/scene/<편>/`·`<편>_f/` 20폴더(장면 컷 그림 사본, 폴더당 약 1.2MB) — 게시본은 art 저장소 `~/talkverse/pt-art`·R2. 공개 저장소에 그림을 넣을지 정하지 않아 커밋 안 함.
  - `data/review/grok/out/*.md`·`run_1118.log`(Grok 답·로그), `data/review/art/ref_*.{png,jpg}`, `tools/zealot_push.sh`.
- **11-29 임시 파일 정리(uk 전달, 사용자 지시)**: 지운 것 = `ios/Pods`(204K)·빈 음성 로그 2개·이 세션 scratchpad — 합 약 0.4MB(build/·.dart_tool/·android/.gradle·__pycache__·.wrangler 는 11-28 에 이미 없음). 내장 여유 80GB. 남긴 것: 음성 원본 `~/tts_work/pt/wav`·참고 음성·작은 실행 로그, 커밋 안 한 작업물, 다른 pt 세션의 scratchpad(`b27c4cb8…`).
- **11-29 공지 반영할 것(다시 열리면)**: 음성 미달 조각은 가장 나은 판을 그대로 쓰고 추가 재생성은 닫힘(사용자) → 아래 「33조각 재생성」은 하지 않는다. 화면 단계 이름·VI_STANDARD·언어감각 무료 S5 는 12-01 에 함(위).
- **지울 후보(확인 뒤)**: `~/tts_work/pt/rescore_1124_bak`·`trim_1124_bak`·`mp4_1124_bak`(합 약 13MB, 재생성 끝난 뒤).
- **사용자(또는 uk)에게 물을 것**: ① iOS 앱 시작 때 구매 복원 확인을 넣을지(uk 결정 대기) ② 묶은 상태 받아쓰기 검사를 나머지 997조각에도 돌릴지 ③ 장면 「매칭」·purpose `"dating"` 도 바꿀지 ④ 메모리 규칙 「음성은 낮에도 가능」은 권한 정책이 막아 저장 못 함 — 필요하면 사용자가 직접.

## 11-09 밤 진행(Grok 재작성·앱 연결·단어 뜻)
- **Grok = PC 크롬 9260**(예약 작업 `Grok-Chrome-pt-9260`, 프로필 `D:\chrome-grok-pt`, 포트 표 M4 `~/talkverse-uk/docs/GROK_CHROME_PORTS.md` 에 적음 — uk 리포라 커밋은 안 함). 터널: M4·M6 각각 `ssh -fN -L 9260:127.0.0.1:9260 pc`, 쿠키 `ssh macmini4 '/usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 9260'`, 모델 전문가 확인 `grok_mode.py 9260 --check`. 처음 띄우면 쿠키 동의 창(OneTrust)이 화면을 가려 모델 단추가 안 보임 → 「모두 거부」 누르면 됨.
- 도구 `tools/grok/`: `pt_dialogue_txt.py export|import`(원본 JSON ↔ 편별 글, 감정 바뀌는 곳은 ` // `, 숫자 읽기 `say=`), 규칙 `rewrite_grok_pt.md`(방 첫 메시지에만 첨부), `rewrite_all.sh`(10편씩 방 하나, 결과 `data/review/grok/out/`, 로그 `run.log`). 넣은 뒤 `build_dialogues.py`(모든 원본 한 번에 — 그래야 앱 묶음 `assets/data/pt-PT/dialogues/<male|female>.json` 이 갱신됨) → `make_plan.py`.
- 앱 연결(단계 A, 6cdd9d7): 회화 메뉴에 레벨 0~5(32편) + 옛 「이야기」 5편. 학습자 성별로 묶음 파일을 고르고 성별을 바꾸면 다시 읽음. 음성은 `ContentSync.audioIndex`(색인만, 미리 받기 없음) + `DialogueAudio` — **음성 글이 지금 대사와 같을 때만** 재생, 아니면 TTS. DB 시드(문장 카드·말하기)는 아직 옛 L1 만(전략 문서 단계 A 의 SeedLoader 항목은 남음).
- 절벽 단어 뜻: `data/freq/ko_fill_pt_PT.csv` 로 373어 채움(활용형 「(너) 간다 · ir」, 이름 「(이름) …」), 뜻이 「-」인 81어(말뭉치 잡음·외국 이름 조각)는 목록에서 숨김 — 순위 번호는 그대로.
- **11-24 음성 — 멈춤(사용자 지시 「음성작업 하던거 하고 멈춰줘」, 다시 시작 신호는 uk)**: 65편 생성·업로드는 끝났지만 고칠 조각이 남았다.
  - 남은 일: 불합격 **33조각(23편)** 재생성 — `tools/tts/retake.py ~/tts_work/pt --go`(uk 「pt 지금 시작」 뒤, 3090). t4 부터 새 seed, 합격 = 받아쓰기 0.85 + 끝 잡소리 없음 + 묶은 뒤 받아쓰기 0.85. **실제 생성으로는 한 번도 안 돌려 봤다**(작업 목록 만들기까지만 시험, 묶은 뒤 검사를 넣은 뒤로는 문법 검사만). 끝나면 바뀐 편을 `pack.py --upload` 로 다시 묶고, 다시 만든 조각이 `data/tts/trim_rel.json` 에 있으면 목록에서 뺄 것.
  - 불합격 목록 = `~/tts_work/pt/wav/qa.json` 의 ok=false(사람이 넣은 것은 manual 사유, 원래 점수 sim_auto).
  - 찾은 문제: ① run_all 이 3회째 재생성본을 채점 없이 넘김(고침 f2458d1) ② `pack.py` 자르기(-45dB 고정)가 작게 녹음된 조각의 말을 자름 — 전체 기준 변경은 시험에서 다른 조각 잡음 꼬리가 늘어 적용 안 함, 12조각만 `trim_rel.json` 예외(11편 다시 올림, 올린 파일 받아쓰기 0.88 이상 확인) ③ qa 는 묶기 전 조각만 봄 → 묶은 뒤 검사 `tools/tts/packqa.py <작업폴더>`(의심 = 자르기로 말 길이 15% 넘게 잃음). 의심 60개만 받아썼고 나머지 997조각은 묶은 상태로 확인 안 함.
  - 통과 조각 중 끝 잡소리 의심 12개: 5개 자름, 7개 재생성 목록. 듣고 확인한 것은 없다(전부 받아쓰기·파형 기준).
  - 백업(M6, 재생성 끝나고 확인 뒤 지울 후보): `~/tts_work/pt/rescore_1124_bak`·`trim_1124_bak`·`mp4_1124_bak`(다시 묶기 전 서버 mp4 250줄).
- **11-10 00:20 멈춤(사용자 지시 "uk 세션 외 모든 세션 지금 작업만 마무리하고 작업 끄고 탭 닫고 대기")**: Grok 재작성 15/32 받음(`data/review/grok/out/`, 아직 원본에 안 넣음·리뷰 전). 3분 넘겨 중지된 편 r1_love_c1·r2_friends_c2 와 나머지 17편은 `zsh tools/grok/rewrite_all.sh` 다시 돌리면 이어서 함(있는 편은 건너뜀). 9260 의 Grok 탭은 닫음(크롬·PC 예약 작업은 둠).
- **Grok 답 3분 한도(사용자 지시 11-10 "그록 3분만, 넘어가면 대화방 중지")**: `grok_text.py` 기본 `--wait 180`, 넘으면 중지 단추(없으면 Esc) 누르고 저장 없이 rc=4.
- **11-10 세션 종료(허브 지시 "M6 꽉 참 — 마무리·캐시 삭제·세션 닫기")**: `flutter clean`·android/.gradle·__pycache__ 지움(약 3.7GB). 6cdd9d7(앱 연결·단어 뜻)은 push 했지만 [skip ci] 커밋이 맨 위라 **CI 빌드·Zealot·TestFlight 는 아직 안 함** — 다음 앱 변경 push 때 Android+iOS 함께. 지울 후보: `~/tts_work/pt`(32MB, 실패 판정 시험 음성 — R2·D1 에 올라가 있음; 사용자가 원인 답하기 전엔 둠).
- **DB 업로드 점검(11-10 uk 전달 "모든 자산 db 에")**: pt 음성 4편 102줄 = D1 `audio_lines` 와 일치, 단어 2,552 = `art_words`(uk), 장면 컷은 아직 없음. 회화 글을 담을 D1 표는 없음(앱 묶음으로 나감) — 표가 필요하면 uk·사용자 결정. Supabase 커넥터는 재로그인 필요해서 못 봄.
- **다음 할 일**: ① Grok 한도(11/16 초기화) 뒤 `zsh tools/grok/rewrite_all.sh` 로 남은 17편 → 32편 리뷰(브라질 말·문법 단계·{o|a}) → `pt_dialogue_txt.py import` → `build_dialogues.py` → `make_plan.py`·`check_inflection.py` → pubspec 빌드 번호 올려 push → CI APK SHA-1 확인·Zealot·PC 백업 + `tools/ios_release.sh`. ② 사용자 답 대기: 음성 실패 원인, A9·B10, 단어 잡음 이름이 옛 커밋·`pt_PT_top5000_lemma.csv` 에 남은 것 정리 여부.

- **11-19**: 빌드 — Android CI 빌드 19(Flutter 3.47.7 고정, 6db3614)·Zealot https://apps.talkverse.uk/KtegX/515·PC 백업, iOS TestFlight 2611191957(IPA PC 백업). 서버 원고 rev 4(노트 작성 표시 「(A 성별)」 10줄 지움). **새 회화 33편**(사용자 「새회화 시작·레벨 러시아어참고」 → R0~R5 그대로, 러시아어앱 분포로 R0 4·R1 8·R2 10·R3 5·R4 3·R5 3): 초안 `tools/grok/new_specs_1119.py`(흐름은 설명 문장, 대사 문장 금지) → 뼈대 `data/review/grok/new/` → uk 「pt 시작」 뒤 `zsh tools/grok/new_all.sh`(규칙 `write_grok_pt.md`) → `new_specs_1119.py apply` → `data/dialogues_src/pt-PT/new_1119.json` → build_dialogues·turn_lock·script_publish. uk 대기 4번. 대사 확정 뒤 음성 편 수를 uk 에 알릴 것(새벽 창 배정).
- **11-19 밤**: 새 회화 33편 Grok 작성 완료(방 4개, 경고 없음) → `new_1119.json` → 서버 원고 rev 5(9c8502e), 묶음 남·여 각 65편. 형식만 손댐: 목록 밖 감정 40개 매핑(curious→gentle 등), r0_culture_a1 「és {famoso|famosa}」. Android 빌드 20(Zealot https://apps.talkverse.uk/KtegX/521·PC 백업), iOS TestFlight 2611192228. 음성: 33편 조각 507개(공용 195·남 156·여 156, 새벽 창 1회 분량) — `data/tts/plan/` 생성만, **사용자 전편 음성 지시·11-07 실패 원인 답 전에는 3090 쓰지 말 것**(uk 날짜 배정 대기).
- **11-22 19:50 진행 페이지·3090 순서(uk 전달)**: 상태가 바뀌면 `~/bin/tv-progress pt <stop|wait|user|run|done> "<멈춘 것>" "<이유>" "<필요한 것>"` 실행(페이지 https://talkverse.uk/talkverse/review/release/). 3090 순서 「한자 → 짐프리 → 문법 → 음성」, **음성도 이제 낮에 넘김** — uk 가 「지금 시작」을 보내면 `--night` 없이 `~/.venvs/tts_zh/bin/python tools/tts/run_all.py ~/tts_work/pt 3 --refs` 로 시작, 앞 순서가 3090 을 달라면 `touch ~/tts_work/pt/PAUSE`(묶음 경계에서 멈춤). 시작·끝날 때 tv-progress run/done. TTS 대체는 이미 `dialogue_audio.dart` 84~86행.
- **11-22 18:40 PC 재가동(uk 전달)**: PAUSE 지움, screen `pt-refs-23`(11-23 01:00 2060 참고 음성)·`pt-tts-26`(11-26 01:00 3090 65편) 다시 걸음(11-25 칸은 이제 없음 — id). 3090 은 부팅 때 :8002 vLLM 이 22.9GB 를 쥐고 있을 수 있음 → night_pt.sh 가 06:30 까지 8GB 미만을 못 보면 exit 2 — 그때 uk 에 한 줄. Android 24(cdb8dd8, Zealot KtegX/564, PC 백업)·iOS 2611221839.
- **11-22 19시 사용자 「pc 작업은 잠시멈춤」(uk 전달)**: 새벽 실행기 screen `pt-refs-23`·`pt-tts-25`·`pt-tts-26` 내림 + `~/tts_work/pt/PAUSE`. **풀렸다는 전달이 오면** PAUSE 지우고 다시 건다: `screen -dmS pt-tts-26 zsh -c 'zsh tools/tts/night_pt.sh 26 0100 > ~/tts_work/pt/night_26.log 2>&1'`(참고 음성은 `--refs` 로 본 창 맨 앞에서 함께 만들어짐 — 따로 걸려면 `night_pt.sh <DD> 0100 --refs-only`). 날짜는 uk 배정대로. APK PC 백업(scp)도 멈춤 동안 건너뜀.
- **통합 앱 심사(11-23, 22개 언어 전체)**: 빈 메뉴 숨김 — 동사 활용(verbs_core.json 0개)·성·수(준비 중). 남은 미완성 표시: 언어감각 「영상 준비 중」(영상 없음), 오늘의 카드 「Minjun & Inês 스토리」 문구.
- **11-22 17:40 Grok 끝**: 장면 컷 10편×남·여 80장 → art 저장소 `~/talkverse/pt-art`(sparse, scene/pt, 6ef30ac2d) + `tools/scene_upload.py` 로 R2·D1 직접 게시(매니페스트 80, uk 원칙 「그 세션이 직접」). 언어감각 100줄 Grok → 5급(L2·L6·L7·L9·L10) 문법·한국어 오류를 지적해 Grok 이 다시 씀(옛 답 `data/review/grok/sense_old/`) → `sense_specs_1122.py apply` → 서버 원고 rev 7. 크롬 9260·터널 끔.
- **11-22 「막힌 것 각자 판단대로 완료」(사용자 → uk 전달) — 이 세션이 고른 것**:
  - 음성 = 전편 MOSS(uk 읽기 「전편 음성 여부 - TTS」). 65편 1,059조각, `tools/tts/night_pt.sh`(3090 5분 연속 8GB 미만일 때 시작·06:30 PAUSE). 11-07 실패 원인은 답이 없어 받아쓰기 기준 0.72→0.85, 옛 4편은 대사가 바뀌어 다시 만든다(옛 done → `~/tts_work/pt/done_1107_old.txt`). screen `pt-refs-23`(11-23 01:00 참고 음성 70개, 2060) · `pt-tts-25`(11-25 03:40~, 인도네시아어 다음, 못 들어가도 됨) · `pt-tts-26`(**11-26 01:00 본 창**, 첫 순서). 11-26 끝나면 「GPU 끝」+남은 조각을 **uk 와 아랍어앱**에 같이. Grok: 언어감각 = 이탈리아어 뒤 uk 「pt 시작」, 장면 컷 = 미얀마어앱 「Grok 끝」이 시작 신호 — **장면 컷 끝나면 「Grok 끝」을 uk 와 일본어앱에 같이**(다음 = 일본어 R4 컷). 11-26 00:01~00:55 는 일본어앱이 3090 사용(night_pt.sh 가 5분 연속 빌 때까지 기다림). 빌드 22(Zealot KtegX/536)·iOS 2611221549. 둘째·셋째 창은 uk 가 알려 줌. 끝날 때마다 uk 에 「GPU 끝」+남은 조각.
  - 회화 기기 음성(TTS) 연결 고침 — 빌드 21(925137f).
  - 언어감각 10급: 화면·메뉴(문법 구역 첫 칸) + 자리표시 원고(서버 원고 rev 6 에 포함, `script_publish.py` 가 `grammar/sense_course.json` 도 올림). 대사는 Grok — 초안 `tools/grok/sense_specs_1122.py`(skel→`data/review/grok/sense/`, 회차 `sense_run.sh`, 뒤 `apply` → `script_publish.py --publish`). 영상은 자리만(「영상 준비 중」, video_player 없음).
  - 단어 퀴즈: `word_quiz_screen.dart`(뜻 → 포르투갈어 4지선다, 절벽 1,919어). 단어 그림은 이미 연결돼 있음(ArtService, 매니페스트 1,792장).
  - 장면 컷 10편(남·여 20건): `tools/grok/scene_prompts.py` → `data/review/scene/*_prompt.md`, 회차 `scene_run.sh`(그림 도구 `grok_img.py`). Grok 순서 uk 요청함. 받은 그림 게시는 uk(`grok_art.py scene pt`).
  - 옛 L1 초안 5편: 지우지 않고 「이야기」 메뉴·문장 카드 DB 시드로 그대로 둔다(새 회화 65편과 겹치지 않음).
- **11-18 일본어앱 수준 맞추기(사용자 지시, 일본어앱 전달 `~/talkverse/ja/docs/RELAY_2026-11-18_ja_parity.md`)**: ① 원고 서버 받기 완료(3773146) — `ScriptSync`(`script/pt`, 대상 = 성별판 묶음 2개), 켤 때 15초, `tools/script_publish.py`·`turn_lock.py`. 서버 rev 2 = 11-10 Grok 답 15편을 Grok 문장 그대로 넣은 판(옛 rev 1 기준표로 실제 서버 받기 시험 통과). ② 남은 것: Grok 재작성 17편(uk 순서 4번 — 「pt 시작」 받으면 PC 9260, 「빠른」 모드) · 새 편 약 34편(30% 기준, 사용자 답 대기) · 언어감각 과정·단어 퀴즈 · 장면 컷 10장 · 빌드(Android+iOS) 뒤 uk 에 커밋·rev 보고. **회화 대사는 Grok 이 쓰고 Claude 는 초안·형식만(11-18 사용자 지시).**

## ▶ 다음 세션이 바로 할 일(2026-11-08 세션 종료 시점)
1. **Grok 완전 재작성**(11-09 재개 — **한자 세션 대행 중단**: 자기 크롬을 M4 에서 켜고 `ssh macmini4` 로 `/usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 <자기 포트>` 로 쿠키 동기화, 도구는 M6 `~/Hanja/tools/grok_req.py`·`grok_cdp.py` 를 복사해 씀, uk 의 방·9231 탭은 건드리지 않음 — `~/logs/rc/RELAY_grok_20261109.md`, 요청문 작성법 `~/talkverse/GROK_PROMPT_GUIDE.md`): 회화 32편(`data/dialogues_src/pt-PT/*.json`)을 편마다 새 방에서 「모든 줄 새로」 → 리뷰 → `build_dialogues.py`(원본 전부 한 번에) → `make_plan.py` → REVIEW_pt 갱신 요청.
   - **Grok 은 PC 크롬에서(사용자 지시 11-09 "집필 시작 안 한 세션은 PC 에서 시작") — 전체 절차 `~/talkverse/PC_GROK_GUIDE.md`(PC 크롬은 작업 스케줄러 사용자 john, 첨부는 PC 경로)**: `~/talkverse-uk/docs/GROK_CHROME_PORTS.md` 표에 빈 포트(예: 9248)를 먼저 적고, PC 에 프로필 `D:\chrome-grok-pt` 로 예약 작업 크롬을 띄운 뒤(헝가리어 `Grok-Chrome-hu-9247` 참고) M4·M6 에서 `ssh -fN -L <포트>:127.0.0.1:<포트> pc` 터널, 쿠키는 M4 에서 `grok_cookie_sync.py 9231 <포트>`.
   - **Grok 모델 = 「전문가」(사용자 지시 11-09)**: 크롬을 켜면 먼저 확인 — `ssh macmini4 '/usr/bin/python3 ~/talkverse-uk/tools/grok_mode.py <포트> --check'`, 아니면 `--check` 없이 실행해 전문가로 바꾼다(화면에서는 입력창 옆 모델 단추).
   - **Grok 프롬프트 최소화(사용자 지시 11-09)**: 규칙은 문서에 한 번만 쓰고, 방 첫 메시지에서 「이후 파일 이름 한 줄만 보낸다」고 약속한 뒤, 이후 채팅은 한 줄씩만 보낸다. 그림이 처음과 달라지면 최초 통과 그림을 기준으로 한다(이미 만든 것은 그대로).
   - 감정 열: 회화를 만들거나 다시 쓸 때 줄마다 emotion/segs 를 넣는다(이미 32편 모두 있음, `tools/tts/make_plan.py`).
2. **앱 연결(전략 문서 단계 A)** `docs/APP_BUILD_STRATEGY_pt.md`: pubspec 에 `assets/data/pt-PT/` 등록, `DialogueService` 를 새 폴더 로더로, 회화 음성 재생(`dialogue_audio.dart` 이식). Android·iOS 함께 올림.
3. **절벽 단어 뜻 373어 채우기**(회화 밖 동결 해제됨): `assets/data/freq/lang_pt_top.csv` 뜻 빈칸 → `tools/build_cliff_words.py` 재실행.
4. **음성 재시험**: 사용자가 실패 원인(억양·발음·감정·목소리)을 아직 답하지 않음. 답 받으면 QA 기준 0.9·어말 s 검사로 1편 재시험(uk 에 순서 요청).
6. 답 없는 사용자 질문: 성별판 형식(A9, 지금 = 판별 파일)·강세 부호(B10, 지금 = 표준 철자) — `docs/DIALOGUE_RULES_pt.md` §D.
- 결정된 것: 레벨 = 문법 단계 R0~R5, 존칭 R3, 넓힌 어휘 상한, 접어 R1/R2/R5, 접속법 R4(굳은 표현 R0) — `docs/GRAMMAR_LEVELS_pt.md`. 굴절 노출 점검 `~/.venvs/pt_nlp/bin/python tools/check_inflection.py`.

## 11-09 가격·스토어·통합 앱
- 가격 확정(b1aa979, uk 작성): 상품 `lang_pt_1m·3m·1y·life`·`all_1y·all_life`, 결제 시트 정가 취소선·규정 표기·약관 링크. 옛 평생 ID 는 복원 때 `lang_pt_life`. 무엇을 잠글지는 사용자 결정 대기.
- 스토어 차별화 `docs/STORE_PRODUCTS.md`(지침 4.3 — 설명 첫 줄·전용 도구 4·실측 숫자·심사 메모·스크린샷 순서). 출시 전에 채울 것(동사 활용 0개·성·수 준비 중·회화 초안·음성)도 거기.
- 통합 앱 연결점(de477f6, `~/talkverse/talkverse-app/EMBED_GUIDE.md`): `lib/embed.dart`(embedInit/embedApp)·`lib/core/embed_env.dart`(assetPath·dataDir)·`lib/core/prefs.dart`(설정 키 `pt_` 접두, 단독 앱 옛 키 한 번 이동)·DB `pt_portuguese_universe`. 패키지 `portuguese_universe`, 콜백 `talkverse.pt://auth`, drift 2.34.4·drift_flutter 0.3.1·sqlite3_flutter_libs 0.6.0+eol. **통합 앱 자체는 uk 담당 — 여기서 고치지 않는다.** 새 코드도 SharedPreferences 대신 `Prefs`, rootBundle·Image.asset 은 `assetPath()`.

## ⛔ 지금 걸려 있는 사용자 지시
- ~~콘텐츠 생성 금지~~ — 2026-11-08 사용자가 회화·회화 밖 모두 해제.
- **아이콘은 talkverse.uk 세션 담당** — mipmap·AppIcon 파일을 직접 고치지 말고 요청.
- **Grok 은 이 세션이 직접**(11-09 한자 세션 대행 중단 — 위 1번 절차).
- **맥미니(M6) 부하**: 시뮬레이터는 쓰고 바로 `xcrun simctl shutdown`, 빌드는 `ps -axo args= | grep -c '^[^ ]*dartvm .*flutter_tools'` 가 3 이상이면 기다렸다가.

## 상태 표
| 항목 | 상태 |
|---|---|
| 캐릭터 시안 ① | **통과**(11-03) — `data/review/art/chars_pt_v1.jpg`, 인물표 `CHARACTERS.md` |
| UX/UI 시안 ② | **통과**(11-03) — 글 `data/review/uxui/sian_pt_01.md`, 그림 `sian_pt_02.jpg`(PT-01 은 캐릭터 미반영으로 다시 그림) |
| 아이패드 빌드 ③ | 코드 `ba4007e`·`b73eec4`, 아이패드 스크린샷 9장 넘침 0·통합 테스트 통과 |
| Android | CI 빌드 **17**(de477f6) · Zealot(11-09) · PC 백업 완료 |
| iOS | TestFlight **빌드 2611091215**(11-09, 가격·통합 앱 연결점 포함, Sign in with Apple 확인) · IPA PC 백업 |
| 로그인·결제 | 코드 `d58eb09`(Talkverse ID client_id `pt`, 상품 `com.talkverse.portugueseUniverse.lifetime`/`lang_pt`) — 잠근 화면은 아직 없음 |
| 절벽(레마) | **판별 재산정 11-03** — pt-PT R1 55·R2 83·R3 217·R4 656(상위 2,500 90.1%) / pt-BR 63·96·243·727, 자국 작품 자막 기준(`data/cliff/README.md`, `tools/pt_cliff.py`). 옛 234·403·1,134 폐기. 사이트 카드 = pt-PT 값 |
| 단어 그림 리스트 | talkversehanja `talkverse_art/words/pt.csv` = 새 레마 순위 2,500(PT·BR 합침, 구간 PT 경계, R5 = 절벽 밖, 340f9b5)·`pt_food.csv`(50), uk 세션이 D1 다시 적재 — 그림은 `GET https://auth.talkverse.uk/art/pt/manifest` |
| 저작권 정리 | 책 이름·책 파서 삭제 + 이력 재작성·강제 push 끝(11-02, 사용자 승인) |

## 11-08 회화 레벨 = 문법 단계 R0~R5(굴절어 전략, `docs/DIALOGUE_RULES_pt.md`)
- **11-08 전편 초안 32편**(제한 해제, Opus): R0 8 · R1 7 · R2 5 · R3 4 · R4 4 · R5 4편, 턴 335, chaos 47%. 원본 `data/dialogues_src/pt-PT/level0~5.json` + `sample_r1_r4.json`. Grok 완전 재작성(11-10 뒤) → 리뷰 → DB·앱 연결 대기.
- 레벨별 한 편씩 6편: R0 `r0_love_c1`(level0.json) · R1~R4 기존 4편(sample_r1_r4.json) · R5 `r5_work_b1`(level5.json). 작성 지시서 `data/dialogues_src/BRIEF_pt.md`. 사용자 검수 통과를 uk 가 전하면 나머지를 이 지시서로 끝까지 쓴다(편 수는 레벨당 핵심 약 50문장).
- 빌드: `python3 tools/build_dialogues.py data/dialogues_src/pt-PT/*.json` 를 **모든 원본을 한 번에** 넘겨 돌린다(리뷰 md 를 넘긴 파일로만 다시 씀).

## 11-07 회화 Claude 초안(사용자 지시: 회화 작성 제한 해제, 굴절어는 레벨별 한 편씩)
- 4편으로 멈춤: R1 `r1_love_a1` · R2 `r2_friends_b1` · R3 `r3_life_b1` · R4 `r4_work_b1`(유럽판, 남·여 판별 파일 8개). R0 은 R1 에서 나누는 구간이라 따로 안 썼다. 브라질판은 아직 없음.
- 원본 `data/dialogues_src/pt-PT/`(성별 표시 `{남|여}`) → `tools/build_dialogues.py` → `assets/data/pt-PT/dialogues/<male|female>/R*/`. 독음 `tools/rd_pt.py`. 읽는 판 `data/review/write/dialogues_pt_review.md`.
- 앞으로 쓰는 회화는 턴마다 `emotion`, 감정이 바뀌면 `segs`([감정, 본문])를 원본에 함께 쓴다(값 16개 = 일본어앱 `data/tts/PLAN_GUIDE.md`, 사용자 지시 11-07). `tools/tts/make_plan.py` 가 원본의 감정으로 `data/tts/plan/` 을 자동 생성한다(손으로 쓰지 않는다). 순서: `build_dialogues.py` → `make_plan.py` → `make_jobs.py`.
- pubspec 에 안 넣어 앱에는 아직 없음. 다음 단계: Grok 재작성(11-10 이후, 편 1개씩) → 리뷰 → `lemmas`(spaCy) → 앱 연결(`DialogueService` 는 아직 L1.json 만 읽음). 조연 Dona Fernanda·Marta 는 그림 기준이 없다.

## 11-07 회화 음성(4편 102줄, 약 6분)
- R2 `audio/pt/…`·D1 `audio_lines`(lang `pt`) 올림, 목록 `data/tts/audio_pt.json`, 리뷰 `data/review/REVIEW_pt.html` → uk 세션에 갱신 요청함. 도구 `tools/tts/`, 작업 폴더 `~/tts_work/pt`, 받아쓰기 venv `~/.venvs/tts_zh`.
- 조각 85개 중 84개 통과. r2_friends_b1 3턴 남성판 「O quê?!」(`03_0_m`)는 세 번 재생성해도 길이 기준 초과·받아쓰기 「Ok.」 — 가장 나은 판으로 올렸다. 유럽판 억양은 사람이 듣고 판단해야 한다.
- 앱 재생 코드(`dialogue_audio.dart` 등)는 아직 없다. 회화 새 구조를 앱에 연결할 때 함께.

## 11-08 「문자와 발음」 기초 메뉴(공통 프롬프터 §5-3)
- `lib/screens/pt_sounds_screen.dart` · `lib/widgets/pt_sound_sheet.dart` · 데이터 `lib/services/pt_phonetics.dart`(알파벳 26 · 모음·악센트 8 · 비모음 8 · 자음 조합 8 · 모음 약화 4). 조음 그림 `assets/images/ipa/places_of_articulation.png` 는 임시(출처 표기 없음, 출시 전 공용 Grok 그림으로 교체).

## 11-07 단어·메뉴 개편(`1032064`, 일본어앱 `docs/MENU_WORDS_2026-11-07.md` 이식)
- 절벽 단어: 유럽판 절벽 순위 2,000위, 20어 단원·타일, 「회화 단어 포함(+5)」. 데이터 `tools/build_cliff_words.py` → `cliff_pt_PT.csv`·`conv_words_pt.json`. **`lang_pt_top.csv` 의 rank 는 PT·BR 합친 그림 목록 순서 — 절벽 순위로 쓰지 말 것.**
- 상위 2,000어 중 373어는 뜻 없음(단어만 표시) — 콘텐츠 금지가 풀리면 채운다. 레마는 사용자 지시(11-07)로 그대로 둔다.
- 앱 소개(`about_screen.dart`, 2번 칸 = 브라질판 표), 메뉴 기초→문법→회화→단어→참고, 「문장 말하기」, 회화 노트·앱 업데이트 타일 제거(코드 `update_screen.dart` 는 남음), 프로필 정리·학습 기록 초기화(회화·동사).
- 문장 레마 탭(`lib/widgets/lemma_text.dart`), 독음 전역 토글 `KoReadingPrefs` 기본 미표시·켤 때 안내.
- 아직 안 본 것: 실제 화면 스크린샷 — iOS 재개 뒤 `integration_test/menu_words_test.dart` + `tools/pane_shots.py`. 그 다음 `tools/ios_release.sh` → TestFlight, uk 세션에 한 줄 답.

## 11-04~05 일본어앱 변경 이식(`ee8e5a1`·`ce9c53c`·`aa4b02d`·`91be624`)
- 대사는 그림 아래 띠(오버레이 말풍선 없음), 카드 앞면 한국어, 턴 `lemmas` + 레마 칩(`tools/add_lemmas.py`, 고침표 `LEMMA_FIX`), 빈도 단어 2,505어(`assets/data/freq/lang_pt_top.csv`, uk 세션 작성) — 레마 93개 전부 연결.
- 시작 때 그림 기기 내려받기(`lib/services/content_sync.dart`·`lib/screens/sync_screen.dart`, 929장·약 24MB), `assets/data/version.json` db=4, 이름 없으면 묻기, `<편id>_f` 컷 먼저.
- **DB 다시 채워도 학습 기록 유지**(`SeedLoader` 가 (레벨·편·턴 번호)로 되붙임, `test/seed_progress_test.dart`). 데이터를 바꾸면 version.json 번호만 올린다.
- 아직 없음: 여자 학습자 컷·조연 캐릭터 시트(⑦⑧ 의 그림) — Grok 대기 해제 뒤. 코드는 준비됨.
- 빌드 대기 수는 `ps -axo args= | grep -c '^[^ ]*dartvm .*flutter_tools'` 로 센다(`pgrep -f flutter_tools.snapshot` 은 대기 명령까지 세어 서로 기다리게 된다).

## 이번에 만든 것(③)
- 넓은 화면(가로 720+): 레일 + 왼쪽 탭 | 오른쪽 칸(`lib/core/pane.dart`), 폰은 하단 탭·세로 고정(`main.dart` `_setOrientations`).
- 회화 리더(`lib/widgets/episode_play_pane.dart`) — 장면 컷(지금은 공유 단어 그림 → 이모지)·말풍선·캡션·대화 스크립트·재생/속도/자막 칩·편 끝 연출, 그림 카드(`dialogue_card_screen.dart`), 회화 홈(`dialogue_screen.dart`).
- 포르투갈어 칸: 독음의 「쉬」(어말 s·z)·「아웅」(비모음 ão) 표시 + ⓘ 범례(`lib/widgets/pt_reading.dart`), 자막 줄 끝 「Portugal ▾」 칩(브라질판 준비 중 안내).
- 「나」 성과 데스크(진행 탭), 학습자 이름·성별(프로필), 홈 메뉴 「회화」→ 새 리더 · 옛 화면 「회화 노트」.
- 데이터는 그대로 — 초안 `assets/data/dialogues/L1.json` 을 `lib/services/dialogue_service.dart` 가 읽어 변환.
- 화면 문구 스페인어 잔재 정리(Olá!·INICIANTE 1·Minjun & Inês·Progresso·Dia 1).
- 스크린샷 흐름: `integration_test/dialogue_pane_test.dart` + `tools/pane_shots.py`(아이패드 시뮬레이터 「pt-shots iPad Pro 11」 3F293F2F-E008-495C-AE42-B1AC2CF6F5C5, 쓴 뒤 shutdown).

## 사용자가 할 일
1. **평생 이용권으로 무엇을 열지** 결정(예: R2 이상 회화·단어, 브라질판) — 정해지기 전에는 잠그지 않는다.
2. 스토어 인앱 상품 등록(iOS `com.talkverse.portugueseUniverse.lifetime`, Play `lang_pt`), 데모 계정에 lang `pt` 이용권 부여는 talkverse.uk 세션에 요청.

## 다음 할 일(지시가 오면)
- 동사 활용 시트(시안 PT-01 칸 ①) — `assets/data/grammar/verbs_core.json` 이 비어 있어 미구현. 콘텐츠 금지가 풀리면 동사 데이터와 함께.
- 회화: R1~R4 재태그·성별판(남·여 파일)·pt-PT/pt-BR 폴더·반전 턴·검수(공통 원칙 https://talkverse.uk/talkverse/dialogue-rules/). 지금 초안은 남성 학습자·유럽판뿐.
- 절벽 말뭉치 한계: 자국 작품 수가 적고(PT 181편·BR 115편), pt-BR 은 브라질판 전용 자막 묶음이 아니라 포르투갈어 묶음 안의 브라질 제작 작품 — 더 정확히 하려면 브라질판 묶음을 받아 분류부터.
- 공용 사전 원본 `talkverse/_update_kit/l10n/l10n_dict.dart` 에 이 앱에서 추가한 로그인·리더 문구를 옮길지(다른 앱 세션과 겹치지 않을 때).
- 작업 트리에 줄바꿈(CRLF)만 다른 파일이 남아 있다 — `git add -A` 금지, 바꾼 파일만 경로로.

## 11-22 밤 — 토크버스 커리큘럼(전 언어 공통, `~/talkverse/CURRICULUM_SPEC.md`)
- 1998a38 첫 구현 → 75e96e8 일본어 기준(ja ceb91c3) 맞춤(service·screen·test·l10n 그대로, 대상어 tl·낱말 경계 빈칸·독음 줄) → fa96839 칩 줄 Wrap(300 폭 넘침).
- 저장 `pt_curriculum_v1`(Prefs 접두) + `today:{day,new,review}`. 포르투갈어 회화 묶음에 lemmas 없음 → 문제는 뜻 4지선다만(빈칸은 표면형 있는 줄만).
- AI 회화 작성: `custom_script_screen/service` 이식, 서버 `https://talkverse.uk/api/script/pt`, `kCustomScriptLive=false`(숨김, 켜는 것은 사용자 결정).
- 사용자 「넣어야지」 → 커리큘럼은 심사 빌드에 보이게. 빌드: Android CI 27(Zealot https://apps.talkverse.uk/KtegX/619·PC 백업), iOS TestFlight 2611222203.

## 11-23 새벽 — 문법 스텝 서버 받기(사용자 지시, uk 경유)
- 1436a9e: 스텝 목록 `assets/data/grammar/lessons.json`(지금 15칸, 개수·순서·제목은 데이터대로 — 서버 목록에서 빼면 사라지고 더하면 생김), 각 스텝 `grammar/lessonN.json` 은 ScriptSync(서버 판 우선·묶음 대체), 패턴 빈 스텝은 숨김. 내용 있는 스텝 1/15. `script_publish.py` 대상에 문법 파일 포함 → 서버 원고 rev 8.
- 빌드: Android CI 28(Zealot https://apps.talkverse.uk/KtegX/641·PC 백업), iOS TestFlight 2611222334. M6 디스크 규칙(uk): iOS 빌드는 10GB 이상·한 번에 한 세션(`pgrep xcodebuild`), 올린 뒤 build/ 바로 삭제.
- ⚠ `ios/Runner.xcodeproj/project.pbxproj` 에 이 세션 전부터 커밋 안 된 변경(130줄)이 있다 — `git checkout` 으로 되돌리지 말 것.

## 11-23 06시 — 음성 받아쓰기 검사 다시(한국어앱이 찾은 qa 캐시 버그, uk 전달)
- `tools/tts/qa.py`: 캐시 키에 대사 글·파일 생성 시각(mtime)을 넣음(ko c6433c4 와 같게) — 같은 이름으로 다시 만든 조각에 옛 점수가 남던 버그. 옛 캐시는 `~/tts_work/pt/wav/qa_1107_bak.json`.
- 서버에 올라 있던 11-07 시험 음성 102줄 중 지금 대사와 글이 같아 실제로 재생되는 것은 r2_friends_b1 20줄뿐(나머지 82줄은 대사가 바뀌어 앱이 TTS 로 읽음). 다시 채점 → 조각 21개 중 불합격 2(02_0_c 0.41, 03_0_m 파일 없음) → D1 `audio_lines` 에서 그 턴 3줄(2턴 m·f, 3턴 m)만 지움(서버 목록 102→99), `data/tts/audio_pt.json` 도 맞춤. 11-26 본 생성 때 전편 새로 만들어 다시 올라간다.
- `run_all.py` `sh()`: PC 오류문(cp949)을 utf-8 로 못 읽어 실행이 죽던 것 → `errors='replace'`.
- 참고 음성(11-23 01:00): 118개 중 잡음 기준(-60dB) 미달 47개가 3회 다시 만들어도 그대로(-56~-59dB, VoxCPM 바닥 잡음) — 기준(§5 공용)은 손대지 않고 uk 에 알림. 11-26 은 PC 에 있는 참고 음성을 그대로 쓴다.
- 11-22 19시 멈춤 때 screen 은 내렸지만 안의 night_pt.sh(25일 03:40 둘·26일 하나)가 남아 돌고 있었다 → 종료. 지금은 screen `pt-tts-26` 하나만.

## 11-23 07시 — 음성은 uk 「pt 지금 시작」 대기(고정 새벽 실행기 내림)
- uk: 3090 은 낮에도 음성, 순서 zh → ko 재생성 → es → ja R4 → **pt**. screen `pt-tts-26`(11-26 01:00) 내림 — 지금 걸린 실행기 없음.
- 「pt 지금 시작」이 오면: `screen -dmS pt-tts zsh -c '~/.venvs/tts_zh/bin/python tools/tts/run_all.py ~/tts_work/pt 3 --refs > ~/tts_work/pt/run_day.log 2>&1'`(`--night` 없음) → `tv-progress pt run`. 앞 순서가 3090 을 달라면 `touch ~/tts_work/pt/PAUSE`(묶음 경계에서 멈춤). 끝나면 「GPU 끝」+남은 조각을 uk·아랍어앱에, `tv-progress pt done`, `data/tts/audio_pt.json` 커밋.
- 참고 음성 잡음 미달 47개(-56~-59dB)는 uk 판단으로 통과(모델 바닥 잡음) — 그 목소리로 만든 본 음성의 받아쓰기·음량 불합격이 늘면 그 목소리만 다른 참고로 바꾼다. 공용 §5 문서는 그대로.
- uk(11-23 07:1x): 3090 「비었다」는 nvidia-smi 만으로 판단 금지(묶음마다 모델을 올렸다 내려 몇 초씩 576MiB 로 보임) — ① 앞 세션 「GPU 끝」/uk 「pt 지금 시작」 + ② PC `D:	ts_test\job\job.log`·`moss_jobs.json` 수정 시각 5분 넘게 멈춤, 둘 다일 때만. night_pt.sh 의 8GB 조건은 시작 신호를 받은 뒤에만.

## 11-23 낮 — 커리큘럼 §12(단계 1~5·서버 목록)
- 863dc90: 단계·편 목록 `assets/curriculum_pt.json`(rev 1, 기본 대응 R0+R1→1 … R5→5, 편 27·15·8·8·7) → 서버 `https://talkverse.uk/api/curriculum/pt` rev 가 더 높으면 받아 prefs `curriculum_plan_v1` 에 두고 씀(지금 404). 앱에 없는 id 건너뜀·빈 단계 숨김, 옛 R 저장값 → 단계, JSON 실패면 회화 레벨 동작.
- ca1c1e2: 단계 JSON 의 pass(시험 판정·문구)·daily(가볍게·보통·집중 새 편 수)도 읽음(없으면 80 / 1·2·3). prep 은 pt 없음.
- uk 에 편 목록 경로(`…/art/script/pt/pt-PT/dialogues/male.json`)와 이 JSON 을 알림 — D1 값은 uk 가 채움.
- 빌드: Android 29(KtegX/660)·30(KtegX/666, PC 백업), iOS 2611231202·2611231212. 음성은 uk 「pt 지금 시작」 대기 그대로.

## 11-23 오후 — 심사 수정·이용권 잠금
- b4ce04d 심사 점검(비속어 10개 단어표·퀴즈·시드 제외 `lib/core/word_filter.dart`, 로그인 문구·준비 안 된 제공자 숨김, 결제 문구 플랫폼별·해지 안내 Talkverse). 4f39dce 이용권 잠금(PAYWALL_SPEC, `lib/data/access.dart`): 무료 = 커리큘럼 1단계·회화 R0·R1·L1·문법 1~2스텝·언어감각 1급, 한도는 커리큘럼 JSON rev 2(free·freeSteps·freeSenseLevels). 결제 화면 스토어 가격만·불러오기 실패 시 다시 시도/닫기. 저장 pt_entitlement_v1·all_entitlement_v1. 시작 복원은 안드로이드만(iOS 는 암호 창 우려 — uk 에 알림).
- Android 32(Zealot KtegX/670, PC 백업).
- **uk(11-23 오후): M6 디스크 빠듯 → 단독 iOS 빌드(TestFlight) 당분간 멈춤.** 출시는 통합 앱(uk 가 1.0.0+15 로 묶어 올림). 단독 앱은 Android CI·Zealot 만. 4f39dce iOS 빌드는 이미 돌던 것이라 끝까지 두고 build/ 삭제.
