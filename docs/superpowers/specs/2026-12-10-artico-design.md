# Ártico 1 a 4 — design

Data: 2026-12-10. Segunda etapa da campanha de 12 missões (um cenário por vez,
o usuário joga e aprova antes do próximo). O Deserto foi jogado e aprovado
inteiro em 2026-12-10.

Referências: `2026-12-07-jogo-comando-paraquedista-design.md` (seção 6.1: o
Ártico tem neve, gelo, pinheiros, estação de pesquisa e pista de pouso),
`2026-12-09-deserto-2-4-design.md` (peças que o Ártico reaproveita) e
`2026-12-08-perspectiva-3-4-design.md` (estilo da arte).

## Por quê

O Ártico precisa ser diferente de jogar, não só de ver. O usuário escolheu as
**pegadas na neve** como a novidade do cenário: o soldado deixa rastro, e o
inimigo que vê o rastro vai atrás. Isso muda o jeito de se esconder: além de
"não ser visto", o jogador precisa pensar em "por onde passei".

## Objetivos

- Quatro missões novas (`artico_1` a `artico_4`), com mapas feitos à mão,
  briefing, tempo e pontos, a dificuldade subindo de 1 para 4.
- **Pegadas na neve** que os guardas seguem (opção B, escolhida pelo usuário).
- O tipo de objetivo **fotografar instalação**, com uma câmera.
- Terreno e arte de neve, gelo, pinheiros, estação de pesquisa e pista de pouso.
- Uma missão noturna com **nevasca**.

## Fora do escopo

- Gelo que escorrega ou qualquer mudança nos controles (os controles clássicos
  foram aprovados). *(Decisão minha: o gelo só não marca pegadas.)*
- Frio, congelamento ou outra regra de sobrevivência.
- Mudanças no Deserto, no treino, na carreira, nas medalhas ou no sobrevoo.
- O cenário Floresta.

## Anti-objetivos

- Nada copiado de jogos existentes: nomes, mapas e arte são originais.
- Um guarda que "sabe" do rastro sem vê-lo. A pegada só conta se estiver no
  campo de visão dele, com linha de visão livre (opção C rejeitada por isso).
- Uma missão sem rota sem rastro: cada mapa tem trechos de estrada, rocha,
  gelo ou trincheira que permitem quebrar a trilha.

## Abordagens consideradas (pegadas)

- A. Só visuais: marcas que somem, sem reação do inimigo. Bonito, mas não
  muda o jogo.
- **B. O guarda segue o rastro.** Escolhida pelo usuário.
- C. Rastro como barulho: cada pegada alerta os guardas próximos. Simples,
  mas injusto, porque o guarda reage ao que não viu.

## Como funciona

### Pegadas
- Só o **jogador** e os **prisioneiros libertos** deixam pegadas, e só em tiles
  de neve. Estrada, rocha, gelo, concreto e trincheira não marcam. *(Decisão
  minha: guardas e jipes não marcam, para o rastro ser sempre do jogador.)*
- Andar e correr deixam uma pegada a cada passo (o mesmo ritmo do som de
  passos atual). Rastejar deixa uma marca de arrasto mais fraca, que dura
  metade do tempo.
- Cada pegada guarda posição, direção e instante. Ela dura **40 s** e vai
  apagando aos poucos (alfa cai até sumir). Na nevasca dura **15 s**.
- Um nó só por fase guarda todas as pegadas (grupo `pegadas`), com um teto
  de quantidade (as mais velhas saem primeiro) e as desenha no chão, abaixo
  dos atores.
- A regra pura (criar, envelhecer, achar a pegada mais nova visível, achar a
  próxima na trilha) fica em `src/core/` para ser testada sem nós.

### Guarda que segue o rastro
- Só o `SoldierEnemy` em **sentinela** ou **patrulha** reage. Torres, ninhos,
  bunkers e jipes não reagem (não saem do lugar). *(Decisão minha.)*
- A cada fração de segundo, o guarda procura a pegada **mais nova** dentro do
  cone de visão, até **60%** do alcance de visão dele (a pegada é pequena) e
  com linha de visão livre. A noite e a dificuldade já mudam esse alcance.
- Achou: entra em **investigar** (estado que já existe), com um aviso visual
  ("?"), e vai até a pegada. De lá segue a trilha, sempre para a pegada
  seguinte, mais nova, até **8 pegadas** ou até a trilha acabar (apagada, ou
  o jogador saiu da neve). Então espera e volta ao posto, como na
  investigação de um barulho.
- Se no caminho ele vê o jogador, entra em ataque, como hoje.
- Seguir o rastro **não dispara o alarme geral**. Só ver o jogador dispara.

### Fotografar (tipo novo `PHOTO`, no fim do enum)
- `MissionDef.Objective` passa a ser `NONE, DESTROY, COLLECT, RESCUE, PHOTO`.
- Nas missões `PHOTO`, o soldado leva uma **câmera** (não ocupa a carga e
  não aparece no planejamento) que entra no ciclo de itens do HUD. Fora delas,
  não existe.
- Usar a câmera com o alvo a até **96 px**, à frente do soldado e com linha de
  visão livre tira a foto: um clarão curto, o som do obturador, e o alvo
  conta como fotografado. Longe ou sem visão, o HUD diz "Fora de enquadramento".
