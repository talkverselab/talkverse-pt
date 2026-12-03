#!/usr/bin/env python3
"""절벽 단어의 분야(순위 → 분야 키)를 만든다(2026-12-03, vi 458595c 이식 — 「단계 안에서 분야별 20낱말 안팎 묶음」).
  python3 tools/cliff_domains_pt.py   → data/freq/cliff_domains_pt.json(원본 표, 사람이 고칠 곳은 아래 D)
그다음 tools/build_cliff_app_pt.py 가 assets/data/cliff/domains_pt.json(앱이 읽는 압축본)으로 옮긴다.

정하는 법: 아래 D(분야 → 낱말 목록, 사람이 직접 고른 것)가 먼저, 없으면 품사로 기본값
  (관사·전치사·대명사·접속사·조동사·감탄사·부사 → 뼈대 말, 수사 → 시간·수, 동사 → 동작, 형용사 → 모양·상태, 명사 → 그 밖의 말).
분야 키는 베트남어앱과 같다(앱 word_freq_screen.dart 의 kDomains)."""
import csv, json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
POP_END = 2063  # L4 끝(확정 2026-12-03)

D = {
    'glue': '''ó ok olá adeus obrigado favor desculpar perdão parabéns tchau bora rogai caramba hein eis baza pá
        preciso quê porquê sequer acaso graça cuidado licença calma calar demais menos próprio mesmo único junto pronto
        igual tal cada qualquer vários várias ambos certo claro contigo connosco convosco consigo comigo deixe lamento
        vossemecê dona senhor senhoria excelência majestade alteza bem-vindo devido for estiver puder quiser vier disser fizer tiver
        der fosses sois estais deves   quer precisa    perceber   há-de hei-de farei
        vão era feito visto posto entendido chamado no nos vos lhes cujo delas deles dela dele si convém valha'''.split(),
    'people': ''' pessoa gente homem mulher pai mãe filho filha irmão amigo amiga marido família criança menina menino rapaz
        rapariga miúdo puto gajo gaja tio tia avô avó neto sobrinho primo prima mano mana papá mamã paizinho mãezinha esposo esposa
        namorado noivo noiva casal amante vizinho colega companheiro bebé jovem velho cavalheiro dama senhor dona
        querido amado sogro cunhado madrinha viúva idiota imbecil palerma estúpido parvo tolo tonto burro besta
        nome idade malta grupo estrangeiro americano brasileiro suíço alemão chinês italiano russo europeu judeu tuga
        indivíduo figura personagem criatura cidadão português francês inglês espanhol basco latim
        porteira empregado bruxa mestre convidado dono palhaço cavaleiro caçador herdeiro campeão fada vidente pastor líder marinheiro monstro fantasma virgem humano gay mentiroso humanidade'''.split(),
    'time': '''dia ano noite tempo hora vez semana mês minuto momento instante manhã tarde madrugada meia-noite meio-dia
        hoje ontem amanhã agora logo cedo depois antes já ainda sempre nunca jamais enquanto durante desde após até
        futuro passado século época era data domingo sábado quinta verão inverno primavera natal aniversário férias fim-de-semana
        início começo fim final último primeiro primeira segundo terceiro próximo seguinte breve longo curto
        número milhão milhar centena metade par zero km quilo metro dólar euro tostão
        depressa rápido rapidamente devagar atrasado atrasar demorar durar repente imediatamente finalmente afinal novamente
        abril agosto eternidade eterno infância juventude geração turno pausa
        velocidade aumento máximo ocasião oportunidade limite'''.split(),
    'talk': '''dizer falar contar perguntar responder explicar chamar ligar telefonar conversar escrever ler ouvir escutar
        palavra pergunta resposta conversa história conto notícia carta mensagem fala voz língua letra frase termo assunto tema
        questão ideia razão causa verdade mentira segredo piada disparate rumor sentido significado explicação opinião conselho
        pensar saber achar conhecer entender compreender perceber lembrar esquecer recordar imaginar acreditar crer julgar supor
        duvidar decidir escolher considerar adivinhar reconhecer reparar notar aperceber concordar convencer prometer jurar
        mentir confessar negar admitir avisar informar anunciar comunicar referir afirmar declarar propor insistir queixar
        gritar repetir traduzir apresentar mostrar ensinar aprender estudar significar desconhecer interrogar implorar
        pensamento memória certeza dúvida promessa aviso queixa grito discurso argumento conclusão teoria juízo
        recado frase lição nota informação entrevista declaração testemunho conhecimento confusão engano
        achas acha lembras percebes discutir decisão contacto motivo hipótese novidade escolha pergunte detalhe pormenor intenção convite recordação lembrança treta mistério lenda impressão título artigo página série reportagem crítico'''.split(),
    'feel': '''amor medo vontade desejo prazer pena sorte azar saudade vergonha alegria felicidade tristeza raiva ódio
        ciúme paixão esperança coragem confiança respeito orgulho paciência piedade sofrimento dor sonho pesadelo
        sentimento sensação emoção humor susto horror nojo desespero desgosto solidão carinho bondade amizade alma espírito mente
        gostar amar adorar odiar detestar preferir querer desejar esperar sentir sofrer chorar rir sorrir sonhar temer
        preocupar assustar incomodar chatear aborrecer enervar zangar divertir apaixonar arrepender perdoar agradecer
        confiar importar interessar agradar apetecer engraçar fartar aliviar acalmar magoar gozar
        feliz triste contente alegre calmo tranquilo louco doido maluco nervoso preocupado zangado chateado farto farta
        apaixonado cansado aborrecido chato divertido engraçado interessado curioso orgulhoso satisfeito descansado
        simpático amável querido generoso cruel egoísta inocente fiel esperto inteligente génio estupidez loucura
        sorriso riso beijo beijinho abraço abraçar beijar namorar casar romântico romance intimidade íntimo
        surpresa surpreender curiosidade preocupação tensão ilusão fantasia imaginação talento vocação 
        gosto preocupes amo prefiro respeitar admirar perdoe fé brincadeira desgraça maldição miséria depressão sossego mania atitude sacrifício castigo aventura interesse pressa desgraçado coitado consciência'''.split(),
    'state': '''bom boa bons mau má más grande pequeno pequenino novo velho antigo bonito lindo belo feio giro fixe
        importante possível impossível difícil fácil simples complicado complexo estranho esquisito normal especial
        perfeito real verdadeiro falso sério certo errado melhor pior óptimo ótimo excelente maravilhoso fantástico
        incrível horrível terrível enorme imenso alto baixo forte fraco rico pobre cheio vazio livre preso sozinho sozinha
        vivo morto seguro perigoso quente frio escuro claro limpo sujo leve duro largo largo fino grosso gordo careca
        branco preto negro vermelho verde azul amarelo cor tamanho forma tipo maneira modo jeito estilo espécie género
        diferente igual parecido inteiro completo total pleno puro natural raro comum geral principal único
        rápido lento barato caro útil inútil necessário indispensável suficiente capaz disposto interessante
        ridículo absurdo lógico magnífico extraordinário genial super maravilha brilhante brilho beleza
        estado condição situação qualidade nível valor diferença circunstância posição'''.split(),
    'food': '''comer beber tomar jantar almoçar almoço pequeno-almoço comida bebida água café chá vinho cerveja leite pão
        carne peixe bacalhau sardinha ovo queijo bolo gelado sopa arroz sal tomate chocolate nata tarte bife vitela pastel
        cereja fruto champanhe garrafa copo prato faca fome sede sabor apetite delicioso fresco doce provar cozinhar
        restaurante bar receita alimentar tragar galinha porco cabra ovelha vaca carneiro massa óleo lata brinde'''.split(),
    'place': '''casa terra mundo país cidade aldeia vila rua estrada caminho lugar sítio local zona bairro centro praça
        avenida ponte parque jardim campo praia mar rio lago ilha montanha monte deserto vale costa norte sul leste
        esquerda esquerdo direção direcção lado frente cima fundo meio canto ponta distância espaço interior fronteira
        capital pátria hotel restaurante hospital escola igreja capela catedral convento cinema teatro biblioteca
        loja mercado banco escritório fábrica aeroporto estação prisão cela esquadra tribunal palácio castelo museu
        clube piscina farmácia clínica universidade faculdade colégio cemitério estúdio garagem
        viagem viajar passear passeio voltar regressar regresso chegar chegada partir partida sair entrar ir vir andar correr
        fugir fuga subir descer atravessar cruzar caminhar percorrer conduzir guiar voar voo aterrar
        carro comboio autocarro avião barco navio táxi metro mota bicicleta carrinha ambulância limusina
        mapa passaporte bilhete bagagem mala morada destino rumo perto longe aqui lá ali aí cá aonde onde via passagem
        entrada saída
        circo cabo muro fazenda herdade mina terreno base canal baixa ruína gabinete portaria correio'''.split(),
    'home': '''quarto sala cozinha porta janela parede chão telhado escada varanda cama sofá cadeira mesa elevador
        lar apartamento prédio jardim casa banho lavar limpar arrumar limpeza dormir acordar deitar sentar descansar
        adormecer sono vestir despir roupa vestido casaco camisa calça saia sapato chapéu cinto óculos
        espelho relógio chave luz lume vela fumo cigarro tabaco fumar morar viver
          despertar perfume aquecer acender apagar desligar'''.split(),
    'things': '''dinheiro livro papel carta telefone telemóvel computador televisão rádio vídeo fotografia foto
        imagem quadro pintura retrato filme jogo bola presente prenda caixa saco bolsa carteira bolso cartão
        documento lista mapa jornal revista disco piano guitarra máquina aparelho motor roda fio corda fita
        ouro prata ferro vidro diamante moeda cheque crédito dívida preço conta compra comprar vender venda pagar
        custar gastar poupar alugar emprestar trocar troca dono possuir propriedade fortuna riqueza luxo
        arma pistola espingarda espada bala bomba faca escudo coroa boneca cartão plástico material produto marca
        envelope sino lata objeto coisa ecrã holograma capa página título código dado
        gasolina caixão lixo porcaria energia vidro ferro material produto fita plástico corda sino telefone telemóvel futebol boxe'''.split(),
    'body': '''corpo cabeça mão pé olho olhos braço perna cara rosto face boca dente nariz orelha ouvido cabelo barba
        bigode pele osso sangue coração cérebro dedo peito ombro joelho pescoço garganta barriga ventre lábio seio mama
        veia palma rabo cu asa saúde doença doente dor febre ferido ferir remédio comprimido médico 
        respirar inspirar suar tremer grávido gravidez parto nascer morrer morte cadáver nu cego surdo físico
        cansar saudável curar tratamento paciente droga mijar magro gordo dói
        sexo lágrima toque cheiro veneno'''.split(),
    'work': '''trabalho trabalhar emprego profissão carreira negócio empresa companhia escritório patrão chefe colega
        cliente serviço reunião projecto projeto contrato equipa trabalhador empresário engenheiro técnico profissional
        médico professor aluno estudar escola aula curso exame teste prova estudo educação educar ensinar
        doutor doutora advogado juiz jornalista escritor autor artista pintor músico cantor actriz pianista poeta piloto
        sócio director dirigir organizar resolver solução plano problema objectivo resultado sucesso falhar falha
        esforço experiência capacidade        
        preparar preparado ocupado contratar despedir assinar assinatura relatório documento programa sistema
        investimento produção produzir  arte obra música canção cantiga concerto banda espectáculo dança
        dançar cantar tocar pintar filmar compor publicar gravar ciência tecnologia'''.split(),
    'nature': '''sol lua estrela céu ar terra água mar rio montanha árvore flor planta erva folha raiz madeira pedra
        fogo chuva neve vento nuvem onda calor frio  animal cão gato cavalo pássaro peixe rato ratazana lobo leão
        macaco porco vaca ovelha cabra galinha pato burro bicho natureza mato chover arder queimar
        terramoto seca cravo ambiente pó fumo sombra raio deserto lago ilha praia'''.split(),
    'society': '''deus diabo demónio anjo santo céu inferno paraíso igreja padre freira missa rezar oração pecado pecador
        religião religioso católico divino milagre alma salvação abençoar seminário seminarista rosário capela convento
        rei rainha príncipe princesa conde marquês nobre império reino república presidente ministro governo político
        partido lei direito justiça juiz tribunal julgamento crime criminoso assassino ladrão vítima polícia guarda prisão
        prender roubar matar assassinar morte guerra batalha combate luta lutar exército soldado militar tropa
        capitão general comandante batalhão revolução revolucionário ditadura fascista liberdade paz povo pátria nação
        nacional sociedade social cultura tradição  século  autoridade ordem regra moral honra glória
        vingança violência ataque atacar defender destruir ameaça ameaçar inimigo traidor herói escravo
        voto senador comissão junta embaixador administração escândalo notícia  público popular famoso fama
        investigação investigar inquérito arguido suspeito testemunha júri agente inspector missão operação
         caridade funeral luto túmulo cerimónia casamento
        segurança perigo risco crise resistência golpe tiro acidente desastre tragédia reputação autorização comando unidade câmara liga apoio socorro'''.split(),
    'action': '''vês'''.split(),
}

