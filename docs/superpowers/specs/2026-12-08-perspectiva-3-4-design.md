# Design — Perspectiva 3/4 (Marco 2)

Data: 2026-12-08. Origem: item 1 da seção 9 de
`2026-12-07-jogo-comando-paraquedista-design.md` (retorno do Marco 1).
Prévia aprovada pelo usuário: `Temporarios/previa_3q.gd` (descartável; gera
`Temporarios/previa_3q.png` e `_x2.png`).

## 1. Intenção e o porquê

Hoje tudo é visto exatamente de cima: rochas, paredes e sacos de areia são
quadrados chapados, e os soldados são "botões com capacete" de 16×16. O
usuário lembra dos clássicos do gênero com câmera **inclinada (3/4)**: o chão
visto de cima em ângulo, e as coisas mostrando a **frente e a altura**. O que
incomoda é a **falta de altura das coisas** (palavras do usuário). A mudança é
visual: o jogo, que o usuário já aprovou (tempo, controles, minas, HUD, mapa
F2), não pode mudar de comportamento.

## 2. Objetivos, não-objetivos e anti-objetivos

**Objetivos**
- Soldados (jogador e inimigos) de pé, vistos de frente, costas, lado e
  diagonais, com cerca de 1,3 tile (≈20 px) de altura, sombra no pé.
- Rocha, concreto, sacos de areia, bunker, ninho, torre, radar, arbusto,
  cápsula, arame, placa, alvo de treino e helicóptero com face frontal e
  altura, sombra projetada para a direita/baixo (luz de cima à esquerda).
- Trincheira mostrando a parede do fundo (fosso visto em ângulo).
- Ordenação por profundidade: quem tem a base mais abaixo na tela é desenhado
  na frente.
- Quem fica atrás de algo alto (parede, rocha, bunker, torre) aparece
  translúcido por cima dele, como na prévia.

**Não-objetivos**
- Não muda a área visível: mesma câmera, tela lógica 640×360, tile de 16 px.
- Não muda regra nenhuma: movimento, colisão, visão dos inimigos, balas,
  explosões, minas, tempo, dificuldade, mapas das fases.
- Não é isométrico (losangos). Não há altura real na física: tudo continua 2D
  no chão.
- Não faz as novas missões nem os cenários Ártico e Floresta (vêm depois, já
  desenhados em 3/4 seguindo este padrão).

**Anti-objetivos** (falharia mesmo funcionando)
- O jogador perder o próprio soldado de vista atrás de objetos altos.
- Colisão "no ar": bater na parte alta de uma parede em vez da base.
- Ficar menos legível que hoje (soldado inimigo e mina difíceis de ver).
- Copiar arte de jogos existentes. Tudo continua gerado por
  `tools/gerar_arte.gd` (original) ou CC0.

## 3. Restrições

- Godot 4.7.2, GDScript, `.exe` Windows offline; arte gerada por código em
  `tools/gerar_arte.gd` (rodar `dev/gerar_arte.ps1`), nunca PNG editado à mão.
- A suíte de testes atual (GUT) tem que continuar passando. Testes que dependem
  de tamanhos de sprite podem ser ajustados, mas os de regra não.
- Fases continuam montadas em código pelos mesmos helpers (`make_terrain`,
  `paint`, `add_enemy`, `add_tower`, `add_nest`, `add_bunker`, `add_bush`
  etc.); a assinatura dos helpers não muda, para não mexer em `levels/`.
- Camadas de física e grupos (CLAUDE.md) não mudam.

## 4. Abordagens consideradas

- **A) 3/4 sobre a grade atual — escolhida pelo usuário.** O chão continua
  desenhado de cima; objetos altos ganham face que sobe na tela; soldados de
  pé. Física, visão e balas usam só a base, como hoje. É trabalho de arte e de
  ordem de desenho; preserva tudo que foi aprovado.
- **B) Só o cenário em 3/4**, soldados de cima: mais barato, mas soldados
  achatados num cenário com altura destoam, e o usuário quer os soldados com
  altura. Descartada.
- **C) Isométrico (losangos):** não é a câmera que o usuário descreveu, muda a
  área visível e exige refazer coordenadas, movimento e fases. Descartada.

## 5. O que foi decidido com o usuário

- Abordagem A (acima).
- Manter a área visível de hoje.
- Estilo da prévia aprovado: proporções, altura dos soldados (~20 px) e dos
  objetos, sombras para a direita, trincheira com parede do fundo, e o efeito
  translúcido de quem está atrás de algo alto (na prévia, um guarda inimigo
  atrás da parede de concreto).

## 6. Como fica (o design)

### 6.1 Regra de ouro: a base é a verdade
Cada coisa tem uma **base** no chão (o que já existe hoje: a forma de colisão
do ator ou o tile sólido). A física, a visão, as balas, as explosões e o mapa
continuam usando só a base. A arte é desenhada **para cima** a partir da base:
o pé do soldado fica na posição do ator; a parte de baixo da face de uma parede
coincide com a borda de baixo do tile sólido.

### 6.2 Soldados
- Folha nova por soldado: sprites de pé ≈ 16 px de largura por 24 de altura
  (quadro), pé na base do quadro, origem no pé.
- Direções: S (frente), N (costas), L (lado), SE e NE (diagonais); O, SO e NO
  espelhadas, como hoje (`SoldierAnim.DIR_MAP` continua valendo).
- Estados de hoje mantidos: parado, andando, correndo (passo maior), rastejando
  (deitado, baixo, ~6 px de altura, como na prévia), atirando (clarão na boca
  da arma), morto (caído, com mancha). Ferido segue como hoje.
