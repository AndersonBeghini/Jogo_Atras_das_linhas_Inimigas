# Atrás das Linhas Inimigas

Jogo de ação tática visto de cima. Você é um soldado sozinho, lançado de paraquedas atrás das linhas inimigas, com pouca munição e o relógio correndo. Cumpra o objetivo e chegue ao helicóptero antes que o tempo acabe.

> Versão de teste: Campo de Treinamento e as 12 missões da campanha, 4 no **Deserto**, 4 no **Ártico** e 4 na **Floresta**:
> 1. **Vento Seco**: destruir uma antena de radar.
> 2. **Água Funda**: recuperar uma pasta de documentos num oásis.
> 3. **Portão de Pedra**: resgatar dois prisioneiros nas ruínas.
> 4. **Brasa Negra**: destruir três tanques de combustível, à noite.
>
> Ártico:
> 1. **Lente Fria**: fotografar uma estação de pesquisa.
> 2. **Asa Partida**: destruir dois aviões estacionados numa pista.
> 3. **Agulha Verde**: resgatar um cientista num acampamento no pinheiral.
> 4. **Véu Branco**: destruir três geradores, à noite, numa nevasca.
>
> Floresta:
> 1. **Correnteza**: explodir a ponte sobre o rio.
> 2. **Copa Escura**: resgatar um piloto abatido num acampamento no meio da mata.
> 3. **Sino Calado**: pegar documentos num vilarejo ocupado, cheio de civis.
> 4. **Fogo no Rio**: destruir três tanques de combustível do outro lado do rio, à noite.
>
> Em cada cenário, cada missão abre quando a anterior é cumprida.

## Como jogar

Abra `build/windows/AtrasDasLinhasInimigas.exe`. Não precisa instalar nada nem ter internet.

1. **Jogar → Nova carreira**: dê um nome ao soldado e escolha a dificuldade.
   - **Recruta**: mais tempo, inimigos enxergam menos e erram mais; aguenta 4 tiros.
   - **Soldado**: um pouco mais de folga que o clássico.
   - **Veterano**: a dificuldade "do jeito que era". Três tiros e acabou.
2. Faça o **Campo de Treinamento** (não conta para a carreira).
3. Escolha a missão e, no **briefing**:
   - monte a carga (cada item ocupa espaço; a capacidade depende da dificuldade);
   - escolha o conteúdo e a ordem das **3 cápsulas de suprimento** (o mapa mostra a rota do avião).
4. **Saltar!** O avião sobrevoa o campo de batalha: as setas o desviam para os lados, cada **tiro** lança a próxima cápsula e, depois da última, o tiro faz o soldado saltar. Se o avião chegar ao fim do mapa, o soldado salta ali mesmo. O relógio só começa quando ele toca o chão.
5. Cumpra o objetivo e chegue ao helicóptero: você embarca na hora e ele decola com você.

### Controles

| Ação | Teclado (clássico) | Controle |
|---|---|---|
| Mover (8 direções) | Setas ou WASD | Analógico esquerdo / direcional |
| Atirar (para onde está virado) | Espaço | A |
| Trocar postura (andar → correr → rastejar) | Shift | B |
| Usar item | Ctrl | X |
| Próximo / item anterior | E / Q | RB / LB |
| Faca (silenciosa) | F | Y |
| Pausa (com mapa) | Esc | Start |
| Mapa da área (pausa o jogo; F2 ou Esc fecha) | F2 | Back |

**Modo moderno** (em Opções): WASD move, o mouse mira, o botão esquerdo atira e o direito usa o item. As teclas podem ser trocadas em Opções.

### Regras importantes

- **Posturas**: correr é rápido mas chama atenção; rastejar é lento e quase invisível, mas não dá para atirar.
- **Trincheira**: rastejando dentro dela, ninguém te vê de longe nem te acerta.
- **Arbustos**: escondem bem quem está dentro.
- **Ferimentos**: cada tiro fere e deixa você mais lento; no Veterano o 3º tiro mata. O kit médico cura um ferimento. Explosão perto é fatal.
- **Barulho**: tiros, explosões e arame farpado atraem os inimigos próximos.
- **Armas**: o fuzil não derruba bunker nem ninho. Granada derruba ninho; explosivo de tempo e foguete derrubam bunker; **só o explosivo de tempo destrói a antena** (10 segundos: plante e corra).
- **Minas**: quase invisíveis de longe; de perto aparecem em parte andando e por inteiro rastejando.
- **Documentos**: basta passar por cima da pasta para pegá-la.
- **Prisioneiros**:
  - Chegue até a porta da cela para abri-la.
  - Eles seguem você em fila e se abaixam quando você se abaixa, mas estão desarmados.
  - Uma bala inimiga (fora da trincheira) ou uma explosão mata. A sua bala não os fere.
  - Pelo menos um precisa estar perto do helicóptero quando você embarca.
