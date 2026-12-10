# Helicóptero decola com o soldado: design curto

**Intenção.** Ao chegar ao resgate, hoje aparece uma barra de 1 s, o soldado some e a missão acaba com o helicóptero parado. O usuário quer ver o helicóptero levantar voo e ir embora levando o soldado.

**Abordagens.**
- (Escolhida) Embarque imediato e decolagem animada no próprio `ExtractionZone`; a tela de resultado espera a decolagem terminar.
- Manter a barra e animar depois: descartada, porque a barra fica redundante.

**Decidido com o usuário.**
1. Sem barra: encostar na área (`body_entered` de um `Player` vivo) já embarca. O resultado é decidido nesse instante (`extracted` como hoje). Tiros durante a decolagem não mudam nada.
2. O soldado some; em RESCUE, os prisioneiros libertos e vivos a até 48 px somem junto (contados antes de sumir).
3. Decolagem de cerca de 3 s: as pás aceleram, o sprite cresce (efeito de subir), uma sombra elíptica fica no chão e se afasta, depois o helicóptero acelera e sai da tela; o som do rotor diminui.
4. Câmera parada no ponto de resgate; a tela de resultado vem quando a decolagem acaba (em vez do `END_DELAY_S` fixo de 2 s nesses finais).
5. Outros finais (morte, tempo, abandono): sem mudança.

**Calls do builder.** Saída para cima e um pouco para a direita. Sombra desenhada em código (sem arte nova). HUD: a barra de extração sai.
