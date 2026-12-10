# Deserto 2 a 4 — design

Data: 2026-12-09. Primeira etapa da campanha de 12 missões (caminho A, escolhido
pelo usuário): um cenário por vez, com tudo o que o design original prevê, e o
usuário joga e aprova cada cenário antes do próximo. Depois do Deserto vêm o
Ártico e a Floresta, cada um com o próprio design.

Referências: `2026-12-07-jogo-comando-paraquedista-design.md` (seções 6.1, 6.3
e 6.10), `2026-12-08-perspectiva-3-4-design.md` (estilo da arte) e
`2026-12-08-sobrevoo-lancamento-design.md` (entrada na missão).

## Por quê

Hoje o Deserto tem só a Operação Vento Seco (`deserto_1`), e o único tipo de
objetivo é "destruir alvo". Para a campanha valer a pena, cada missão precisa
trazer uma novidade, e a dificuldade precisa subir dentro do cenário.

## Objetivos

- Três missões novas no Deserto (`deserto_2`, `deserto_3` e `deserto_4`), com
  mapas feitos à mão, briefing, tempo e pontos.
- Três tipos novos de objetivo: pegar item, resgatar prisioneiros e sabotar
  vários alvos.
- O primeiro veículo inimigo, um jipe de patrulha.
- A primeira missão à noite.

## Fora do escopo

- Fotografar instalação (fica para o Ártico, porque precisa de uma câmera).
- Tiles de neve, gelo, floresta, rio e ponte.
- Mudanças na Vento Seco, no treino, na carreira, nas medalhas ou no sobrevoo.

## Anti-objetivos

- Nada copiado de jogos existentes: nomes, mapas e arte são originais.
- Uma missão que só se cumpre com sorte ou "decorando" o mapa. Sempre deve
  haver uma rota furtiva e uma rota de força.

## Abordagens consideradas

- **A. Por etapas, com tudo o que o design prevê.** Um cenário por vez, com
  objetivos variados, veículos e arte própria. **Escolhida pelo usuário.**
- B. As 12 missões de uma vez, só com "destruir alvo" e as peças atuais. É
  rápida, mas fica repetitiva.
- C. As 12 missões com terreno próprio e só os objetivos simples. É um
  meio-termo, mas sem prisioneiros e sem veículos.

## As missões (aprovadas pelo usuário)

### Deserto 2 — Oásis (pegar item)
- Uma pasta de mapas inimigos está numa tenda do acampamento do oásis.
- Para pegar, basta passar por cima, e não precisa de explosivo.
- Os guardas ficam mais espalhados, com patrulhas em volta da água. As
  palmeiras servem de cobertura.
- É a missão mais leve das três: sentinelas, patrulhas e uma torre, sem bunker.

### Deserto 3 — Ruínas (resgate)
- Dois prisioneiros estão numa cela entre as ruínas.
- O jogador liberta os dois e eles passam a segui-lo. Eles imitam a postura
  dele e podem ser atingidos por tiros e explosões.
- A missão conta como cumprida se **pelo menos um** prisioneiro embarcar no
  helicóptero junto com o jogador.
- É a estreia do **jipe de patrulha** (um jipe).

### Deserto 4 — Depósito de combustível (sabotar)
- São três tanques de combustível, e todos precisam ser destruídos com explosivo
  de tempo.
- É a missão mais pesada do cenário: dois jipes, bunkers, ninhos e torres.
- A missão é **à noite**: o ambiente fica escuro e o alcance de visão do
  inimigo diminui.

## Como funciona

### Tipos de objetivo (`MissionDef.Objective`)
Os novos tipos vão no fim do enum, para não mudar o valor salvo nos `.tres`
existentes: `NONE, DESTROY, COLLECT, RESCUE`.
- **COLLECT:** um item no chão, com `Area2D` (`body_entered` do jogador, como a
  cápsula). Ao pegar, o item some, o HUD avisa e a bússola passa a apontar para
  a extração.
- **RESCUE:** veja "Prisioneiros" abaixo.
- **Sabotar** não precisa de tipo novo: é `DESTROY` com vários alvos.
  `_on_objective_destroyed` já espera todos os alvos do grupo `objective`. O
  que muda é o desenho do alvo (tanque de combustível em vez de antena). O HUD
  mostra quantos alvos faltam ("2 de 3 tanques").
- O aviso de carga "sem explosivo" (`Loadout.warnings`) vale para `DESTROY`,
  como hoje. `COLLECT` e `RESCUE` não geram aviso.

