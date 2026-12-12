# Floresta 1 a 4 — design

Data: 2026-12-11. Terceira e última etapa da campanha de 12 missões (um cenário
por vez, o usuário joga e aprova antes do próximo). O Ártico foi jogado e
aprovado em 2026-12-10.

Referências: `2026-12-07-jogo-comando-paraquedista-design.md` (seção 6.1: a
Floresta tem mata, rio, pontes, vilarejo e depósito de combustível),
`2026-12-10-artico-design.md` (modelo deste documento e peças reaproveitadas) e
`2026-12-08-perspectiva-3-4-design.md` (estilo da arte).

## Por quê

Cada cenário precisa ser diferente de jogar, não só de ver. No Ártico a
novidade foram as pegadas. Na Floresta o usuário escolheu **três novidades, uma
por fase, e uma fase final que mistura as três**:

- **A. Rio e pontes:** o rio muda a rota; nadar é possível, mas expõe; a
  ponte pode ser explodida.
- **B. Mata fechada:** as copas escondem quem está embaixo, dos dois lados.
- **C. Vilarejo com civis:** civis que denunciam o soldado e que não podem ser
  atingidos.

## Objetivos

- Quatro missões novas (`floresta_1` a `floresta_4`), com mapas feitos à mão,
  briefing, tempo e pontos, a dificuldade subindo de 1 para 4.
- **Nadar** no rio, **vau** que se atravessa andando e **ponte** que se explode.
- **Mata fechada**: copas que reduzem a visão de quem olha de fora e que
  tapam, na tela, o que está embaixo delas (menos em volta do soldado).
- **Civis** no vilarejo, que correm até um guarda quando veem o soldado e que
  tiram pontos se forem atingidos.
- Terreno e arte de floresta: chão de mata, rio, vau, ponte, árvore de copa,
  casas do vilarejo, tanque de combustível, civis e piloto abatido.
- A última missão à noite, com os três elementos.

## Fora do escopo

- Mudanças no Deserto, no Ártico, no treino, na carreira, nas medalhas ou no
  sobrevoo. A medalha "Estrela da Floresta" já existe e passa a ser alcançável.
- Correnteza, afogamento ou fôlego no rio. *(Decisão minha: nadar só deixa o
  soldado lento e sem armas.)*
- Barcos ou veículos aquáticos.
- Civis em outros cenários.
- Mudanças nos controles: nadar não tem tecla própria, acontece ao entrar no
  rio.

## Anti-objetivos

- Nada copiado de jogos existentes: nomes, mapas e arte são originais.
- Um civil que dá alarme sem chance de reação: entre ver o soldado e chegar
  ao guarda há sempre uma corrida visível, e dá para sumir antes.
- Uma mata que deixa o jogador cego e o mata sem aviso: o círculo em volta do
  soldado é grande o bastante para ver o guarda antes de ele atirar, e os
  guardas na mata têm visão reduzida também.
- Uma fase de rio que só se cumpre de um jeito: sempre há ponte, vau e nado
  como rotas diferentes.

## Abordagens consideradas

Para a novidade do cenário:
- A. Só rio e pontes. B. Só mata fechada. C. Só vilarejo com civis.
- **Mistura: uma fase de cada (A, B, C) e uma final com as três.**
  **Escolhida pelo usuário.**

Para construir: o mesmo caminho do Ártico (linha nova no atlas, classe base
`FlorestaFase`, arte gerada com semente própria, fases em código). É o único
que faz sentido: o Ártico foi feito assim e aprovado, e as peças (jipe,
resgate, coleta, noite, carta) já funcionam desse jeito.

## Como funciona

### A. Rio, vau e ponte

**Terreno novo** (linha 3 do atlas `terreno.png`):
- `RIO` — água funda. O **soldado e os prisioneiros libertos** entram nadando.
  Inimigos a pé e jipes **não** entram (para eles é sólido). Não bloqueia
  balas nem visão.
