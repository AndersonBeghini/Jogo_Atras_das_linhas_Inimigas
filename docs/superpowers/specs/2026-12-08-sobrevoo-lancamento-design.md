# Sobrevoo e lançamento — design

Data: 2026-12-08. Status: aprovado pelo usuário.

## Por quê

Hoje, no briefing, o jogador clica no mapa para marcar o ponto de salto e o
lugar de cada uma das 3 cápsulas. O usuário não gosta disso: quer que a
entrada na missão seja jogável. A missão passa a começar com um avião
sobrevoando o campo de batalha. Cada tiro lança uma cápsula e, por fim, o
soldado salta.

Este design substitui a parte "marca no mapa onde serão lançadas" e "o
jogador escolhe onde cair" das seções 6.2 e 6.3 do design original
(`2026-12-07-jogo-comando-paraquedista-design.md`).

## Objetivos

- Acabar com os cliques no mapa do briefing.
- Lançar cápsulas e saltar durante um sobrevoo, usando o botão de tiro.
- O jogador desvia o avião para os lados para escolher onde as coisas caem.

## Fora do escopo

- O avião não é atingido nem alertado por inimigos.
- A escolha do conteúdo das cápsulas não muda.
- O paraquedas atual continua igual (descida, escala e deriva).

## Abordagens consideradas

- **A. Rota fixa:** o avião cruza o mapa em linha reta e o jogador só escolhe o
  momento de lançar. É mais simples, mas dá pouco controle.
- **B. Rota com desvio lateral:** como em A, mas as setas deslocam o avião para
  os lados da rota. Dá mais controle sobre onde cada coisa cai.
  **Escolhida pelo usuário.**

## Design

### Briefing (`src/ui/briefing.gd`)

- O mapa não recebe mais cliques nem cursor. Ele fica como referência e mostra
  uma seta com a rota do avião.
- Os 3 botões de cápsula continuam. Cada clique troca o conteúdo (Munição,
  Explosivos, Médico), e a ordem dos botões é a ordem de lançamento.
- Saem os botões "Escolher ponto de salto" e "Clique no mapa".
- `Game.pod_plan` passa a ser só a lista de kits, sem posições.
- `Game.drop_point` deixa de existir.

### Rota

- O avião entra pela borda oposta à `Insercao`, que é o fundo do território
  inimigo, do lado do resgate. Ele atravessa o mapa em linha reta e sai pela
  borda da inserção, passando sobre ela.
  - No Deserto 1, ele entra por cima e voa para baixo.
  - No Treino, ele entra pela direita e voa para a esquerda.
  - Assim o avião sobrevoa o campo de batalha antes, e o salto automático no fim
    da rota cai perto da inserção, nunca no helicóptero.
  - Retorno do usuário no primeiro teste (2026-12-08): a rota original, da
    inserção para o lado oposto, acabava com o salto em cima do helicóptero.
- A rota é um cálculo puro a partir do retângulo do terreno e da posição da
  inserção. Isso permite que o briefing desenhe a seta e que a missão use a
  mesma rota.

### Sobrevoo (missão)

- Ele acontece no início da missão, no lugar do paraquedas atual, exceto com
  `skip_parachute`. Ao tentar a missão de novo, o sobrevoo se repete.
- A câmera acompanha o avião, e o soldado fica oculto e sem controle.
- O avião avança em velocidade constante.
  - **Decisão minha:** a travessia do Deserto 1 (1600 px) leva cerca de 13 s,
    ou seja, uns 120 px/s.
- As setas (ou o direcional do controle) deslocam o avião na perpendicular da
  rota.
  - **Decisão minha:** o desvio é de 60 px/s, limitado às bordas do mapa com
    uma margem de 16 px.
- **Tiro (ação `fire`):**
  - Lança a próxima cápsula do `pod_plan` na posição do avião, com o desvio de
    vento atual (`PodKit.DRIFT_PX`) e a animação de queda atual.
  - Depois da última cápsula, o tiro seguinte faz o soldado saltar da posição
    do avião, usando o paraquedas existente.
- O avião segue até sair do mapa e é removido.
- Se o avião chegar ao fim da rota sem o salto, o soldado salta ali. As
  cápsulas que faltam caem junto, perto dele.
- O HUD mostra uma mensagem para cada etapa:
  - "Tiro: lançar cápsula 1/3 (Munição)";
  - "Tiro: saltar".
- **Decisão minha:** o relógio da missão só começa quando o soldado toca o
  chão.
- **Decisão minha:** os inimigos ignoram o avião, mas podem ver o soldado
  descendo, como já acontece hoje.

### Arte e som (`tools/gerar_arte.gd`)

- Um sprite de avião de transporte bimotor visto de cima, com sombra
  deslocada, desenhado no z mais alto, acima do helicóptero.
- Um som de motor de avião em loop. Ele toca durante todo o sobrevoo,
  começa forte quando a missão abre e some aos poucos quando o avião sai do
  mapa depois do salto. A música da missão fica baixa enquanto o avião passa.
- **Decisão minha:** os dois usam uma sequência aleatória própria, para não
  alterar os assets já gerados (ícone, sons e músicas).

## Testes

- A rota: a borda de entrada e de saída correta para inserções em cada lado do
  mapa.
- O tiro lança as cápsulas na ordem do `pod_plan` e só depois faz o soldado
  saltar.
- O salto automático no fim da rota, com as cápsulas que faltam.
- O desvio lateral não deixa o avião sair do mapa.
- O relógio fica parado durante o sobrevoo e começa no pouso.
- O briefing não tem mais ponto de salto nem posições de cápsula.

## O que fica com quem implementa

- O nome e a organização dos nós e arquivos novos.
- O desenho exato do avião e do som, dentro da paleta atual.
- Os textos exatos do HUD, mantendo a ideia acima.