- **Jipe de patrulha**:
  - Roda pela estrada, para quando vê alguém e atira.
  - Bala não faz nada. Foguete, granada ou explosivo de tempo destroem.
  - Não fique no caminho: ele atropela.
- **Vários alvos**: o HUD mostra quantos já foram destruídos. A missão só conta quando todos caem.
- **Noite**: os inimigos enxergam menos e uma luz fraca acompanha o soldado.
- **Pegadas na neve** (Ártico):
  - Você e os prisioneiros deixam pegadas na neve. Elas somem aos poucos (em 40 segundos; na nevasca, bem mais rápido).
  - Um guarda que vê uma pegada fresca vai até ela e segue a trilha por alguns passos. Isso não dá alarme, mas se ele te encontrar, atira.
  - Estrada de neve batida, gelo, piso, rocha e trincheira não marcam: use-os para quebrar o rastro.
  - Rastejando, a marca é mais fraca e some mais depressa.
  - Pinheiros escondem quem está colado no tronco, como um arbusto.
- **Câmera** (missões de fotografar): já vem marcada no HUD. Fique perto da instalação, de frente para ela, e use o item. O clarão faz um pouco de barulho.
- **Rio** (Floresta):
  - Entre no rio para nadar. Nadando você fica lento, não atira, não usa itens e é fácil de ver. O HUD mostra "Nadando".
  - Os prisioneiros nadam atrás de você. Os inimigos e os jipes não entram na água.
  - O vau (água rasa) se atravessa andando. A ponte também.
  - Na Correnteza, a ponte cai com um explosivo de tempo. Quem estava em cima cai na água, e o jipe que passava por ela passa a ir e voltar do lado onde ficou.
- **Mata fechada** (Floresta):
  - Debaixo das copas você é visto de muito mais perto. Os guardas dentro da mata também enxergam menos.
  - As copas tapam a tela: só se vê o que está num círculo em volta do soldado. Um guarda na mata pode estar a poucos passos.
  - Os troncos bloqueiam a passagem, a visão e os tiros.
- **Civis** (Floresta):
  - Um civil que te vê grita, mostra um "!" e corre até o guarda mais perto. Se chegar, o alarme dispara e o guarda vai procurar onde você estava. Dá tempo de sumir antes.
  - Rastejar, arbustos, trincheira e mata funcionam contra os civis também.
  - Tiros e explosões por perto fazem os civis correrem para casa.
  - Cada civil atingido por você (tiro, faca ou explosão) tira um quarto dos pontos da missão. A tela de resultado mostra quantos foram.

### Carreira

| Resultado | O que acontece |
|---|---|
| Objetivo cumprido e resgate a tempo | Pontos, promoção e medalhas |
| Resgate sem cumprir o objetivo | Falha, a carreira continua |
| Abortar a missão (ou fechar o jogo no meio) | Falha, a carreira continua |
| Tempo esgotado | Desaparecido em ação |
| Morte | Morto em combate |

Depois de morrer ou desaparecer, você escolhe: **Reviver e tentar de novo** (mesmo soldado, mesmos pontos e medalhas, volta ao briefing da missão) ou **Encerrar carreira**, que leva o soldado ao **Memorial**. No Memorial também dá para reviver. O jogo salva em
`%APPDATA%\Godot\app_userdata\Atrás das Linhas Inimigas\carreiras.json`.

## Para desenvolvedores

Tudo é feito dentro desta pasta:

```powershell
powershell -File dev/baixar_ferramentas.ps1   # baixa Godot 4.7.2 (portátil), modelos de exportação e GUT
powershell -File dev/testes.ps1               # roda todos os testes
powershell -File dev/gerar_arte.ps1           # regera arte, sons e músicas (tools/gerar_arte.gd)
powershell -File dev/exportar.ps1             # testa e gera build/windows/AtrasDasLinhasInimigas.exe
```

Para abrir no editor: `ferramentas/godot/Godot_v4.7.2-stable_win64.exe --path . -e`.

- `src/core/` — regras do jogo (dificuldade, ferimentos, tempo, carreira, save...), todas testadas.
- `src/actors/`, `src/weapons/`, `src/mission/` — jogador, inimigos, armas, missão, HUD e pausa.
- `src/ui/` — telas. `levels/` — fases (montadas por código). `data/missions/` — textos e números de cada missão.
- Créditos e licenças: `CREDITOS.md`.
