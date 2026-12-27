# BEAST BEHIND 0.1.1 — Advanced Movement

Treino multiplayer privado. Entre em um servidor novo e use a placa **NORMAL** no canto superior direito para alternar entre os dois perfis, sem trocar de avatar. Na primeira pessoa do PC, segure Alt esquerdo para liberar o cursor ou pressione T para alternar. Cada pessoa escolhe seu próprio modo.

| Ação | PC | Celular |
| --- | --- | --- |
| Andar | WASD | Joystick esquerdo |
| Câmera | Arrastar com botão direito, mouse livre em primeira pessoa com Alt | Arrastar à direita |
| Correr | Segurar Shift | Tocar em CORRER |
| Olhar para trás | Segurar Q | Tocar em OLHAR e tocar outra vez para voltar |
| Agachar / levantar | C | AGACHAR / LEVANTAR |
| Deslizar | C em corrida | DESLIZAR |
| Transpor | Espaço | TRANSPOR junto a uma travessia verde |

O perseguidor não agacha nem desliza. O botão com reticências indica que a troca aguarda o fim da ação ou espaço para levantar. O slide dura 0,82 s com 2,1 s entre inícios. Os parâmetros ficam em src/shared/Motion.luau.

## Testes dentro do Roblox

1. Compare a entrada, as curvas, a frenagem e o olhar para trás. Confira o avatar e acessórios compatíveis com R6.
2. Teste a janela em frente ao início, dos dois lados. Compare andar, correr e atravessar como perseguidor (1,2 / 0,65 / 1,8 s). Tente transpor uma divisória comum.
3. À esquerda, agache sob a viga longa e tente levantar ou trocar de perfil. Saia para liberar a troca. Corra para a viga curta e deslize perto da entrada.
4. À direita, compare as duas quedas e a câmera nas curvas. Teste o retorno após reset.
5. Com dois jogadores, observe poses, sons e troca independente de modos. No celular, combine joystick, câmera e ações. Meça FPS no dispositivo.

As poses R6 são calculadas por cliente. O servidor limita comandos, valida deslocamentos e travessias e replica estados e parâmetros. As passagens baixas usam o grupo LowBeam com um volume físico auxiliar. Novos obstáculos de vault precisam da tag VaultRail, espaço livre e geometria nivelada como em Yard.luau. Os sons usam amostras do cliente Roblox. Falta um clipe autorizado para respiração.

## Publicação

O workflow da main testa o Luau, compila com Rojo 7.6.1, armazena o .rbxl por 30 dias e publica uma versão no universo 10795128460, local 114663547468277. Nunca inclua o valor de ROBLOX_API_KEY no código. O histórico do local fica em [Creator Dashboard](https://create.roblox.com/dashboard/creations/experiences/10795128460/places/114663547468277/configure). A versão 3 era o teste 0.0.1. Restaurar uma versão salva pode exigir republicação. Não há cópia do Blox Beasts neste repositório.

O CI não executa o motor do Roblox. Colisão, animação, aparência, áudio, rede e desempenho requerem teste dentro do jogo.