- Jogador verde com capacete; inimigo cáqui com boina vermelha (paletas atuais
  `JOGADOR`/`INIMIGO`).
- A tela de título (`src/ui/title.gd`) usa a folha nova.

### 6.3 Tiles sólidos (rocha, concreto, sacos de areia)
- Continuam ocupando 1 tile na física e na visão. Ganham desenho que sobe
  acima do tile: rocha ≈ 10–16 px, concreto ≈ 24–30 px (parede alta), sacos ≈
  10 px. Topo mais claro, face mais escura, sombra à direita.
- Tiles vizinhos do mesmo tipo devem emendar (parede contínua, não uma fila de
  blocos soltos); as pontas da fileira têm acabamento.
- Entram na ordenação por profundidade junto com os atores.

### 6.4 Objetos e posições inimigas
- **Bunker e ninho de metralhadora:** hoje giram o sprite para a direção do
  tiro; em 3/4 não podem girar. Passam a ter desenho por direção de tiro
  (no mínimo S, N, L com O espelhado), escolhido a partir do `facing`. O
  quadro "destruído" continua existindo para cada um.
- **Torre de vigia:** estrutura alta (pernas, plataforma, guarda-corpo); o
  guarda inimigo aparece de pé em cima da plataforma, desenhado à altura dela.
  O ponto do ator (física/visão) continua no chão, onde está hoje.
- **Radar (alvo da missão), cápsula, placa, alvo de treino, arame farpado,
  arbusto, helicóptero:** redesenhados em 3/4 com altura e sombra; mesmo
  tamanho de base. O arbusto continua escondendo quem está dentro (regra de
  hoje) e cobre o corpo do soldado agachado/rastejando nele.
- **Minas:** continuam rentes ao chão (sem altura); a marca de alerta atual
  continua visível acima delas.

### 6.5 Trincheira
Tile com fundo escuro, faixa mais clara no topo (parede do fundo à vista) e
borda clara embaixo. Soldado rastejando dentro dela aparece parcialmente
coberto pela borda da frente, se der para fazer sem perder a leitura.

**Retorno do usuário (2026-12-08):** a primeira versão "não parecia trincheira". Entre
três estilos mostrados numa prévia (A escorada com madeira, B igual + sacos de areia
no parapeito, C só terra), o usuário escolheu o **B**: vala mais funda e escura,
parede do fundo e laterais escoradas com tábuas, estrado de tábuas no fundo, terra
escavada amontoada em volta (fora da vala) e uma fileira de sacos de areia no
parapeito de cima. Tudo na camada "Bordas", montada pela vizinhança dos tiles.

### 6.6 Projéteis, efeitos e marcações
- Balas e foguetes continuam viajando na base (física igual). O desenho sai à
  altura da arma (~10 px acima da base) para parecer disparado do fuzil.
- Granada mantém o arco atual. Explosões, fumaça e faíscas ficam centradas
  pouco acima da base.
- Cone de visão inimigo, zona de extração e marcações de chão continuam no
  chão, abaixo de tudo.

### 6.7 Ordem de desenho e transparência
- Atores, objetos e tiles altos ficam num mesmo conjunto ordenado pelo Y da
  base. O chão (tiles planos, trincheira, estrada, grama) fica abaixo de tudo.
- **Translúcido atrás de algo alto:** quando a figura do jogador fica coberta
  por algo alto desenhado na frente, a figura dele aparece por cima com
  transparência (~45 %), como na prévia. Vale também para os soldados
  inimigos (como o guarda da prévia), para que o jogador não seja pego por
  quem não pode ver na tela. A regra de visão do inimigo não muda: parede
  opaca continua bloqueando a visão dele.

### 6.8 Grama e manchas de terreno
Na prévia a grama ainda é um quadrado chapado. Ela ganha borda irregular onde
encosta na areia, para não parecer um bloco.

## 7. Entrega e verificação

- `dev/gerar_arte.ps1` regera tudo; `dev/testes.ps1` passa.
- Capturas das fases reais (Campo de Treinamento e Operação Vento Seco) em
  `Temporarios/` para o usuário comparar com a prévia antes do commit final.
- Teste do usuário jogando a Vento Seco; o retorno entra neste documento.

### 6.9 Decisões menores (minhas, na revisão do documento)
- **Arbusto e transparência:** o jogador dentro de um arbusto também aparece
  translúcido por cima dele (você nunca perde o próprio soldado de vista); o
  esconderijo continua valendo para os inimigos, que é a regra que importa.
- **Direção do bunker e do ninho:** o `facing` é arredondado para o desenho
  mais próximo (S, N, L, O e as diagonais, se o builder fizer).
- **Paraquedas e helicóptero em voo** ficam acima de tudo, fora da ordenação
  por profundidade, como hoje.

## 8. Fica a cargo do builder

- Como montar a ordenação (ex.: `y_sort_enabled` num nó comum aos atores e aos
  tiles altos; tiles altos com `texture_origin`/`y_sort_origin` num
  `TileMapLayer` próprio, ou como sprites) e como fazer a transparência
  (silhueta extra com `z_index` alto, shader, etc.).
- Tamanhos exatos dos quadros, número de quadros de animação e o desenho de
  cada sprite, dentro do estilo da prévia.
- Quantas direções o bunker e o ninho têm além do mínimo.
- Ajustar `tests/` que dependam de região/tamanho de sprite.

## 9. Retorno do usuário (2026-12-08)

- Visual 3/4 aprovado jogando (Treino e Vento Seco), depois da troca da trincheira
  pelo estilo B (ver 6.5). Merge na `main` autorizado.
- Dificuldade no Veterano (visão, pontaria, ferimentos): ainda sem avaliação dedicada.
