# Design — Jogo de comando paraquedista — "Atrás das Linhas Inimigas"

Data: 2026-12-07

## 1. Intenção e o porquê

O usuário jogou muito o Airborne Ranger (MicroProse, 1987) na infância e quer
**reviver aquela experiência**: a mesma jogabilidade e a mesma dificuldade, com
gráficos atualizados, rodando como executável offline no Windows.

**Limite combinado:** não recriamos o Airborne Ranger em si (nome, missões,
mapas, personagens, arte, música ou visual originais). Construímos um **jogo
original do mesmo gênero e com a mesma mecânica**. Todo o conteúdo (missões,
mapas, nomes, arte, sons) é novo ou vem de pacotes livres (CC0).

O sucesso é o usuário jogar e sentir que é "aquele tipo de jogo": tenso,
difícil, com recursos escassos e corrida contra o tempo.

## 2. Objetivos, não-objetivos e anti-objetivos

**Objetivos**
- Ciclo completo: carreira → briefing → planejamento (equipamento e cápsulas)
  → salto → missão → extração → resultado e promoção.
- Jogabilidade e dificuldade fiéis ao gênero clássico, com seletor de dificuldade.
- Pixel art em alta definição, com luz, sombra, partículas, fumaça e explosões modernas.
- Executável Windows (.exe) que roda offline, sem instalação extra.

**Não-objetivos**
- Multiplayer, recursos online, conquistas, lojas.
- Versões para Mac, Linux, celular ou console (o Godot permite exportar depois).
- Editor de fases para o jogador.

**Anti-objetivos** (é fracasso mesmo que funcione)
- Copiar nomes, mapas, missões, arte ou músicas do Airborne Ranger.
- Virar um "shooter moderno" fácil: mira automática, vida regenerando,
  munição farta, checkpoints no meio da missão.

## 3. Restrições

- Motor: **Godot 4** (versão estável mais recente, GDScript).
- Plataforma de entrega: Windows 10/11, offline.
- Arte e som: pacotes **CC0** como base. O que faltar é feito por código ou à mão
  no mesmo estilo. Toda licença fica registrada em `CREDITOS.md`.
- Todos os arquivos ficam dentro do repositório. Arquivos temporários vão na pasta
  `Temporarios/`.
- Godot e git não estão instalados na máquina. O builder baixa o Godot 4
  portátil (editor e templates de exportação) para `ferramentas/`, uma pasta fora
  do controle de versão.
- Idioma do jogo: português do Brasil. Os textos ficam centralizados para
  permitir tradução no futuro.

## 4. Abordagens consideradas

| Abordagem | Prós | Contras | Decisão |
|---|---|---|---|
| **Godot 4** | Ótimo para 2D e pixel art; luz 2D, partículas e suporte a controle nativos; .exe leve (~60–100 MB) | Para editar o jogo, o usuário precisa do editor Godot (gratuito) | **Escolhida** |
| Phaser (web) + Electron | Fácil de testar no navegador | .exe pesado (150 MB+); efeitos de luz trabalhosos | Descartada |
| Python + pygame | Código simples | Efeitos visuais fracos; empacotamento em .exe frágil | Descartada |

**Arte:** a opção escolhida é usar pacotes CC0 como base e adaptá-los. Arte
gerada por código cobre o que faltar. Também consideramos "só arte por código"
(qualidade baixa) e "arte provisória para um artista substituir depois" (depende
de terceiros).

## 5. Decisões do usuário

1. **Jogabilidade e dificuldade fiéis** ao clássico do gênero.
2. **Seletor de dificuldade.**
3. **Controles:** o modo **clássico** é o padrão: 8 direções, e o tiro sai
   para onde o soldado está virado, no teclado ou no controle. O modo
   **moderno** (WASD + mira com mouse) fica disponível nas opções.
4. **Visual:** pixel art em alta definição.
5. **Motor:** Godot 4.
6. **Arte:** pacotes CC0 como base, com complemento feito por código.

## 6. O jogo (propostas minhas, aceitas no fluxo da conversa)

