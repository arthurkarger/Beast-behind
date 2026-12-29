# DON'T SINK! · 0.10.0

Veja a [sobrevivência](raft/README.md) e o [porto](harbor/README.md). A versão 0.10.0 altera apenas o mapa Survival. O material abaixo documenta o protótipo anterior.

---

# BEAST BEHIND 0.1.2 — Movement Rework

Treino multiplayer privado. Entre em um servidor novo e use a placa **NORMAL** no canto superior direito para alternar entre os dois perfis, sem trocar de avatar. Na primeira pessoa do PC, segure Alt esquerdo para liberar o cursor ou pressione T para alternar. Cada pessoa escolhe seu próprio modo.

| Ação | PC | Celular |
| --- | --- | --- |
| Andar | WASD | Joystick esquerdo |
| Câmera | Arrastar com botão direito, mouse livre em primeira pessoa com Alt | Arrastar à direita |
| Correr | Segurar Shift | Tocar em CORRER |
| Olhar para trás | Segurar Q | Girar a câmera arrastando na tela |
| Agachar / levantar | C | AGACHAR / LEVANTAR |
| Pular e transpor | Espaço | PULAR |

Normal anda a 12, corre a 22 e agacha a 8 studs/s. Perseguidor anda a 14, corre a 25,3 e não agacha. A troca de modo pode aguardar espaço para levantar. Parâmetros em `src/shared/Motion.luau`.

## Testes dentro do Roblox

1. Entre em um servidor novo. Pule parado e em corrida. Teste curvas, mudanças de direção no ar e a continuidade da corrida ao tocar o chão.
2. Corra na pista central em direção às faixas verdes. Toque em PULAR na faixa antes de cada obstáculo. Cada salto requer um toque. Compare as duas alturas de janela e as barreiras. Em ângulos ou distâncias incompatíveis, o salto é comum.
3. À esquerda, agache correndo. Tente levantar sob a viga, depois pule ao sair. Compare com o perseguidor.
4. À direita, compare as quedas e a câmera nas curvas. Verifique também os botões após reset.
5. Com dois jogadores, observe poses, sons e troca independente de modos. No celular, combine joystick, câmera e pulo. Meça FPS no dispositivo.

O cliente controla a direção durante todo o salto. A assistência limita a altura do arco a partir da distância, velocidade e geometria. O servidor calcula a travessia com base na decolagem observada, verifica deslocamentos e replica dados para as poses R6. A detecção de apoio usa a tag VaultRail, o atributo Window e superfícies niveladas. As passagens baixas usam LowBeam com um volume físico auxiliar. Os sons usam amostras do cliente Roblox.

## Publicação

O workflow da main testa o Luau, compila com Rojo 7.6.1, armazena o .rbxl por 30 dias e publica uma versão no universo 10795128460, local 114663547468277. Nunca inclua o valor de ROBLOX_API_KEY no código. O histórico do local fica em [Creator Dashboard](https://create.roblox.com/dashboard/creations/experiences/10795128460/places/114663547468277/configure). A versão 3 era o teste 0.0.1. Restaurar uma versão salva pode exigir republicação. Não há cópia do Blox Beasts neste repositório.

O CI não executa o motor do Roblox. Colisão, animação, aparência, áudio, rede e desempenho requerem teste dentro do jogo.