### Prisioneiros
- Ficam numa cela com porta. Para libertar, basta **chegar até a porta**: não
  há tecla nova. *(Decisão minha: o usuário aprovou "tecla de ação", mas não
  existe uma livre. Chegar até a porta é mais simples e segue o padrão das
  cápsulas. Se o usuário preferir uma tecla, ela entra aqui.)*
- Depois de libertos, seguem o jogador em fila, a uma pequena distância, imitam
  a postura dele e pertencem ao grupo `damageable`. Um tiro ou uma explosão
  mata. Os prisioneiros nunca atiram.
- Os inimigos podem vê-los e atirar neles, como fazem com o jogador.
- Ao embarcar: o resultado da missão conta os prisioneiros que estão dentro da
  zona de extração quando ela se completa. Se nenhum estiver, o resultado é
  "extração sem objetivo" (falha, como hoje).
- Se todos morrerem, o HUD avisa que o objetivo foi perdido. A bússola passa a
  apontar para a extração.

### Jipe de patrulha
- Segue uma rota fixa pela estrada, em laço, num ritmo um pouco mais rápido que
  o jogador correndo.
- Tem um atirador com a mesma visão e a mesma pontaria de um guarda
  (respeitando a dificuldade). Quando vê o jogador, ele para e atira e dá o
  alarme.
- Só é destruído por foguete, granada ou explosivo de tempo. A bala não faz
  nada. Destruído, vira uma carcaça que bloqueia a passagem.
- Atropela: encostar no jipe em movimento fere o jogador e os prisioneiros.
- No alarme, segue a rota normal. Não vai atrás do jogador fora da estrada.

### Noite
- Um campo novo em `MissionDef` para o multiplicador de visão inimiga da
  missão (padrão 1,0; noite 0,7). Ele se soma ao multiplicador da dificuldade.
- Ambiente escuro via `ambient` (já existe), com uma luz fraca em volta do
  jogador para que ele não se perca.

### Arte nova (`tools/gerar_arte.gd`, estilo 3/4 atual)
Palmeiras e água do oásis, tenda, pasta de documentos, ruínas (paredes
quebradas de pedra), cela com porta (fechada e aberta), prisioneiro (folha de
soldado com outra roupa), jipe (4 direções desenhadas mais espelhos; intacto e
carcaça) e tanque de combustível (intacto e destruído). Novos tiles só se
forem necessários para a água e as ruínas: entram na lista de sólidos e opacos
de `Terreno`.

### Catálogo
Os três `.tres` novos entram em `_PATHS` de `MissionCatalog`. As fases ficam em
`levels/deserto_2.gd`, `deserto_3.gd` e `deserto_4.gd`, com `.tscn` só do nó
raiz, como a Vento Seco.

## Testes

- Regras: valor do enum mantido para `DESTROY`; multiplicador de visão
  combinado com a dificuldade; resultado do resgate (0, 1 ou 2 prisioneiros na
  extração).
- Integração: pegar a pasta cumpre o objetivo; libertar os prisioneiros ao
  chegar à porta; prisioneiro morre com bala e com explosão; jipe ignora bala e
  cai com foguete; os três tanques precisam ser destruídos.
- Fases reais: cada fase nova abre com `skip_parachute = true`, tem inserção,
  extração e objetivo, e nenhuma mina fica a menos de 24 px de um arbusto.
- `dev/testes.ps1` passa.

## Entrega e verificação

- Capturas das três fases em `Temporarios/` para o usuário ver antes do teste.
- Build `.exe` novo. O usuário joga as três missões; o retorno entra neste
  documento antes de partir para o Ártico.
- Atualizar `CLAUDE.md` (sobrevoo, tipos de objetivo, prisioneiros, jipe) e
  `LEIA-ME.md`.

## Fica a cargo do builder

- O desenho de cada mapa, o tamanho (na faixa da Vento Seco, 160×100 tiles), a
  posição de inimigos, minas e arbustos, e o tempo e os pontos de cada missão
  (subindo de 2 para 4).
- Os textos dos briefings, no tom da Vento Seco.
- A forma de os prisioneiros seguirem (fila, rastro) e de o jipe seguir a rota.
- O número exato de quadros e o desenho de cada sprite novo.

## Retorno do usuário

2026-12-10: o usuário jogou todas as fases do Deserto e aprovou todas. Próximo
cenário: Ártico (`2026-12-10-artico-design.md`).