### 6.1 Estrutura
- **Carreira:** o jogador cria um soldado com nome e começa como recruta. Cada
  missão cumprida dá pontos, patente e medalhas. Se o soldado morre ou fica
  desaparecido em ação, a carreira termina e o soldado vai para o "memorial"
  (ver 6.9). Há várias carreiras salvas.
- **Treinamento:** um campo de treino sem tempo nem inimigos letais, para
  aprender os controles.
- **Campanha:** 12 missões originais em 3 cenários (4 por cenário):
  - **Deserto:** areia, dunas, ruínas, oásis, base de radar.
  - **Ártico:** neve, gelo, pinheiros, estação de pesquisa, pista de pouso.
  - **Floresta temperada:** mata, rio, pontes, vilarejo, depósito de combustível.
- **Tipos de objetivo:** destruir alvo (com explosivo de tempo), resgatar
  prisioneiros (que seguem o jogador até a extração), recuperar documentos,
  fotografar instalação, sabotar ponte ou depósito.
- Missões e mapas são feitos à mão (cenas Godot com TileMap). Não há geração
  procedural.

### 6.2 Fase de planejamento (antes do salto)
- Tela de briefing com mapa da área, objetivo, ponto de extração e tempo limite.
- **Equipamento:** o soldado leva uma carga inicial limitada.
- **Cápsulas de suprimento:** 3 cápsulas. O jogador escolhe o conteúdo de cada
  uma e marca no mapa onde serão lançadas. Durante a missão, pegar uma cápsula
  reabastece o soldado.

### 6.3 Missão (visão de cima, mapa maior que a tela, câmera segue o jogador)
- **Entrada:** salto de paraquedas sobre o mapa. O jogador escolhe onde cair
  (com um pouco de deriva).
- **Posturas:**
  - **Correr:** rápido e muito visível.
  - **Andar:** velocidade normal.
  - **Rastejar:** lento e pouco visível; passa sob a linha de tiro.
- **Cobertura:** trincheiras protegem o jogador rastejando; arbustos escondem;
  edifícios e rochas bloqueiam a visão.
- **Armas e itens** (nomes genéricos):
  - Fuzil automático (munição limitada)
  - Granada de mão (arremessada à distância, com arco)
  - Explosivo de tempo (plantar e fugir; destrói objetivos)
  - Lança-foguetes portátil (contra bunkers e veículos)
  - Faca (silenciosa, corpo a corpo)
  - Kit médico (cura um ferimento)
- **Inimigos e obstáculos:**
  - Sentinelas paradas e patrulhas com cone de visão e ronda
  - Ninhos de metralhadora e bunkers (só caem com explosivos)
  - Torres de vigia
  - Campos minados e arame farpado (atrasa e faz barulho)
  - Veículos de patrulha (nas missões mais avançadas)
  - Alarme: tiros e explosões atraem inimigos próximos
- **Ferimentos:** o primeiro tiro fere (o soldado fica mais lento e o ferimento
  aparece no HUD). Um novo tiro com o soldado já ferido mata. O kit médico cura
  um ferimento.
- **Tempo:** cronômetro regressivo. O objetivo precisa ser cumprido antes de
  chegar à extração. Se o tempo acaba, o helicóptero vai embora e o soldado fica
  "desaparecido em ação".
- **HUD:** tempo, munição e granadas, explosivos, foguetes, kits médicos,
  ferimentos, postura e uma bússola apontando para o objetivo ou a extração.
- **Pausa** com mapa da missão e opção de abortar (abortar conta como falha).
- Não há save no meio da missão.

### 6.4 Dificuldade (selecionada por carreira)
| Parâmetro | Recruta | Soldado | Veterano (≈ clássico) |
|---|---|---|---|
| Tempo limite | +50% | +20% | base |
| Alcance de visão inimigo | −30% | −15% | base |
| Precisão/tempo de reação inimigo | baixa | média | alta |
| Ferimentos até a morte | 3 | 2 | 2 |
| Munição inicial | +50% | +20% | base |

Os valores são iniciais e serão ajustados em teste de jogo. O Veterano é a
referência de dificuldade "do jeito que era".

