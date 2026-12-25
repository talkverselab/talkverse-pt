/// 절벽 단어표에서 옛 철자 → 지금 철자(1990 철자 협정)로 바꾼 낱말(uk 12-26). tools/build_cliff_app_pt.py 의 RENAME 과 같게 둔다.
/// 그림 목록과 폰에 남은 틀린 낱말 기록은 옛 철자를 쓰므로 이 표로 이어 준다.
const Map<String, String> kWordRenames = {
  'óptimo': 'ótimo',
  'há-de': 'há de',
  'hei-de': 'hei de',
  'exactamente': 'exatamente',
  'acção': 'ação',
  'direcção': 'direção',
  'espectáculo': 'espetáculo',
  'director': 'diretor',
  'projecto': 'projeto',
  'acto': 'ato',
  'inspector': 'inspetor',
  'actriz': 'atriz',
  'directo': 'direto',
  'actividade': 'atividade',
  'objectivo': 'objetivo',
  'fim-de-semana': 'fim de semana',
};

String currentSpelling(String word) => kWordRenames[word] ?? word;