- `VAU` — água rasa. Andável por todos, inclusive jipes. Não esconde nada.
- `PONTE` — tábuas sobre o rio. Andável por todos.
- A `AGUA` que já existe (lago do oásis) continua sólida para todos.

Como fazer o `RIO` sólido só para inimigos fica com o builder. Sugestão: uma
segunda camada de física no `TileSet`, numa camada de colisão nova ("água"),
que inimigos e jipes têm na máscara e o jogador e os prisioneiros não. As balas
(`Bullet.sweep`) ignoram essa camada.

**Nadar** (quando o centro do soldado está num tile `RIO`):
- Velocidade de nado: **35 px/s** (entre rastejar e andar), ainda reduzida
  por ferimentos.
- Não atira, não usa faca nem itens; a postura fica "andar" (não rasteja nem
  corre), e o HUD mostra "Nadando".
- Para a visão do inimigo conta como **andar** (visível). Não ganha bônus de
  arbusto nem de trincheira.
- Som de braçada no lugar dos passos (ruído baixo, como passos).
- Os prisioneiros libertos nadam atrás dele do mesmo jeito.
- A carga não se perde. *(Decisão minha.)*

**Ponte explodível:**
- A ponte é um alvo de explosivo de tempo (`add_objective(..., &"ponte")`,
  ou um helper `add_bridge(rect)` que pinta os tiles `PONTE` e cria o alvo).
- Destruída, os tiles `PONTE` viram `RIO` (o desenho muda para ponte partida
  nas margens). Quem estiver nela passa a nadar. O mapa (F2, pausa) atualiza.
- **Jipe:** se a rota cruza a ponte e ela cai, o jipe para na margem e passa
  a fazer a rota ao contrário a partir dali (ida e volta do lado onde ficou).
  *(Decisão minha: evita jipe travado empurrando a água.)*
- Guardas a pé com rota de patrulha que cruza a ponte também invertem a rota
  na margem.

### B. Mata fechada

**Terreno:** `MATA` — chão de folhas sob as copas. Andável. Por cima dele, a
fase põe **árvores de copa** (helper `forest(rect, seed)`, que espalha troncos
e desenha a copa contínua sobre a área).

**Regra de visão** (pura, em `Vision`):
- Um alvo (soldado ou prisioneiro) sobre `MATA` tem a distância de visão do
  inimigo multiplicada por **`CANOPY_FACTOR` = 0,5**, somando com rastejar e
  arbusto como os outros fatores. Vale para quem olha de dentro ou de fora.
- Os **inimigos dentro da mata enxergam 0,7×** o normal (o mato atrapalha os
  dois lados). *(Decisão minha.)*
- **Troncos**: sólidos e opacos (camada de oclusão), bloqueiam movimento,
  visão e tiros. Encostado num tronco, o soldado não ganha cobertura de
  arbusto (diferente do pinheiro): a cobertura da mata já é a copa.

**Na tela:**
- As copas são desenhadas **acima dos atores**, tapando o chão da mata. Há um
  **círculo transparente de ~72 px de raio em volta do soldado**, com borda
  suave, por onde se vê o que está embaixo.
- Inimigos, cones de visão, minas e cápsulas sob a copa ficam tapados, a não
  ser que estejam dentro do círculo. É daí que vêm as surpresas.
- A bordo do avião (sobrevoo) a copa fica inteira, sem círculo.
- No mapa (F2), a mata aparece como área verde-escura, sem mostrar o que tem
  dentro (como já é hoje: o mapa não mostra inimigos).

### C. Vilarejo com civis

**Civil** (`Civilian`, `src/actors/civilian.gd`, grupos `civilian` e
`damageable`; helper `add_civilian(pos, route)`):
- Anda devagar entre pontos do vilarejo (rota curta, com pausas).
- Enxerga com a mesma regra dos guardas (`Vision.can_see`, cone, oclusão),
  com alcance base de **140 px**, multiplicado pela noite. Rastejar, arbusto,
  trincheira e mata valem contra ele também.