### 6.5 Controles
- **Clássico (padrão):** setas ou analógico movem em 8 direções. Fogo atira
  para onde o soldado está virado. Uma tecla alterna a postura e outras
  selecionam o item. Granada e foguete são lançados na direção em que o soldado
  está virado, a uma distância fixa (ou carregando a força).
- **Moderno (opção):** WASD move e o mouse mira e atira.
- Os controles são remapeáveis e há suporte a controle (XInput) nos dois modos.

### 6.6 Telas
Título → Carreiras (criar, carregar, memorial) → Seleção de cenário e missão →
Briefing/Planejamento → Missão → Resultado (pontos, promoção, medalhas). Há
também Opções (vídeo, áudio, controles, modo de controle) e Créditos (licenças
CC0).

### 6.7 Visual e áudio
- Resolução base em pixel art (ex.: 640×360) escalada para tela cheia sem
  borrar (escala inteira), com luz 2D (dia, entardecer e noite em algumas
  missões), sombras, partículas de fumaça, poeira, neve e explosões.
- Efeitos sonoros e músicas CC0. A música fica tensa durante a missão e muda
  quando o alarme dispara.

### 6.8 Saves
Carreiras e opções ficam salvas em arquivo local (`user://` do Godot). A
carreira é gravada apenas entre missões.

### 6.9 Resultado da missão e carreira (decisão do usuário)
A regra é a mesma em todas as dificuldades.

| Resultado | Carreira |
|---|---|
| Objetivo cumprido + extração a tempo | Sucesso: pontos, possível promoção e medalhas |
| Extração a tempo **sem** cumprir o objetivo | Falha: sem pontos, a carreira continua |
| Abortar a missão (menu de pausa) | Falha: igual à linha acima |
| Tempo esgotado ("desaparecido em ação") | **A carreira termina** (memorial) |
| Morte | **A carreira termina** (memorial) |

A captura **não existe** como mecânica. A extração está sempre disponível;
cumprir o objetivo é o que define o sucesso.

### 6.10 Liberação e repetição de missões (minha decisão)
- Os 3 cenários ficam disponíveis desde o início. Dentro de cada cenário, as 4
  missões abrem em sequência: a missão N+1 abre quando a N é cumprida.
- A dificuldade cresce dentro de cada cenário. Veículos e defesas mais pesadas
  aparecem nas missões 3 e 4 de cada cenário.
- Missões que falharam podem ser tentadas de novo. Missões já cumpridas também
  podem ser repetidas, mas dão metade dos pontos. Cada nova missão é um novo
  risco à carreira.
- A patente sobe pelo total de pontos. As medalhas vêm de feitos (ex.: missão
  sem ser ferido, missão sem alarme, cenário completo).

### 6.11 Referência de jogabilidade e testes com o usuário (minha decisão)
- A mecânica pode seguir o que se conhece do clássico do gênero (ritmo, pouca
  munição, ferimentos, posturas). Nenhum conteúdo pode ser copiado.
- **Ponto de parada obrigatório:** depois da primeira missão completa e
  jogável (treino + 1 missão do deserto + carreira + .exe), o build é entregue
  ao usuário. Ele joga e avalia a sensação e a dificuldade no Veterano antes de
  o resto ser construído. Os números da tabela 6.4 são ajustados com base nesse
  retorno.

### 6.12 Arte dos personagens (minha decisão)
- Os soldados (jogador e inimigos) provavelmente não virão prontos de pacotes
  CC0. Serão feitos por código ou à mão, em pixel art, num estilo coerente com
  os pacotes escolhidos para cenário e efeitos.
- Para caber no escopo: 8 direções, das quais 5 são desenhadas e 3 são
  espelhadas. Estados mínimos: parado, andando, correndo, rastejando, atirando,
  ferido (variação de cor e animação mais lenta) e morto. O paraquedas é um
  sprite separado.
- O padrão de qualidade é ficar legível e coerente, não comercial. A arte pode
  ser trocada depois sem mudar o código (sprites isolados por personagem).

### 6.13 Controle de versão (minha decisão)
- O git portátil é baixado para `ferramentas/` caso não esteja instalado. O
  repositório é iniciado na pasta do projeto, com commits por etapa.
- O `.gitignore` deixa de fora `ferramentas/`, `Temporarios/`, `build/`,
  `.godot/` e `.superpowers/`.

