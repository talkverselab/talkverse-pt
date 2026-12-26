/// 단어 목록·퀴즈에서 빼는 비속어(앱 등급 12+, 출시 심사 점검 11-23).
/// 빈도표(자막 기반)에 높은 순위로 들어 있는 욕설·성적 낱말 — 회화 대사에는 쓰지 않는다.
/// 한국어 뜻에 「(비속어)」 표시가 붙은 낱말도 함께 뺀다.
const Set<String> kOffensiveWords = {
  'foda', 'foda-se', 'fodase', 'foder', 'fodido', 'fodida', 'fodidos', 'fodidas', 'fode', 'fodes',
  'caralho', 'caralhos', 'puta', 'putas', 'porra', 'merda', 'merdas', 'cabrão', 'cabrões',
  'cona', 'conas', 'piça', 'pila', 'cu', 'sacana', 'paneleiro', 'broche', 'punheta', 'filho-da-puta',
  'mijar', 'bunda', // 몸을 가리키는 속된 말(uk 12-26)
  'imbecil', // 사람을 낮추는 욕(uk 12-26 넷째 회)
  // 취함(12+ 기준, uk 판정 12-08) — 비속어는 아니지만 화면에서 뺀다
  'bêbado', 'bêbada', 'bêbados', 'bêbadas', 'embriagado', 'embriagada',
};

bool isOffensiveWord(String word, [String ko = '']) =>
    kOffensiveWords.contains(word.trim().toLowerCase()) || ko.contains('비속어');