- **Viu o soldado:** para, mostra um "!" e, depois de **0,6 s**, corre
  (**75 px/s**) até o **guarda vivo mais próximo** (`SoldierEnemy`, não torre).
  - Se chegar a **24 px** do guarda, o alarme geral dispara e esse guarda vai
    investigar o último ponto onde o civil viu o soldado.
  - Se não houver guarda vivo, ele corre para casa e se esconde (some sem
    alarme).
  - Enquanto corre ele grita (balão com "!"), para o jogador ver quem está
    indo denunciar.
- **Tiros e explosões por perto** (ruído do `NoiseBus`): o civil corre para a
  casa mais próxima e se esconde, sem dar alarme.
- **Atingido** (tiro, faca, granada, explosão, atropelado pelo jipe): cai e
  conta como civil atingido. Não há como "neutralizar" um civil sem
  penalidade.
- Prisioneiros e guardas ignoram civis; balas inimigas também podem
  acertá-los.

**Penalidade:**
- Cada civil atingido **pelo jogador** (tiro, faca ou explosivo dele) tira
  **25% dos pontos da missão**, até zero.
  `Progression.mission_points` ganha um parâmetro `civilians_hit` e aplica
  `max(0, 1 − 0,25·n)` antes da metade por repetição.
- A tela de resultado mostra "Civis atingidos: n (−x pontos)" quando n > 0.
- Civis mortos por inimigos (balas, jipe) não contam. *(Decisão minha.)*
- Missão sem civis: nada muda (`civilians_hit` = 0).

### Fase final

Noite (`vision_mult` 0,7) e as três peças: rio com ponte e vau, mata fechada e
vilarejo com civis no caminho até os tanques de combustível.

### Terreno (`Terreno`, linha 3 do atlas)

- `MATA` (chão de folhas, duas variações se ficar bom), `RIO`, `VAU`, `PONTE`.
- Margem do rio: o builder pode usar `TERRA`/`GRAMA` existentes nas margens.
- `ROWS` passa para 4. As linhas antigas não mudam (md5 em `test_assets.gd`).
- Casas do vilarejo: objeto com sprite 3/4 e colisão (como a tenda), sólido
  e opaco, com helper `add_house(pos, variant)`.
- `MapData.CATEGORY`, `MapData.refresh_markers` e `Carta` (cor, ícone e nome
  na legenda) ganham: rio, vau, ponte, mata, casa e o ícone de ponte e de
  tanque de combustível como alvos.

### Arte nova (`tools/gerar_arte.gd`, semente própria `rng_floresta`)

Tiles de mata, rio, vau e ponte; ponte partida; tronco e copa (textura que
cobre a área, com variação); casas (2 ou 3 variações, telhado 3/4); tanque de
combustível intacto e destruído (alvo de explosivo); civis (2 roupas, folhas
como as dos soldados); piloto abatido (outra roupa, prisioneiro); ícone
"Nadando" no HUD; sons de braçada e de grito. Os PNGs já aprovados não podem
mudar nenhum byte (`git status assets/`).

## As missões (aprovadas pelo usuário)

### Floresta 1 — A Ponte (rio e pontes; DESTROY)
Um rio corta o mapa. Uma ponte vigiada (ninho de metralhadora nas duas
cabeceiras) e um jipe que patrulha pelos dois lados passando por ela. Um vau
mais longe, exposto, e trechos estreitos para atravessar nadando. Objetivo:
explodir a ponte. A extração fica do outro lado do rio em relação à inserção.
A mais leve das quatro.

### Floresta 2 — A Mata (mata fechada; RESCUE)
Um piloto abatido está preso numa cela num acampamento no meio da mata.
Patrulhas dentro e fora da mata, uma torre numa clareira. Um riacho (`RIO`
estreito, com vau) atravessa a mata. Objetivo: resgatar o piloto (1 prisioneiro).

### Floresta 3 — O Vilarejo (civis; COLLECT)
Documentos numa casa do vilarejo ocupado. Civis andando pela praça e pelas
ruas, guardas e patrulhas entre as casas, um jipe na estrada de terra.
Arbustos e hortas como cobertura. Objetivo: pegar os documentos.