## 7. Entrega
- Projeto Godot no repositório + `.exe` exportado para Windows (com o `.pck`
  embutido), em `build/windows/`.
- Um `LEIA-ME.md` explicando como jogar e como abrir o projeto no Godot.

## 8. Fica a cargo do builder
- Escolha dos pacotes CC0 específicos (mantendo coerência de estilo e paleta).
- Arquitetura interna (cenas, autoloads, máquina de estados da IA, etc.).
- O desenho de cada um dos 12 mapas, a ordem e o balanceamento das missões.
- Testes automatizados para a lógica (carreira, dificuldade, ferimentos, tempo,
  inventário), usando GUT ou gdUnit4.
- Ordem de construção. Sugestão: começar com uma missão vertical completa
  jogável e depois expandir.

## 9. Retorno do Marco 1 (teste do usuário, 2026-12-07)

1. **Perspectiva:** a visão não deve ser de cima ("top-down" puro). O usuário lembra de uma câmera **inclinada (3/4)**: o chão visto de cima em ângulo, e paredes, bunkers, tocos e soldados mostrando a face da frente e a altura. Marco 2: redesenhar terreno, objetos e soldados em 3/4, com arte original (sem copiar telas de referência), ordenação por profundidade (quem está mais abaixo na tela fica na frente) e colisão na base dos objetos.
2. **Mapa em F2:** uma tecla dedicada (F2) abre o mapa da área com a posição do soldado. Proposta: o jogo pausa enquanto o mapa está aberto e F2 (ou Esc) fecha. Hoje o mapa fica dentro do menu de pausa (Tab/Esc); passa a ter a própria tecla.
3. **Tempo:** ok.
4. **Controles clássicos:** bons, mantidos.
5. **Rastejar:** confirmado — fora da trincheira a bala acerta; só dentro da trincheira o soldado rastejando fica imune. Regra atual mantida.
6. **Dificuldade (visão, pontaria, ferimentos):** ainda sem avaliação — o teste foi só no Campo de Treinamento (guarda parado, inofensivo). Falta jogar a Operação Vento Seco.
7. **Reviver:** o usuário não quer criar um soldado novo a cada morte. Implementado já no Marco 1: após morte ou tempo esgotado, a tela de resultado oferece "Reviver e tentar de novo" (mesmo soldado, pontos e medalhas mantidos, volta ao briefing da mesma missão) ou "Encerrar carreira" (memorial). O memorial também tem "Reviver". A carreira guarda quantas vezes o soldado foi revivido. Isso substitui a regra "morte/MIA encerra a carreira" da seção 6.
8. **Ferimentos:** o usuário pediu 3 tiros para morrer no Veterano. Tabela nova: Recruta 4, Soldado 3, Veterano 3 (Soldado subiu de 2 para 3 para não ficar mais difícil que o Veterano). Substitui "hits 3/2/2" da tabela de dificuldade.
9. **Minas:** o usuário explodiu duas vezes perto de arbustos (um arbusto cobria uma mina; depois, um arbusto na borda do campo minado atraiu-o para as minas invisíveis). Escolha do usuário: minas mais visíveis — a até 48 px aparecem em parte andando (alfa 0,6) e por inteiro rastejando; mais longe, quase invisíveis. Arbusto e mina mantêm 24 px de distância no montador.

## 10. Segundo teste do usuário (2026-12-08)

1. **Tempo, jogabilidade e minas:** aprovados. As minas visíveis de perto resolveram o problema da seção 9.
2. **HUD:** o item marcado para uso era difícil de ver (só entre colchetes). O usuário pediu negrito e vermelho; negrito falso borra a fonte pixel de 1 px, então o item marcado ganhou uma etiqueta vermelha atrás do texto. Aprovado.
3. **Mapa em F2:** feito e aprovado (item 2 da seção 9). F2 (Back no controle) abre o mapa em tela cheia e pausa; F2 ou Esc fecha. Esc abre a pausa, que mantém o mapa pequeno. Tab deixou de abrir o mapa.
4. **Dificuldade no Veterano:** continua sem avaliação dedicada.
