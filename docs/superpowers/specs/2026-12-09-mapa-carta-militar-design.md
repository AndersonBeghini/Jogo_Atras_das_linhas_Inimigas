# Mapa da missão como carta militar — design curto

Data: 2026-12-09. Pedido do usuário depois de jogar o Deserto: "o mapa da missão está muito feio".

## Por quê
- Os mapas do F2, da pausa e do briefing são chapados: fundo bege, quadradinhos e bolinhas.
- Eles são desenhados por dois códigos diferentes.
- Na Água Funda e no Portão de Pedra o objetivo (a pasta e a cela) nem aparece.

## Abordagens consideradas
- **Carta militar:** papel, grade de coordenadas, relevo sombreado, ícones e rosa dos ventos. **Escolhida pelo usuário.**
- Miniatura do terreno real: parece uma foto aérea.
- Tela de radar: verde-fósforo.

## Design (aprovado)
- Um único desenho compartilhado pelo F2, pela pausa e pelo briefing.
- **Papel e moldura:**
  - Papel envelhecido com as bordas mais escuras e moldura dupla.
  - Grade de coordenadas: letras em cima (A, B, C…) e números do lado (1, 2, 3…).
- **Terreno:**
  - Rochas e ruínas em marrom, com sombra deslocada.
  - Concreto em cinza com contorno.
  - Água em azul-claro com margem escura.
  - Grama em verde-pálido hachurado.
  - Dunas como curvas de nível finas.
  - Estrada como faixa clara com bordas.
  - Trincheira como linha tracejada.
  - Arame farpado como uma fileira de "x".
- **Ícones:**
  - Alvo: mira vermelha.
  - Pasta: maleta.
  - Cela: quadrado com grade.
  - Resgate: "H" num círculo azul.
  - Jogador: seta verde na direção em que está virado.
  - Cápsulas: caixa branca.
  - Defesas conhecidas, só no briefing: triângulos (torres) e quadrados (ninhos e bunkers) vermelhos.
- Rosa dos ventos num canto. A legenda com os ícones substitui o texto "Verde: você…".
- No briefing, a rota do avião é uma linha tracejada com um aviãozinho.

## Fica a cargo do builder
Cores exatas, espessuras, tamanho dos ícones, número de colunas da grade e onde fica a rosa dos ventos.

## Verificação
- Testes passando.
- Capturas do F2 e do briefing das quatro missões do Deserto em `Temporarios/` para o usuário comparar com as atuais.
