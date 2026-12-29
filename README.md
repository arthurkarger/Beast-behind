# DON'T SINK! · 1.0.0 para testes

![Vista do porto no Blender](harbor/Quay.jpg)

A atualização reúne o [porto](harbor/README.md) e a [sobrevivência](raft/README.md). A experiência 10795128460 continua com duas Places. Os mapas gerados abrem separadamente no Roblox Studio.

| Mapa | Place | Conteúdo |
| --- | --- | --- |
| Lobby.rbxlx | 8505391483 | Cinco píeres, salas, diário, loja, ajustes e ranking |
| Survival.rbxlx | 114663547468277 | Partida cooperativa, oficina, recifes, criaturas e retorno |

A branch de teste não dispara o fluxo de publicação. A opção **both** do fluxo de publicação envia as duas Places. O repositório também publica automaticamente mudanças na main que afetem os mapas. Mantenha a versão de teste em branch até a aprovação.

## Roteiro da primeira viagem

1. Escolha um píer. Para jogar a sós, abra uma sala de uma vaga e toque em Iniciar.
2. Use o gancho para recolher duas fibras e fabrique a primeira corda na mochila. Amplie a jangada com quatro madeiras.
3. Construa a bancada básica, faça uma picareta e busque areia e minério nos recifes. As três grutas externas têm nácar e um baú por dia cada.
4. Faça uma lente na prensa. Na bancada avançada, escolha entre luz de mergulho e carretilha. O farol de bordo usa uma lente no menu de construção.
5. O Megalodon pode aparecer a partir do dia 18. A primeira vitória libera o título Caça-presas e uma insígnia de presa no porto.

## Verificação da versão

Siga os [comandos de montagem](harbor/README.md#arquivos-e-publicação). O arquivo intermediário DontSink_1.0.0.rbxlx existe para validação. A Place final de sobrevivência é Survival.rbxlx.

Os testes locais cobrem os scripts compilados, a progressão de 100 dias, cinco salas simultâneas, os sete formatos de tela com toque e mouse, receitas e requisitos, inventário, mergulho, combate e callbacks de compra simulados. O teste de geometria no Blender cobre 103 poses do Megalodon.

Ainda é preciso verificar no cliente Roblox o embarque entre servidores, a recuperação após perda de conexão, os dados persistidos entre as duas Places, os preços e ícones do catálogo, as compras e o desempenho em aparelhos reais. Não há medição de FPS no Studio nesta entrega.

[Layouts editáveis da oficina, loja e diário no Figma](https://www.figma.com/design/2bQn2HQaPZCgzckOjVulq7)

---

## Histórico do protótipo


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

## Publicação histórica do protótipo

O workflow da main testa o Luau, compila com Rojo 7.6.1, armazena o .rbxl por 30 dias e publica uma versão no universo 10795128460, local 114663547468277. Nunca inclua o valor de ROBLOX_API_KEY no código. O histórico do local fica em [Creator Dashboard](https://create.roblox.com/dashboard/creations/experiences/10795128460/places/114663547468277/configure). A versão 3 era o teste 0.0.1. Restaurar uma versão salva pode exigir republicação. Não há cópia do Blox Beasts neste repositório.

O CI não executa o motor do Roblox. Colisão, animação, aparência, áudio, rede e desempenho requerem teste dentro do jogo.