# 한 낱말이 여러 목록에 있으면 앞 목록이 아니라 여기 PREF 순서로 정한다(구체적인 분야 먼저).
PREF = ['food', 'body', 'home', 'nature', 'place', 'work', 'society', 'people', 'feel', 'talk', 'time', 'things', 'action', 'state', 'glue']

GLUE_POS = {'DET', 'ADP', 'PRON', 'CCONJ', 'SCONJ', 'AUX', 'INTJ', 'ADV', 'PART'}


def domain_of(word, pos):
    for k in PREF:
        if word in SETS[k]:
            return k
    if pos in GLUE_POS: return 'glue'
    if pos == 'NUM': return 'time'
    if pos == 'VERB': return 'action'
    if pos == 'ADJ': return 'state'
    return 'etc'  # 명사 기본값 — 분야가 뚜렷하지 않은 말(삶·부분·경우 같은 추상어)


SETS = {k: set(v) for k, v in D.items()}

if __name__ == '__main__':
    rows = list(csv.DictReader(open(ROOT / 'data/cliff/pt_PT_lemma_freq.csv', encoding='utf-8')))[:POP_END]
    doms = {str(i + 1): domain_of(r['word'], r['pos']) for i, r in enumerate(rows)}
    out = {'_meta': '절벽 단어의 분야(순위 → 분야 키, pt-PT 1~2,063위). 단계 안의 낱말을 분야별 묶음으로 보일 때 쓴다(2026-12-03). '
                    '만드는 곳 tools/cliff_domains_pt.py — 고칠 때는 그 안의 D 를 고치고 다시 돌린다.', 'domains': doms}
    dst = ROOT / 'data/freq/cliff_domains_pt.json'
    dst.write_text(json.dumps(out, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    from collections import Counter
    print(dst, Counter(doms.values()).most_common())