- O clarão faz um barulho fraco (raio pequeno), que pode atrair um guarda
  próximo.
- O alvo usa o mesmo contrato do grupo `objective` (`is_destroyed` vira
  "fotografado"), então o HUD, a bússola e o fim da missão já funcionam. O
  alvo não é destruído nem muda de desenho.
- Não gera aviso de "sem explosivo" na carga.

### Nevasca (missão 4)
- Noite (`vision_mult` 0,7, como a Brasa Negra) mais neve caindo na tela.
- Um campo novo em `MissionDef` para a duração das pegadas (padrão 40 s;
  15 s na nevasca).

### Terreno (`Terreno`, linha nova no atlas)
- Neve (duas variações), neve pisada (estrada de neve, não marca), gelo (lago
  congelado, andável, não marca), rocha nevada (sólida e opaca, com relevo).
- Pinheiro como objeto (como a palmeira): bloqueia movimento e tiros, e serve
  de cobertura.
- Construções da estação e da pista podem reaproveitar o concreto com relevo
  que já existe.
- Tipos novos de terreno e de objetivo entram em `MapData` (`CATEGORY`,
  `refresh_markers`) e em `Carta` (ícone e nome na legenda).

### Arte nova (`tools/gerar_arte.gd`, semente própria `rng_artico`)
Tiles de neve, gelo e rocha nevada, relevo da rocha nevada, pinheiro, pegada e
marca de arrasto, antena ou instalação para fotografar, avião estacionado
(intacto e destruído, alvo de explosivo), gerador (intacto e destruído),
cientista prisioneiro (outra roupa), câmera no HUD, som do obturador e flocos
de neve. Os PNGs já aprovados não podem mudar nenhum byte (`git status assets/`).

## As missões (proposta minha; o usuário escolheu só as pegadas)

### Ártico 1 — Estação de pesquisa (fotografar)
Estreia a câmera e as pegadas. A mais leve: sentinelas e patrulhas em campo
aberto de neve, uma torre, e estradas de neve pisada para o jogador aprender a
quebrar o rastro.

### Ártico 2 — Pista de pouso (destruir)
Dois aviões estacionados na pista, destruídos com explosivo de tempo. Jipes
patrulham a pista (concreto não marca). Mais ninhos e torres.

### Ártico 3 — Pinheiral (resgate)
Um cientista preso numa cela no acampamento entre os pinheiros. Os pinheiros
cobrem, mas a neve entre eles marca o jogador e o cientista. Um lago
congelado oferece uma rota sem rastro, mas exposta.

### Ártico 4 — Nevasca (sabotar)
À noite com neve caindo. Três alvos (geradores e depósitos). A mais pesada:
dois jipes, bunkers, ninhos e torres. As pegadas somem mais rápido, a visão
do inimigo cai.

### Catálogo
Os quatro `.tres` entram em `_PATHS` de `MissionCatalog`, com
`theater = "artico"`. Fases em `levels/artico_1.gd` a `artico_4.gd`, `.tscn`
só com o nó raiz.

## Testes

- Regras: valores do enum mantidos (`PHOTO` = 4); pegada envelhece e some no
  tempo certo; neve marca e os outros tiles não; rastejar dura metade; a busca
  da pegada mais nova respeita cone, alcance e oclusão; a trilha leva à
  próxima pegada mais nova.
- Integração: guarda vê pegada e investiga; guarda não reage à pegada fora do
  cone ou atrás de rocha; guarda segue no máximo 8 pegadas e volta; torre não
  reage; foto dentro e fora do alcance; câmera só existe em missão `PHOTO`;
  prisioneiro deixa pegadas.
- Fases reais: cada fase abre com `skip_parachute = true`, tem inserção,
  extração e objetivo, e nenhuma mina fica a menos de 24 px de um arbusto.
- `dev/testes.ps1` passa.

## Entrega e verificação

- Capturas das quatro fases em `Temporarios/` para o usuário ver antes do
  teste.
- Build `.exe` novo. O usuário joga as quatro missões; o retorno entra neste
  documento antes da Floresta.
- Atualizar `CLAUDE.md` (pegadas, tipo `PHOTO`, câmera, terreno de neve) e
  `LEIA-ME.md` (pegadas e câmera).

## Fica a cargo do builder

- O desenho de cada mapa (na faixa de 160×100 tiles), inimigos, minas e
  pinheiros, o tempo e os pontos (subindo de 1 para 4) e os nomes das
  operações.
- Os textos dos briefings, no tom do Deserto, explicando as pegadas na
  primeira missão.
- O teto de pegadas guardadas, o intervalo de busca do guarda e a forma de
  desenhar a pegada.
- Qual tecla tira a foto: a de usar item, que já existe.

## Retorno do usuário

2026-12-10: o usuário jogou as fases do Ártico e aprovou o cenário. Ajustes pedidos
durante o teste, já feitos:

- Os aviões da `artico_2` estavam pequenos: passaram a 160×128 (o dobro do primeiro
  ajuste, de 80×64), desenhados de um modelo de voxels.
- O jipe (todas as fases com jipe) estava feio: foi redesenhado em voxels, 48×48, em
  escala com o soldado. O usuário aprovou o novo desenho.

Próximo cenário: Floresta.
