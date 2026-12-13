import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../embed.dart';
import '../services/curriculum_service.dart';
import '../widgets/pt_decor.dart';
import 'about_screen.dart';
import 'chunk_search_screen.dart';
import 'conversation_screen.dart';
import 'curriculum_screen.dart';
import 'custom_script_screen.dart';
import 'l0_course_screen.dart';
import 'dialogue_screen.dart';
import 'episode_screen.dart';
import 'grammar_lesson_screen.dart';
import 'profile_screen.dart';
import 'appendix_screen.dart';
import 'dialogue_level_screen.dart';
import 'pt_letters_screen.dart';
import 'sentence_flashcard_screen.dart';
import 'speaking_practice_screen.dart';
import 'progress_screen.dart';
import 'sense_course_screen.dart';
import 'topic_vocab_screen.dart';
import 'word_flashcard_screen.dart';
import 'word_freq_screen.dart';
import 'word_quiz_screen.dart';
import '../core/l10n.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  static const List<Widget> _screens = [
    HomeScreen(),
    ConversationScreen(),
    ProgressScreen(),
    ProfileScreen(),
  ];

  static List<NavigationDestination> get _tabs => [
    NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('홈')),
    NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: tr('학습')),
    NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: tr('진행')),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('프로필')),
  ];

  final _pane = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(index: _index, children: _screens);
    // 폰(한 화면): 하단 탭 + 내용 전체 화면
    if (!isWide(context)) {
      return Scaffold(
        body: stack,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: _tabs,
        ),
      );
    }
    // 넓은 화면(아이패드·태블릿·폴드 펼침): 레일 + 왼쪽 칸(탭 화면) | 오른쪽 칸(연 화면) — 일본어앱 main_screen 과 같은 구조(2026-11-03).
    // 회화 재생·카드 같은 학습은 openFull 로 전체 화면.
    final w = MediaQuery.sizeOf(context).width;
    final left = (w * 0.34).clamp(300.0, 440.0);
    return Pane(
      navKey: _pane,
      child: NavigatorPopHandler(
        onPopWithResult: (_) => _pane.currentState?.maybePop(),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: w >= 900 ? NavigationRailLabelType.all : NavigationRailLabelType.selected,
                  backgroundColor: AppColors.washiDeep,
                  indicatorColor: AppColors.beni.withValues(alpha: 0.12),
                  selectedIconTheme: const IconThemeData(color: AppColors.beniDeep),
                  unselectedIconTheme: const IconThemeData(color: AppColors.muted),
                  selectedLabelTextStyle: const TextStyle(color: AppColors.beni, fontSize: 11, fontWeight: FontWeight.w600),
                  unselectedLabelTextStyle: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600),
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(icon: t.icon, selectedIcon: t.selectedIcon, label: Text(t.label)),
                  ],
                  // 레일 맨 아래 「앱 소개」(일본어앱과 같은 자리)
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Builder(
                          builder: (context) => InkWell(
                            onTap: () => _pane.currentState?.push(MaterialPageRoute(builder: (_) => const AboutScreen())),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.info_outline, color: AppColors.muted, size: 22),
                                  const SizedBox(height: 2),
                                  Text(tr('앱 소개'), style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                SizedBox(width: left, child: stack),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                Expanded(
                  child: ClipRect(
                    child: Navigator(
                      key: _pane,
                      onGenerateInitialRoutes: (_, _) => [MaterialPageRoute(builder: (_) => const _PanePlaceholder())],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 오른쪽 칸이 비어 있을 때.
class _PanePlaceholder extends StatelessWidget {
  const _PanePlaceholder();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TileBadge(text: 'PT', size: 56, color: AppColors.lusa),
              const SizedBox(height: 14),
              Text(
                tr('왼쪽에서 고르면 여기에 열립니다 · 회화 재생·카드는 전체 화면'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      body: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, height: 260, child: MeshBackdrop()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Text(
                                'Olá!',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tinta,
                                  letterSpacing: -1,
                                ),
                              ),
                              SizedBox(width: 6),
                              Text('👋', style: TextStyle(fontSize: 22)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr('오늘도 시작해요'),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.tintaLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 연속 학습 = 커리큘럼 오늘 분량을 이어서 한 날 수(늘 1 이던 것, 외부 리뷰 12-13). 0 이면 칩을 숨긴다
                    FutureBuilder(
                      future: CurriculumService.instance.ensureLoaded(),
                      builder: (_, _) => ValueListenableBuilder<int>(
                        valueListenable: CurriculumService.instance.changed,
                        builder: (_, _, _) {
                          final n = CurriculumService.instance.state.streakShown(CurriculumService.instance.today);
                          return n > 0 ? Padding(padding: const EdgeInsets.only(right: 8), child: StreakChip(days: n)) : const SizedBox.shrink();
                        },
                      ),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.cal,
                        border: Border.all(color: AppColors.gualda),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: AppColors.rojo, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  tr('오늘의 학습'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.rojo,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 8),
                const _TodayMission(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    SolMark(size: 22),
                    SizedBox(width: 8),
                    Text(
                      tr('메인 메뉴'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MenuGrid(),
                const SizedBox(height: 28),
                const BandDivider(),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    tr('포르투갈어유니버스 · 2026'),
                    style: TextStyle(
                      color: AppColors.tintaLight,
                      fontSize: 11,
                      letterSpacing: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 홈 '오늘의 학습' — 첫 미완료 에피소드와 실제 진행도 연결.
class _TodayMission extends StatefulWidget {
  const _TodayMission();

  @override
  State<_TodayMission> createState() => _TodayMissionState();
}

class _TodayMissionState extends State<_TodayMission> {
  EpisodeMeta? _meta;
  int _learned = 0;
  int _total = 40;

  @override
  void initState() {
    super.initState();
    UiLang.packRev.addListener(_onPack);
    _load();
  }

  // 화면 언어를 바꾼 직후에는 뜻풀이 묶음이 아직 안 와서 편 제목이 한국어로 그려진다 — 오면 다시 그린다.
  void _onPack() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    UiLang.packRev.removeListener(_onPack);
    super.dispose();
  }

  Future<void> _load() async {
    await EpisodeCatalog.instance.ensureLoaded();
    final all = EpisodeCatalog.instance.all;
    if (all.isEmpty) return;
    final turns = await appDb.select(appDb.turns).get();
    final progress = await appDb.select(appDb.userProgress).get();
    final learnedIds = progress.where((p) => p.learned).map((p) => p.turnId).toSet();
    for (final meta in all) {
      final epTurns = turns
          .where((t) => t.level == meta.level && t.episodeId == meta.id)
          .toList();
      final total = epTurns.length;
      final learned = epTurns.where((t) => learnedIds.contains(t.id)).length;
      if (total == 0 || learned < total || meta == all.last) {
        if (mounted) {
          setState(() {
            _meta = meta;
            _learned = learned;
            _total = total == 0 ? 40 : total;
          });
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    if (meta == null) return const SizedBox(height: 120);
    final ratio = _total == 0 ? 0.0 : _learned / _total;
    return InkWell(
      onTap: () async {
        await openPane(context, (_) => EpisodeScreen(meta: meta));
        _load();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.rojoDeep, AppColors.rojo],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('회화'),
              style: const TextStyle(
                color: AppColors.gualdaBright,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${meta.level} · ${tr(meta.title)}',
              style: const TextStyle(
                color: AppColors.cal,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              trf('Alex & Inês 스토리 {0}', [meta.emoji]),
              style: TextStyle(color: AppColors.cal.withValues(alpha: 0.85), fontSize: 12),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: AppColors.rojoDeep,
                color: AppColors.gualdaBright,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$_learned / $_total ${tr('턴')}',
              style: const TextStyle(color: AppColors.cal, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// 메인 메뉴 — 기초 → 문법 → 회화 → 단어 → 참고(일본어앱 2026-11-07 개편과 같은 순서).
class _MenuGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sections = <(String, List<_MenuItem>)>[
      // 정규과정(vi af2e4ad, 사용자 pt 창 12-03 「지금 vi 대로」): 언어감각 익히기 → L0~L4 를 차례로 → 절벽 단어
      (tr('정규과정'), [
        _MenuItem(label: tr('언어감각 익히기'), sub: tr('매일 읽으세요'), badge: '🧠', color: AppColors.beni,
          builder: (_) => const SenseCourseScreen()),
        _MenuItem(label: tr('자주 쓰는 문장'), sub: tr('200문장 · 상황 17묶음'), badge: '💬', color: AppColors.beni,
          builder: (_) => const L0CourseScreen()),
        for (final lv in DialogueLevel.all)
          _MenuItem(label: tr(const {'L1': '짧은 채팅', 'L2': '긴 채팅', 'L3': '장면 회화', 'L4': '주제별 회화'}[lv.code] ?? lv.sub), sub: '', badge: lv.code.substring(1), color: AppColors.beniLight, // 배지 = 단계 숫자(내부 코드 L1~L4 는 화면에 내지 않음)
            builder: (_) => DialogueLevelScreen(level: lv)),
        _MenuItem(label: tr('자주 쓰는 단어'), sub: tr('많이 쓰는 차례로 2,063낱말'), badge: '📊', color: AppColors.lusa,
          builder: (_) => const WordFreqScreen()),
      ]),
      (tr('기초'), [
        _MenuItem(label: tr('글자와 발음'), sub: tr('글자 띠 · 입 모양 · 예시 낱말'), badge: 'Ãã', color: AppColors.er,
          builder: (_) => const PtLettersScreen()),
        _MenuItem(label: tr('문법'), sub: tr('기본 문형'), badge: 'G', color: AppColors.rojoDeep,
          builder: (_) => const GrammarHubScreen()),
        // 동사 활용(verbs_core.json 0개)·성·수(준비 중) 는 내용이 찰 때까지 메뉴에서 숨김 — 통합 앱 심사(11-23)에 빈 화면이 보이지 않게(11-22)
      ]),
      (tr('회화'), [
        _MenuItem(label: tr('회화'), sub: tr('레벨별 회화'), badge: 'Ch', color: AppColors.beniLight,
          builder: (_) => const DialogueHomeScreen()),
        _MenuItem(label: tr('문장 말하기'), sub: tr('한글 보고 포르투갈어로 · 10초/5초/2초'), badge: '🎙', color: AppColors.rojo,
          builder: (_) => const SpeakingPracticeScreen()),
        _MenuItem(label: tr('문장 카드'), sub: tr('뜻 보고 떠올리기'), badge: 'S', color: AppColors.tinta,
          builder: (_) => const SentenceFlashcardScreen()),
        // AI 회화 작성(맞춤 회화) — 일본어앱과 같은 화면, 작성기·결제 흐름이 켜질 때까지 숨김(CURRICULUM_SPEC §11, 켜는 것은 사용자 결정)
        if (kCustomScriptLive)
          _MenuItem(label: tr('AI 회화 작성'), sub: tr('나만의 회화'), badge: '✍', color: AppColors.beniDeep,
            builder: (_) => const CustomScriptScreen()),
      ]),
      (tr('단어'), [
        _MenuItem(label: tr('단어 퀴즈'), sub: tr('3단계 · 4지선다 10문제'), badge: 'Q', color: AppColors.irregular,
          builder: (_) => const WordQuizHome()),
        _MenuItem(label: tr('단어'), sub: tr('주제별 단어'), badge: 'W', color: AppColors.oliva,
          builder: (_) => const TopicVocabScreen()),
        _MenuItem(label: tr('표현'), sub: tr('주제별 표현'), badge: 'E', color: AppColors.rojoLight,
          builder: (_) => TopicVocabScreen(
              title: tr('주제별 표현'),
              asset: 'assets/data/vocab/travel_expressions.json')),
        _MenuItem(label: tr('단어 카드'), sub: tr('낱말 뒤집어 보기'), badge: 'R', color: AppColors.gualdaDeep,
          builder: (_) => const WordFlashcardScreen()),
      ]),
      (tr('참고'), [
        _MenuItem(label: tr('청크 검색'), sub: tr('회화에서 표현 찾기'), badge: '🔍', color: AppColors.gualdaDeep,
          builder: (_) => const ChunkSearchScreen()),
        _MenuItem(label: tr('부록'), sub: tr('키보드 연습 · 여행 포르투갈어'), badge: '📎', color: AppColors.tinta,
          builder: (_) => const AppendixScreen()),
      ]),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 토크버스 커리큘럼 — 홈 첫 화면, 회화 메뉴 위(전 언어 공통 기준 CURRICULUM_SPEC.md, 2026-11-22)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: const CurriculumHomeCard(),
        ),
        for (final (title, items) in sections) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
            child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.rojo)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 150, // 고정 높이 — 아이패드 왼쪽 좁은 칸(300~440)에서 비율로 잡으면 아래가 넘친다
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => _MenuTile(item: items[i]),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MenuItem {
  final String label;
  final String sub;
  final String badge;
  final Color color;
  final WidgetBuilder builder;
  _MenuItem({
    required this.label,
    required this.sub,
    required this.badge,
    required this.color,
    required this.builder,
  });
}

class _MenuTile extends StatelessWidget {
  final _MenuItem item;
  const _MenuTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openPane(context, item.builder),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cal,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gualda),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
            BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1), spreadRadius: -1),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TileBadge(text: item.badge, size: 44, color: item.color),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown, // 「문장 말하기」가 좁은 칸에서 두 줄로 꺾이지 않게
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tinta,
                  ),
                ),
              ),
              if (item.sub.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.sub,
                  style: const TextStyle(fontSize: 10, color: AppColors.tintaLight),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ignore: unused_element
class _ComingSoon extends StatelessWidget {
  final String title;
  const _ComingSoon({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          tr('Próximamente · 준비 중'),
          style: TextStyle(color: AppColors.tintaLight, letterSpacing: 2),
        ),
      ),
    );
  }
}
