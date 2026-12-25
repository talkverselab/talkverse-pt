#!/usr/bin/env python3
"""부록 「여행 포르투갈어」 — 포르투갈 여행에 꼭 쓰는 낱말 200개(유럽 포르투갈어, Claude 가 씀 2026-12-03). 20낱말 × 10묶음.
  python3 tools/travel_words_pt.py   → assets/data/wordsets/travel_pt.json
명사는 관사를 붙여 성(o 남성 · a 여성)이 보이게 쓴다. 그림 찾기 낱말(w) = 관사를 뗀 것(앱 ArtService.urlFor) — 그림이 없으면 이모지(ic).
독음은 tools/rd_pt.py 규칙(RD_FIX 는 규칙이 틀리는 것만). 브라질 말(trem·ônibus·café da manhã·banheiro·celular)이 아니라 포르투갈 말(comboio·autocarro·pequeno-almoço·casa de banho·telemóvel)."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
from rd_pt import rd  # noqa: E402

UNITS = [
    ('airport', '공항·비행기', '✈️', [
        ('o aeroporto', '공항', '🛫'), ('o avião', '비행기', '✈️'), ('o voo', '항공편', '🛬'), ('o passaporte', '여권', '🛂'),
        ('o bilhete', '표 · 티켓', '🎫'), ('a mala', '여행 가방', '🧳'), ('a bagagem', '짐 · 수하물', '💼'), ('a mochila', '배낭', '🎒'),
        ('a partida', '출발', '🛫'), ('a chegada', '도착', '🛬'), ('a porta de embarque', '탑승구', '🚪'), ('o cartão de embarque', '탑승권', '🎟️'),
        ('a alfândega', '세관', '🛃'), ('o lugar', '자리 · 좌석', '💺'), ('a janela', '창문 · 창가', '🪟'), ('o corredor', '통로 · 복도', '🚶'),
        ('o atraso', '지연 · 늦어짐', '⏰'), ('a saída', '출구', '🚪'), ('a casa de banho', '화장실', '🚻'), ('o carrinho', '카트', '🛒'),
    ]),
    ('transport', '교통', '🚇', [
        ('o metro', '지하철', '🚇'), ('o comboio', '기차', '🚆'), ('o autocarro', '버스', '🚌'), ('o elétrico', '트램 (노면 전차)', '🚋'),
        ('o táxi', '택시', '🚕'), ('a paragem', '정류장', '🚏'), ('a estação', '역', '🚉'), ('a linha', '노선', '🛤️'),
        ('o horário', '시간표', '🗓️'), ('o cartão', '카드 (교통카드)', '💳'), ('ida e volta', '왕복', '🔁'), ('só ida', '편도', '➡️'),
        ('o barco', '배 (작은 배)', '⛴️'), ('o carro', '자동차', '🚗'), ('alugar', '빌리다', '🔑'), ('a bicicleta', '자전거', '🚲'),
        ('a portagem', '통행료', '🛣️'), ('a gasolina', '휘발유', '⛽'), ('o estacionamento', '주차장', '🅿️'), ('o mapa', '지도', '🗺️'),
    ]),
    ('directions', '길 찾기', '🧭', [
        ('a rua', '거리 · 길', '🛣️'), ('a avenida', '큰길 · 대로', '🏙️'), ('a praça', '광장', '⛲'), ('o largo', '작은 광장', '🏘️'),
        ('a esquina', '모퉁이', '↩️'), ('à direita', '오른쪽으로', '➡️'), ('à esquerda', '왼쪽으로', '⬅️'), ('em frente', '앞으로 · 똑바로', '⬆️'),
        ('perto', '가까이', '📍'), ('longe', '멀리', '🔭'), ('aqui', '여기', '👇'), ('ali', '저기', '👉'),
        ('o semáforo', '신호등', '🚦'), ('a passadeira', '횡단보도', '🚸'), ('a ponte', '다리 (건너는)', '🌉'), ('o miradouro', '전망대', '🏞️'),
        ('o centro', '시내 · 중심가', '🏙️'), ('o bairro', '동네', '🏘️'), ('a morada', '주소', '📮'), ('virar', '돌다 (방향을 꺾다)', '↪️'),
    ]),
    ('hotel', '숙소', '🏨', [
        ('o hotel', '호텔', '🏨'), ('o alojamento', '숙소', '🏠'), ('a reserva', '예약', '📋'), ('o quarto', '방 · 객실', '🛏️'),
        ('a chave', '열쇠', '🔑'), ('a cama', '침대', '🛌'), ('o duche', '샤워', '🚿'), ('a toalha', '수건', '🛁'),
        ('o pequeno-almoço', '아침 식사', '🥐'), ('a receção', '프런트', '🛎️'), ('o elevador', '엘리베이터', '🛗'), ('o andar', '층', '🏢'),
        ('o ar condicionado', '에어컨', '❄️'), ('o wi-fi', '와이파이', '📶'), ('a palavra-passe', '비밀번호', '🔒'), ('a limpeza', '청소', '🧹'),
        ('a almofada', '베개', '💤'), ('o secador', '헤어드라이어', '💨'), ('a tomada', '콘센트', '🔌'), ('o cofre', '금고', '🔐'),
    ]),
    ('cafe', '카페·빵집', '☕', [
        ('o café', '커피 (에스프레소)', '☕'), ('a bica', '에스프레소 (리스본 말)', '☕'), ('o galão', '우유를 많이 넣은 커피', '🥛'), ('a meia de leite', '카페라테', '☕'),
        ('o chá', '차', '🍵'), ('a água', '물', '💧'), ('a água com gás', '탄산수', '🫧'), ('o sumo', '주스', '🧃'),
        ('a cerveja', '맥주', '🍺'), ('o vinho', '와인', '🍷'), ('o pastel de nata', '에그타르트', '🥧'), ('a torrada', '토스트', '🍞'),
        ('o pão', '빵', '🥖'), ('a sandes', '샌드위치', '🥪'), ('o croissant', '크루아상', '🥐'), ('o açúcar', '설탕', '🍬'),
        ('o leite', '우유', '🥛'), ('a pastelaria', '빵집 · 제과점', '🧁'), ('a esplanada', '야외 테이블', '⛱️'), ('o copo', '잔 · 컵', '🥤'),
    ]),
    ('restaurant', '식당', '🍽️', [
        ('o restaurante', '식당', '🍽️'), ('a mesa', '테이블', '🪑'), ('a ementa', '메뉴판', '📜'), ('o prato do dia', '오늘의 요리', '🍛'),
        ('a conta', '계산서', '🧾'), ('a gorjeta', '팁', '💶'), ('o empregado', '종업원', '🙋'), ('a sopa', '수프', '🥣'),
        ('o peixe', '생선', '🐟'), ('a carne', '고기', '🥩'), ('o frango', '닭고기', '🍗'), ('o arroz', '밥 · 쌀', '🍚'),
        ('a salada', '샐러드', '🥗'), ('a sobremesa', '디저트', '🍮'), ('o bacalhau', '대구 (바칼랴우)', '🐟'), ('as sardinhas', '정어리', '🐠'),
        ('o polvo', '문어', '🐙'), ('o marisco', '해산물', '🦐'), ('o garfo', '포크', '🍴'), ('a faca', '칼', '🔪'),
    ]),
    ('shopping', '쇼핑·돈', '🛍️', [
        ('a loja', '가게', '🏪'), ('o supermercado', '슈퍼마켓', '🛒'), ('o mercado', '시장', '🧺'), ('o preço', '가격', '🏷️'),
        ('caro', '비싼', '💸'), ('barato', '싼', '🪙'), ('o dinheiro', '돈', '💵'), ('o euro', '유로', '💶'),
        ('o cêntimo', '센트', '🪙'), ('o multibanco', '현금인출기 (ATM)', '🏧'), ('o cartão de crédito', '신용카드', '💳'), ('o troco', '거스름돈', '🪙'),
        ('o saco', '봉투 · 봉지', '🛍️'), ('o recibo', '영수증', '🧾'), ('o tamanho', '크기 · 사이즈', '📏'), ('experimentar', '입어 보다 · 해 보다', '👗'),
        ('os saldos', '세일', '🏷️'), ('a lembrança', '기념품', '🎁'), ('aberto', '열린 (영업 중)', '🟢'), ('fechado', '닫힌 (영업 끝)', '🔴'),
    ]),
    ('sights', '관광·바다', '🏖️', [
        ('a praia', '해변', '🏖️'), ('o mar', '바다', '🌊'), ('o rio', '강', '🏞️'), ('o castelo', '성', '🏰'),
        ('a igreja', '성당 · 교회', '⛪'), ('o museu', '박물관', '🏛️'), ('a entrada', '입구 · 입장', '🎟️'), ('a visita guiada', '가이드 투어', '🚶'),
        ('o posto de turismo', '관광 안내소', 'ℹ️'), ('a fotografia', '사진', '📸'), ('o azulejo', '아줄레주 (장식 타일)', '🟦'), ('o fado', '파두 (포르투갈 노래)', '🎶'),
        ('o sol', '해 · 햇볕', '☀️'), ('o protetor solar', '선크림', '🧴'), ('o chapéu', '모자', '👒'), ('os óculos de sol', '선글라스', '🕶️'),
        ('a piscina', '수영장', '🏊'), ('o jardim', '공원 · 정원', '🌳'), ('a vista', '경치', '🌅'), ('o pôr do sol', '해 질 녘', '🌇'),
    ]),
    ('time', '시간·날씨', '🕒', [
        ('hoje', '오늘', '📅'), ('amanhã', '내일', '🌅'), ('ontem', '어제', '🗓️'), ('agora', '지금', '⏱️'),
        ('a manhã', '아침 · 오전', '🌄'), ('a tarde', '오후', '🌤️'), ('a noite', '밤 · 저녁', '🌙'), ('o dia', '날 · 낮', '🌞'),
        ('a semana', '주 · 일주일', '📆'), ('o fim de semana', '주말', '🎉'), ('a hora', '시 · 시간', '🕐'), ('o minuto', '분', '⏲️'),
        ('cedo', '일찍', '🐓'), ('o relógio', '시계', '⌚'), ('o tempo', '날씨 · 시간', '🌦️'), ('a chuva', '비', '🌧️'),
        ('o calor', '더위', '🥵'), ('o frio', '추위', '🥶'), ('o vento', '바람', '🌬️'), ('o guarda-chuva', '우산', '☂️'),
    ]),
    ('help', '건강·도움', '🆘', [
        ('a farmácia', '약국', '💊'), ('o hospital', '병원', '🏥'), ('o médico', '의사', '🩺'), ('a dor', '아픔 · 통증', '🤕'),
        ('o medicamento', '약 (먹는)', '💊'), ('a febre', '열', '🤒'), ('a dor de cabeça', '두통', '🤕'), ('a alergia', '알레르기', '🤧'),
        ('o seguro', '보험', '📄'), ('a polícia', '경찰', '👮'), ('a embaixada', '대사관', '🏢'), ('a ajuda', '도움', '🙏'),
        ('Socorro!', '살려 주세요!', '🆘'), ('perdido', '길을 잃은', '❓'), ('roubado', '도둑맞은', '🦹'), ('o telemóvel', '휴대폰', '📱'),
        ('o carregador', '충전기', '🔌'), ('a bateria', '배터리', '🔋'), ('a urgência', '응급실', '🚑'), ('o número', '번호', '🔢'),
    ]),
]
RD_FIX = {'o wi-fi': '우 와이파이', 'o croissant': '우 크루아쌍', 'a ementa': '아 이멘따'}

art = re.compile(r'^(o|a|os|as) ')
units, seen = [], set()
for uid, title, emoji, words in UNITS:
    assert len(words) == 20, (uid, len(words))
    out = []
    for tl, ko, ic in words:
        assert tl not in seen, tl
        seen.add(tl)
        out.append({'tl': tl, 'w': art.sub('', tl).strip('!').lower(), 'ko': ko, 'rd': RD_FIX.get(tl) or rd(tl), 'ic': ic})
    units.append({'id': uid, 'title': title, 'emoji': emoji, 'words': out})
dst = ROOT / 'assets/data/wordsets/travel_pt.json'
dst.parent.mkdir(exist_ok=True)
meta = '여행 포르투갈어 — 포르투갈 여행에 꼭 쓰는 낱말(유럽 포르투갈어). Claude 가 씀 2026-12-03. 20낱말 × 10묶음. 독음은 규칙으로 만든 것.'
json.dump({'_meta': meta, 'written_by': 'c', 'units': units}, open(dst, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(f'{sum(len(u["words"]) for u in units)}낱말 · {len(units)}묶음 → {dst.relative_to(ROOT)}')
for u in units[:2]:
    print(' ', ' / '.join(f'{w["tl"]}={w["rd"]}' for w in u['words'][:8]))