### Floresta 4 — O Depósito (final; DESTROY, noite)
Três tanques de combustível num depósito do outro lado do rio. Caminho pela
mata, por um vilarejo com civis e pelo rio (ponte vigiada, vau, nado).
Dois jipes, bunker, ninhos, torres. A mais pesada. *(Decisão minha: aqui a
ponte não é alvo nem explode; só a ponte da Floresta 1 é explodível.)*

### Catálogo
Os quatro `.tres` entram em `_PATHS` de `MissionCatalog`, com
`theater = "floresta"`. Fases em `levels/floresta_1.gd` a `floresta_4.gd`,
base em `levels/floresta_comum.gd` (`FlorestaFase`), `.tscn` só com o nó raiz.

## Testes

- Regras: `CANOPY_FACTOR` em `Vision.effective_range` (e combinado com
  rastejar/arbusto); visão 0,7 do guarda dentro da mata; penalidade de civis em
  `Progression.mission_points` (0, 1, 4 ou mais civis; ordem com a metade por
  repetição); linhas antigas do atlas iguais (md5).
- Integração (em `missao_objetivos.gd` ou arena):
  - soldado entra no `RIO` e nada (velocidade, não atira, sem rastejar), sai e
    volta ao normal; inimigo e jipe não entram no rio; prisioneiro nada atrás;
  - ponte destruída vira rio; jipe com rota pela ponte inverte e não trava;
    quem estava na ponte passa a nadar;
  - guarda vê o soldado na mata só a metade da distância;
  - civil vê o soldado, corre até o guarda e dispara o alarme; não vê o
    soldado rastejando no arbusto além do alcance; foge de tiro sem alarme;
    sem guarda vivo, esconde-se sem alarme;
  - civil atingido pelo jogador conta; atingido por inimigo não conta;
  - resultado mostra os civis atingidos e os pontos já descontados.
- Fases reais: cada fase abre com `skip_parachute = true`, tem inserção,
  extração e objetivo; nenhuma mina a menos de 24 px de um arbusto; inserção e
  extração fora do rio; toda rota de patrulha e de jipe fora do `RIO`.
- `dev/testes.ps1` passa.

## Entrega e verificação

- Capturas das quatro fases em `Temporarios/` para o usuário ver antes do teste.
- Build `.exe` novo. O usuário joga as quatro missões; o retorno entra neste
  documento.
- Atualizar `CLAUDE.md` (rio, nado, ponte, mata, civis, penalidade, terreno da
  floresta) e `LEIA-ME.md` (nadar, mata, civis).

## Fica a cargo do builder

- O desenho de cada mapa (na faixa de 160×100 tiles), inimigos, minas, mata e
  casas, o tempo e os pontos (subindo de 1 para 4) e os nomes das operações.
- Os textos dos briefings, no tom das outras, explicando a novidade de cada
  fase (nadar e ponte na 1, mata na 2, civis e penalidade na 3).
- Como desenhar a copa com o círculo (shader, máscara de luz ou outro jeito)
  e como fazer o rio sólido só para inimigos.
- Os números finos (velocidade de nado, raio do círculo, alcance e tempos do
  civil), desde que respeitem os anti-objetivos.

## Retorno do usuário

**2026-12-11: as 4 fases jogadas e aprovadas pelo usuário.** Ajustes pedidos durante o teste, já feitos:

- **Floresta 1:** o jipe ficava preso indo e voltando no mesmo lugar. A causa era a ponte cair com ele em cima. Agora, quando a ponte cai, jipes e civis vão para a margem, como os guardas.
- **Nado:** o soldado parecia andar sobre a água. Agora só a cabeça fica acima da linha d'água, com ondas em volta. Os prisioneiros também.
- **Floresta 2:** o vau tinha a mesma cor da água. Agora tem fundo de areia molhada e pedras chatas para pisar. O usuário aprovou.
