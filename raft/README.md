# DON'T SINK! · 1.6.0 · Sea Beast

**Ocean Survival** fica na Place de sobrevivência 114663547468277. O fluxo de entrada continua pelo [porto](../harbor/README.md). Na raiz, execute `python3 raft/build.py` e `python3 harbor/survival.py` para montar `Survival.rbxlx` com o embarque e o retorno. A versão 0.5.1 permanece arquivada.

## Sea Beast

O dia 30 é reservado ao Sea Beast, mesmo que o Megalodon tenha aparecido na véspera. A transição de seis segundos termina antes do início do relógio. A apresentação da serpente ocupa os primeiros dez dos 210 segundos. A tripulação fica protegida durante a entrada e a cena de vitória.

O chefe começa com 1.020 de vida em uma partida solo. Cada sobrevivente adicional acrescenta 485 pontos, até 2.960 com cinco pessoas. Quando a vida cai para 65% e 30%, o chefe encurta a volta ao redor da jangada e antecipa o próximo golpe. A marca fica onde estava o alvo no início do aviso.

| Golpe | Alvos | Defesa |
| --- | --- | --- |
| Mordida | Uma pessoa | Afaste-se 5,5 studs da marca vermelha. |
| Gêiseres | Todos nas áreas laranja | Saia dos círculos antes de as colunas subirem. |
| Jato abissal | Uma pessoa | Saia da marca de 3,8 studs ou use a cobertura do barco. |
| Maré alta | Todos no caminho da onda | Pule na passagem da espuma ou mergulhe abaixo da crista. |

Use o arpão ou o lançador enquanto a serpente circula. Quando ela baixar a cabeça junto ao convés, aproxime-se com a lança. Cada sobrevivente ganha oito unidades de nácar, três lentes, oito dardos e cinco barras de ferro. Com a mochila cheia, a entrega espera por espaço na partida. Se o tempo acabar, o chefe foge sem deixar saque. A armadura do Megalodon segue exclusiva dele.

No Studio, abra o console **do servidor** em uma partida de teste e execute o trecho abaixo para encontrar o Sea Beast na próxima manhã. O comando preserva a contagem de dias.

```lua
local d = game.ServerScriptService.DayDebug
d:Invoke("event", "beast")
d:Invoke("next")
```

Com dois clientes, fique na mesma tábua durante a mordida. Confira se só o alvo recebe dano. No ataque de área, pule com um personagem e deixe o outro no convés. Entre no meio da luta pelo segundo cliente para conferir as marcas e a barra de vida. Teste a saída da câmera ao interromper a cena com a troca de dia.

## Monte Brasa

![A praia, o pórtico da fundição e as encostas](art/Brasa.jpg)

O Monte Brasa ocupa cerca de 300 studs de largura. A praia oeste fica fora da área de impacto. O pórtico leva à encosta, onde quatro caranguejos blindados patrulham entre os cinco rios de lava.

- **Obsidiana** vem dos nove veios roxos. Três golpes de picareta dão duas unidades.
- **Núcleos de magma** aparecem quatro segundos depois do impacto. Deixe o círculo laranja e espere o cristal dourado. Cada cristal dá um núcleo à primeira pessoa que conseguir recolhê-lo.
- **[Sabre da Caldeira](art/Sunbrand.jpg)** requer uma bancada avançada, quatro obsidianas, um núcleo de magma e um ferro. O alcance é de 15 studs. A lâmina usa os movimentos da lâmina de coral, com modelo, ícone e rastro próprios.

Há três erupções e nove impactos ao longo dos 210 segundos. A primeira começa entre 32 e 38 segundos. As seguintes ocorrem a cada 65 segundos. A jangada e a área de desembarque ficam longe dos alvos. Os três locais de saque comuns continuam sujeitos a um único sorteio de baú. Os materiais do sabre são independentes desse sorteio.

No Studio, use o console do servidor em uma partida com dois jogadores.

```lua
local d = game.ServerScriptService.DayDebug
d:Invoke("event","volcano")
d:Invoke("next")
```

Compare o alerta nos dois clientes, entre durante a erupção, recolha um núcleo com a mochila cheia e libere espaço para tentar de novo. Confira se o dano cessa depois do resfriamento e se a troca de dia remove a ilha, os efeitos e os atributos de impacto. Repita com `ghost`, `fog`, `supply`, `whirlpool`, `bloom`, `luminous`, `wreck`, `storm` e `island`.

[SeaPulse](src/SeaPulse.luau) calcula o horário dos disparos e as posições dos impactos a partir da semente. [FireIsland](src/FireIsland.luau) aplica as regras no servidor. [EventView](src/EventView.client.luau) reaproveita as peças de cada cena. Para ajustar o terreno, execute `python3 raft/art/caldera.py` com NumPy. Para renderizar os modelos com os movimentos da simulação, instale o Luau no PATH e execute `blender -b --python-exit-code 1 -P raft/art/events_view.py`. As prévias usam iluminação do Blender. Partículas e materiais variam no cliente.

A paleta de lava e os sinais de perigo tiveram como referência [The Devil’s Roar](https://www.seaofthieves.com/the-devils-roar-guide). A silhueta do navio e a luz verde remetem a [Haunted Shores](https://www.seaofthieves.com/pt-br/haunted-shores). As peças e as animações dos eventos foram criadas para este projeto.

## Ilhas e tesouros

O peso de Ilha Tropical é 28 no sorteio de eventos. Dentro desse evento, as três ilhas originais dividem 70% das visitas. As Agulhas e a Ilha do Sol recebem 15% cada. O dia 1 continua tranquilo.

| Ilha | Ponto de referência | Encontro |
| --- | --- | --- |
| [As Agulhas](art/Needles.jpg) | Cascata entre paredões e gruta a nordeste | 6 caranguejos blindados e um possível guarda do mapa |
| [Ilha do Sol](art/Sundial.jpg) | Avenida de pedra e pórtico dourado | 6 caranguejos blindados e um possível guarda do mapa |

Os blindados têm cinco pontos de vida a mais e causam 21 de dano base. A pinça mantém a direção durante o ataque. Esquive para o lado ou interrompa com o terceiro golpe. Derrotá-los rende um ferro, dois corais e um nácar. As rochas dessas ilhas também fornecem dois minérios de ferro ou cobre.

### Onde procurar um baú

O servidor sorteia a presença de até um baú por local. A qualidade só é sorteada quando há um baú. A mochila cheia conserva o mesmo conteúdo para a próxima tentativa.

| Local | Chance de encontrar | Qualidade possível |
| --- | ---: | --- |
| Ilha original | 26% | Comum a raro |
| Ilha grande | 62% | Incomum a lendário |
| Três grutas do recife, juntas | 18% por dia | Comum a raro |
| Navio fantasma ou ilha vulcânica | 40% por evento | Comum a épico |
| Redemoinho | 32% | Comum a épico |
| Naufrágio | 1 sob a popa, protegido pelo enigma | Raro a lendário |

Os [cinco modelos](art/Coffers.jpg) vão do baú de madeira com ferragens simples ao cofre vermelho com coroa dourada. Um mapa e uma pá dão acesso a um tesouro enterrado à parte, compartilhado pela equipe. As ilhas grandes garantem pelo menos a qualidade incomum nessa escavação. O baú com tampa verde e amarras claras da jangada mantém 12 pilhas compartilhadas.

No Studio, execute cada bloco no console do servidor durante uma partida. Troque `Needles` por `Sundial` ou por uma das três variantes originais para verificar a praia, a gruta e o mapa. Teste com duas pessoas e compare o mesmo baú antes e depois de liberar espaço na mochila.

```lua
local d = game.ServerScriptService.DayDebug
d:Invoke("island","Needles")
d:Invoke("next")
```

Os módulos [Needles](src/Needles.luau) e [Sundial](src/Sundial.luau) já trazem a geometria e as posições. Para editar, use [highlands.py](art/highlands.py) com NumPy. A prévia lê os mesmos dados pelo executável Luau no PATH. As regras de sorteio estão em [WatersConfig](src/WatersConfig.luau).

```sh
python3 raft/art/highlands.py
blender -b -t 6 --python-exit-code 1 -P raft/art/highlands_view.py
```

## Combate e equipamento

Com uma lança ou a lâmina de coral, clique ou toque em **Golpear** para atacar. Encadeie três ataques para concluir com um golpe mais forte. Uma pausa de mais de 0,57 s após a recuperação do golpe reinicia a sequência. Os dois arpões têm disparos individuais. Para desviar, saia da trajetória da mordida ou das pinças.

O cliente inicia o movimento imediatamente. O servidor verifica a arma selecionada, a direção, o alcance e os obstáculos no quadro de contato gravado no Blender. Só um alvo recebe dano por ataque. A força corresponde ao ataque contra caranguejos e à resistência do tubarão da jangada. O segundo valor vale para os predadores submarinos e o Megalodon.

A [prévia em câmera lenta](art/Combat.mp4) mostra as seis armas no manequim de animação. O jogo combina 28 ações de combate com corrida, nado ou repouso. As poses de mergulho aparecem na prévia sem o ciclo de nado. Para recriar os quadros, execute na raiz do projeto após gerar Deckhand.blend.

```sh
blender -b --python-exit-code 1 -P raft/art/salvage10.py
blender -b raft/art/Deckhand.blend --python-exit-code 1 -P raft/art/preview.py -- /tmp/combat --combat
ffmpeg -framerate 30 -i /tmp/combat/%04d.png -filter:v 'setpts=1.36*PTS' -an -c:v libx264 -pix_fmt yuv420p -crf 20 -movflags +faststart raft/art/Combat.mp4
```

## Living Ocean

![Fauna e vegetação no Blender](art/Pelagic.jpg)

Use **Sentar** em uma borda livre da jangada. Em **Construir → Armazenamento**, monte uma cama com quatro madeiras e três fibras. Use **Deitar** e depois **Levantar** ou o botão de salto. O tempo, a fome e a sede continuam correndo. A transição de dia encerra o descanso.

O fundo desce até 105 studs. O servidor mantém uma margem de água de superfície de pelo menos 512 studs e outra de relevo de pelo menos 128 ao redor da jangada e de cada jogador. A margem acompanha o nadador. A recuperação de emergência acontece abaixo de −138. A faixa rasa sob o percurso de atracação preserva o naufrágio e os três bancos da tripulação.

[Bathymetry](src/Bathymetry.luau) mistura quatro regiões. Cada amostra compete com as células vizinhas e tem pelo menos 6,6 studs de separação. O raycast exige terreno e uma normal com componente vertical de pelo menos 0,72. O servidor recalcula essas condições para a coleta e compartilha a reposição após 95 segundos. A flora e os animais são locais. A capacidade dos objetos reutilizáveis é 28. A densidade visual diminui quando o tempo por quadro aumenta.

A [cena](art/Pelagic.blend) guarda os esqueletos e UVs. Os modelos próximos usam a textura e malhas compartilhadas quando Mesh & Image APIs estão autorizadas. Em outros clientes os materiais nativos e as marcações coloridas das peças permanecem. A [prévia do fundo](art/Shelf.jpg) usa o campo Luau com animais posicionados para a composição. A câmera, luz e névoa são do Blender.

Para regenerar os arquivos, execute na raiz nesta ordem.

```sh
blender -b --python-exit-code 1 -P raft/art/pelagic.py
blender -b raft/art/Angler.blend --python-exit-code 1 -P raft/art/deckhand.py
luau raft/art/shelf.luau > /tmp/shelf.tsv
blender -b raft/art/Pelagic.blend --python-exit-code 1 -P raft/art/shelf.py -- /tmp/shelf.tsv
```

O cliente alterna efeitos espaciais da Creator Store, sons internos e [Soundings](art/Soundings.ogg), uma gravação instrumental original. A primeira publicação tenta registrar o áudio na conta da experiência. Se o master estiver indisponível, o cliente toca uma versão curta com os intervalos e ataques da gravação sobre o timbre interno do jogo. Depois da aprovação do asset, mantenha o número em cueId em [Ambience](src/Ambience.client.luau).

O teste ocean simula a janela do servidor com dois nadadores afastados. Habitat verifica distribuição, coleta e ossos. Pelagic executa o cliente contra uma cena simulada com limite de modelos, incluindo troca de qualidade e ocupação da cama. Os testes medem contagens de objetos e chamadas. FPS, memória nativa, colisão em Terrain e latência de replicação exigem Roblox.

## Armaduras e Diário

![Megalodon, Coral e Ferro, da esquerda para a direita](art/TideArmor.jpg)

Abra **Mochila → Craft → Armaduras**. Selecione uma das seis peças de Ferro ou Coral para conferir o conjunto em 3D, a defesa e os materiais disponíveis. Use **Fabricar** perto de uma bancada avançada. Na mochila, escolha **Equipar** ou **Trocar**. Use **Remover** na faixa inferior para guardar a peça. Pode misturar conjuntos. A reanimação conserva as peças vestidas até o fim da partida. No Diário, a aba Descobertas registra os peixes que passaram pela mochila nesta sessão.

| Conjunto | Capacete | Peitoral | Grevas | Total | Como obter o conjunto |
| --- | ---: | ---: | ---: | ---: | --- |
| Ferro | 4% | 10% | 6% | 20% | 5 ferros, 3 cordas e 2 plásticos |
| Coral | 7% | 14% | 9% | 30% | 7 corais, 1 vidro, 2 nácares, 2 cordas e 1 cobre |
| Megalodon | 10% | 18% | 12% | 40% | Drop exclusivo do boss, 15% por sobrevivente |

O servidor aplica a soma das três peças às criaturas, à lava e ao centro do redemoinho. O efeito máximo é 40%. Fome, sede, afogamento, tempestade e danos ao casco seguem suas próprias regras. Cada sobrevivente participa de um sorteio independente do conjunto completo quando o Megalodon morre. Se faltar espaço, a entrega fica pendente nessa partida. Libere três espaços para receber as peças juntas. Os dentes e couros continuam disponíveis para a lança e os dentes também servem para o troféu.

As missões são individuais e reiniciam a cada dia da partida. Sobreviver até o fim do dia rende 6 moedas, pescar dois peixes rende 8 e realizar três coletas em terra ou nos recifes rende 9. Reanimar um aliado dá 12 moedas extras em grupo. O crédito entra automaticamente no saldo da conta, além das moedas normais de sobrevivência. No Studio o saldo é local.

O mercador chega sempre em Suprimentos e em cerca de metade dos dias de Nevoeiro ou Águas-vivas. Nade até o barco à direita, aproxime-se do balcão e use **Negociar**. Cada tripulante pode trocar recursos uma vez por oferta em cada visita. Há bandagens, mapas, nadadeiras, corais e uma lâmina de coral. O servidor confere a distância, o estoque, os ingredientes e o espaço na mochila.

### Arquivos de arte e testes

O [gerador do Blender](art/tide_armor.py) cria [a cena](art/TideArmor.blend), a prévia e os dados de [ArmorKit](src/ArmorKit.luau). Execute `blender -b --python-exit-code 1 -P raft/art/tide_armor.py` a partir da raiz para regerar esses arquivos. O jogo usa materiais nativos e os mesmos padrões gráficos sobre o capacete, peitoral e grevas. A granulação e a iluminação do Blender são específicas da prévia.

A rotina [de testes](tests/luau_checks.py) inclui simulações de inventário cheio, peças misturadas, reanimação, estoque individual, falha de gravação, mudança do tempo e limpeza de objetos. Para conferir no Studio, abra Survival.rbxlx, inicie dois jogadores e execute o trecho a seguir na barra de comandos do servidor.

```lua
local debugDay=game.ServerScriptService.DayDebug
debugDay:Invoke("event","supply")
debugDay:Invoke("next")
```

Repita com `ghost`, `luminous`, `whirlpool`, `volcano` e `storm`. Confira o desembarque, a retirada dos objetos ao amanhecer e a visibilidade da armadura no segundo cliente. As simulações locais não medem o desempenho em celular.

## Oficinas e recifes

O Craft separa Ferramentas, Armas, Armaduras e Utilidades. Corda, copo, bandagem e vara de pesca ficam disponíveis sem bancada. A fabricação avançada exige estar a até 11 studs da estação correta. A estação pode pertencer a qualquer tripulante.

| Estrutura | Materiais | Utilidade |
| --- | --- | --- |
| Bancada básica | 4 madeiras e 1 sucata | Picareta, pá, martelo, bússola, nadadeiras e máscara |
| Prensa de nácar | 3 madeiras e 2 pedras | Uma lente a cada 2 nácares e 2 areias |
| Bancada avançada | 6 madeiras e 2 ferros | Equipamentos de combate e de mergulho, munição e carretilha |
| Farol de bordo | 3 madeiras e 1 lente | Luz noturna na jangada |

A luz de mergulho se acende sob a água e a carretilha aumenta em 30% a velocidade de recolhimento do gancho. Elas funcionam na mochila. Cada gruta tem uma concha que se renova. A cada amanhecer há 18% de chance de um baú surgir em uma das três grutas. A mochila cheia impede o consumo do depósito.

O multiplicador de dano contra jogadores cresce 2,5 pontos percentuais a cada dia depois do terceiro até atingir 1,75. A curva está em M.damageCurve, em Scavenge. A proteção é aplicada após arredondar o dano base. A configuração preserva fome, sede, tempestade e a vida dos inimigos.

Para regenerar os modelos e a animação de fabricação, execute na raiz do repositório os comandos abaixo.

```sh
blender -b --python-exit-code 1 -P raft/art/structures.py
blender -b --python-exit-code 1 -P raft/art/pelagic.py
blender -b raft/art/Angler.blend --python-exit-code 1 -P raft/art/deckhand.py
```

## Terror of the Deep

O primeiro Megalodon pode aparecer a partir do dia 18. A chance diária é de 36% e o primeiro encontro é garantido até o dia 21. A próxima visita leva de 6 a 11 dias a partir do último encontro com um chefe. O Sea Beast tem prioridade no dia 30. A apresentação inicial dura 12 segundos e as seguintes duram 5. A tripulação fica protegida durante as cenas de entrada e derrota.

- A vida inicial vai de 560 a 1.640 conforme a tripulação ativa. Abaixo de 65%, o predador salta e caça nadadores. Aos 30%, encurta as voltas. Atire com o arpão ou use a lança perto da borda. O martelo repara o casco no centro da jangada.
- Construa o lançador na categoria Caça com 5 madeiras e 3 ferros. Cada receita rende quatro dardos. Use a interação próxima ao lançador para disparar. O intervalo de recarga é compartilhado. A vitória rende três dentes, dois couros e três carnes por tripulante. Use os dentes na lança serrilhada ou no troféu.
- Procure mapas em garrafas, baús ou na pesca. Na ilha, abra **Mapa** e compare o desenho com o marco e a gruta. Fabrique a pá com 2 madeiras e 2 sucatas. Cave três vezes perto do X. Quem terminar gasta um mapa e recebe o conteúdo. Se faltar espaço, libere uma pilha e tente novamente. A equipe divide o progresso.
- Busque a escuna ou o brigue em dias de naufrágio. As três pérolas e o baú trancado dão pistas da sequência. A máscara, as nadadeiras e a bússola funcionam na mochila. A moreia avança de surpresa, a enguia carrega uma descarga e o tubarão-martelo persegue nadadores.

### Modelo do Megalodon

A [prévia](art/Apex.png) mostra o [modelo articulado](art/Apex.blend) durante o salto. As proporções partiram de uma [reconstrução em perfil](https://commons.wikimedia.org/wiki/File:O._megalodon_reconstruction_2025.png). As [fotos de tubarão-branco](https://petapixel.com/2021/12/03/photographer-captures-stunning-up-close-photos-of-massive-sharks/) ajudaram a definir a abertura da boca. O contraste entre dorso, ventre e nadadeiras foi trabalhado para ser legível de longe, como em [Fisch](https://www.gameleap.com/articles/fisch-how-to-catch-megalodon).

O arquivo [megalodon.py](art/megalodon.py) define a anatomia. O osso Gape acompanha metade da abertura da mandíbula. Os dentes e as nadadeiras usam prismas triangulares nativos para aparecerem também em clientes sem EditableMesh. Não há IDs de malha ou animação para autorizar.

Na raiz, execute `blender -b --python-exit-code 1 -P raft/art/deep.py` para reconstruir as quatro criaturas, sobrescrever a cena e exportar o módulo ApexRig. Execute `blender -b raft/art/Apex.blend --python-exit-code 1 -P raft/tests/check_megalodon.py` para detectar peças soltas nas poses exportadas.

### Verificação

Execute `python3 raft/tests/luau_checks.py` com o executável Luau no PATH. Os testes deep e deepview usam relógios e objetos simulados. Em um teste do Studio com dois clientes, execute no servidor `local d=game.ServerScriptService.DayDebug; d:Invoke("event","apex"); d:Invoke("next")`. Verifique o controle da câmera, o movimento, a sincronização dos ataques e a volta ao HUD. Repita com `wreck` e `island`. O comando fica restrito ao Studio.

Os arquivos Blender estão em [art](art). Os geradores `deep.py`, `salvage10.py`, `deckhand.py` e `icons.py` exportam os dados usados pelos scripts. A trilha original [Undertow](art/Undertow.ogg) só toca após a autorização de um ID de áudio da experiência. A publicação da Survival tenta o registro uma vez. Confira a moderação antes de reutilizar o ID no campo musicId.

## Viagem sem limite de dias

O risco continua aumentando depois do dia 21. A tripulação precisa manter a jangada flutuando. Durante uma tempestade use o martelo no centro da jangada. Cada madeira recupera até 26 pontos de integridade. O convés começa a baixar abaixo de 80 pontos. Se a jangada afundar completamente, a tripulação cai. Ainda não há batalha final com o Kraken.

O ar dura 26 segundos debaixo d'água e até 65 com o tanque. Volte à superfície para recarregar. O tanque funciona na mochila. Equipe o colete no espaço do peitoral. Procure baús de cinco níveis, desvie das pinças dos caranguejos e experimente a lança reforçada e o arpão. O tubarão pode ser repelido.

As três ilhas originais têm escala horizontal multiplicada por 1,55. Procure a passagem na pedra, a gruta atrás da queda d'água e os mirantes. A geometria nativa mantém as colisões. O cliente usa malhas com UVs e um atlas quando há suporte e memória para EditableMesh e EditableImage. Os materiais nativos continuam disponíveis sem essas APIs.

## Animação e verificação

O servidor pede o avatar R6 na entrada e na reanimação. A reprodução local começa antes da sincronização da mochila. Se o servidor fornecer um avatar articulado, o cliente identifica as partes conectadas e aplica os mesmos movimentos nas juntas correspondentes.

Para conferir a versão e o movimento em partida, toque ou clique duas vezes em **DIA** e caminhe. O painel desaparece em oito segundos. A leitura compara as seis poses pedidas às posições e rotações relativas das peças após a simulação. O contador sobe quando as seis coincidem e há movimento entre duas leituras. O diagnóstico é local e não envia dados.

O teste `texlua tests/playback.lua` simula dois avatares, atraso da mochila e da última junta, mudança das dimensões do corpo, braço travado, uso de machado, pesca e reaparecimento.

- [Prévia em Blender](art/Deckhand.mp4) e [rig editável](art/Deckhand.blend). A biblioteca reúne 63 ações R6 e quatro do caranguejo. A pesca usa o arquivo [Angler.blend](art/Angler.blend). Cada espectador amostra os movimentos pelo relógio do servidor. As decisões de dano, gasto de itens e coleta ficam no servidor.
- Para exportar as poses editadas execute `blender -b raft/art/Deckhand.blend -P raft/art/bake_deck.py` na raiz. Para reconstruir o arquivo a partir dos controles em Python use `blender -b raft/art/Angler.blend -P raft/art/deckhand.py`. O segundo comando substitui edições manuais.
- Em `raft`, execute `texlua tests/ocean090.lua` e `texlua tests/helm.lua`. O teste isolado [cloud_pose.luau](tests/cloud_pose.luau) precisa da permissão de execução do Open Cloud. Esse teste percorre seis motores de um manequim na versão publicada.
- Na Survival com dois clientes, compare os impactos do machado e do arpão, pesque enquanto o outro observa, salte da jangada em movimento e reanime o parceiro. Verifique a troca de ferramentas após reaparecer. Meça o tempo por quadro durante tempestades e mergulhos com o celular.

## Ocean & World Overhaul

No primeiro dia, mergulhe até a areia a 16 studs de profundidade. Nade pelo arco do lado externo do recife oeste ou siga para o sul para encontrar o casco de um barco de pesca. A corrente perde força perto do fundo. Durante as paradas nas ilhas, procure a barraca na enseada, o farol nas rochas e o portal com trepadeiras na mata. São pontos de referência visuais. As recompensas continuam nos baús e nos recursos coletáveis.

As referências foram os patamares submarinos de [Abyss](https://allthings.how/abyss-progression-guide-forgotten-deep-to-ancient-sands-roblox/), a costa de [Fisch](https://fischepedia.com/wiki/roslit-bay/), as cores das folhas de [Grow a Garden](https://viciados.net/grow-a-garden-roblox-gameplay-pets-codigos-crescer-um-jardim/) e o contraste entre rotas e objetos em [Steal a Brainrot](https://www.sportskeeda.com/roblox-news/all-brainrots-steal-brainrot). Os modelos são originais.

### Edição e testes

- O arquivo [Tide.blend](art/Tide.blend) contém as ilhas em peças e as extensões dos três recifes. Na raiz do projeto, use `blender -b raft/art/Tide.blend -P raft/art/tide.py -- bake` para exportar alterações em [TideKit](src/TideKit.luau). Sem o argumento `bake`, o gerador recria a cena e sobrescreve mudanças manuais.
- O servidor usa as peças estruturais do mesmo arquivo para as colisões. As bases seguem os depósitos durante a viagem. O terreno de areia e a ilha ficam fixos. O cliente reaproveita os efeitos e monta os detalhes finos por proximidade.
- Em `raft`, execute `texlua tests/tide.lua` e `texlua tests/reefview.lua`. No Roblox, verifique também a travessia do arco, a subida pelas praias, os nove pontos de coleta e o retorno à jangada. Meça o tempo de quadro no celular perto dos corais e durante a atracação.

## Recifes e oficina

O recife a oeste tem coral ramificado alaranjado e um leque rosa. Ao norte, os corais crescem em patamares ao redor das esponjas roxas. Ao sul, procure o leque dourado e a colônia violeta. As algas ondulam na correnteza. As águas-vivas contraem a cúpula e arrastam seis tentáculos articulados e três braços curtos.

Há três recifes rasos, com bolhas junto à superfície. No primeiro dia, aproveite para nadar entre os corais, as tartarugas, os cardumes e a arraia. As águas-vivas começam a ferir nadadores no segundo dia. O contato tira 8 pontos de vida e dá 4 segundos de proteção contra novas ferroadas. A correnteza enfraquece perto dos recifes. Lance a boia a até 7 studs do centro de um recife para reduzir a espera em 25% e ter mais chances de pescar peixe-palhaço e baiacu.

Aproxime-se na água e use **E** ou toque na ação. Recolha argila e areia à mão. Para ferro e cobre, equipe a picareta e dê dois golpes. As nove fontes são compartilhadas. Elas se renovam após 75 segundos e no começo de cada dia.

Abra **Construir → Oficina**. Comece com um forno. Selecione a matéria-prima na barra, aproxime-se e toque na ação. Cada unidade consome uma madeira e leva 10 segundos. Use argila para produzir tijolo, areia para vidro e minério para ferro ou cobre.

| Peça | Madeira | Outro material | Uso |
| --- | ---: | --- | --- |
| Forno de fundição | 4 | 3 argilas | Processa os quatro recursos |
| Fundação blindada | 4 | 2 ferros | Resiste a 370 pontos de dano |
| Lampião de cais | 2 | 1 cobre | Ilumina a borda do entardecer ao amanhecer |
| Janela de madeira | 3 | 2 vidros | Fecha a parede e apoia um piso superior |
| Fogão de tijolos | 4 | 3 tijolos | Assa até 2 peixes iguais em 9 segundos com 1 madeira |

O arquivo [ReefLife.blend](art/ReefLife.blend) reúne os três recifes, as peças da oficina e os animais. Há 46 articulações, incluindo 22 da água-viva e 12 dos grupos de algas. Na raiz do repositório, execute `blender -b raft/art/ReefLife.blend -P raft/art/bake_reef.py` para exportar as edições para [ReefKit](src/ReefKit.luau), [ReefShoal](src/ReefShoal.luau), [ReefTerrace](src/ReefTerrace.luau) e [ReefSpur](src/ReefSpur.luau). O gerador `raft/art/reef.py` recria a cena e sobrescreve as edições manuais. O servidor controla as coletas e os danos. Os clientes interpolam as animações do Blender e usam o relógio do servidor para reproduzir o movimento das águas-vivas.

O cliente monta os detalhes finos na primeira aproximação da câmera e reaproveita os modelos nas visitas seguintes. A faixa de entrada é de 18 studs no celular e 23 no PC. Os detalhes saem de cena 4 studs além dessa faixa. Para testar, mergulhe, aproxime a câmera de cada recife, afaste-se e volte durante a viagem. Verifique a pulsação da cúpula, as pontas dos tentáculos, a visibilidade dos depósitos e o desempenho no dispositivo.

Referências visuais consultadas para a composição dos píeres, as cores e os recifes incluem [Moosewood em Fisch](https://esports.gg/news/roblox/moosewood-bestiary-in-fisch-a-complete-list-and-guide/), [Grow a Garden](https://beebom.com/how-to-make-money-fast-in-grow-a-garden/) e [Coral Reef Build](https://devforum.roblox.com/t/coral-reef-build-feedback-needed/3368409). Os modelos desta atualização são originais.

## Tubarão

O primeiro dia é seguro. Do segundo em diante, observe a barbatana, as curvas e a mandíbula. O ataque não exibe mensagem nem toca um alarme. O tubarão investiga nadadores, calcula uma interceptação e mantém o rumo ao disparar. Nade de lado para tentar escapar ou suba no convés. A mordida causa 22 de dano. A perseguição recomeça mais cedo nos dias 6, 11 e 21.

Quando encontra uma fundação exposta na expansão, ele pode se prender à borda por até sete mordidas de 15 pontos, a cada 0,82 s. As quatro peças centrais são protegidas. Acerte a lança a curta distância para expulsá-lo. Basta um golpe nos dias 2 a 5, dois nos dias 6 a 20 e de três a cinco a partir do dia 21 com a lança comum. As regras de apoio e ocupação continuam protegendo estruturas.

O servidor calcula a rota e os acertos em [ReefShark](src/ReefShark.luau) e [SharkRoute](src/SharkRoute.luau). O cliente interpola as poses em [SharkView](src/SharkView.luau). Edite a armadura em [ReefShark.blend](art/ReefShark.blend) e execute `blender -b raft/art/ReefShark.blend -P raft/art/bake_shark.py` na raiz para atualizar a geometria e as animações em [SharkRig](src/SharkRig.luau). O gerador `raft/art/shark.py` recria a cena original e sobrescreve as edições manuais.

## Chuva e pesca

- A primeira chuva começa entre 65 e 110 segundos de partida, inclusive no primeiro dia. Dura de 45 a 120 segundos e pode acompanhar ilhas, suprimentos ou névoa. Uma tempestade suspende a chuva comum. O som ambiente usa [Rain on Water 2](https://create.roblox.com/store/asset/9112854613/Rain-On-Water-2-SFX).
- Selecione um copo vazio, olhe para o céu e segure **Encher** ou o clique por quatro segundos a céu aberto. Ao baixar a câmera, soltar ou entrar sob cobertura, a coleta é interrompida. Use **Utilidades → Coletor de chuva** com quatro madeiras e três plásticos. Ele guarda até oito doses para a equipe. Aproxime-se com o copo vazio e use **E** ou toque no indicador da água.
- Com a vara na jangada, segure **Pescar** ou o clique e solte para arremessar. Acertar a faixa turquesa melhora as chances de raridades altas. A chuva reduz a espera e também melhora essas chances. Aguarde a boia afundar e aperte **Fisgar** ou clique quando aparecer **!**. Durante a disputa, segure para mover a faixa à direita e solte para voltar à esquerda. Mantenha o peixe dentro da faixa. Use **Q** ou o botão de cancelar para desistir.
- Cada uma das 15 espécies tem modelo, peso, raridade e valor de alimento. O cartão mostra o peso da captura. A mochila agrupa os peixes por espécie e a grelha aceita todos eles. O servidor decide a espécie, o progresso, a captura, o enchimento e o consumo.

## Animação R6

[Angler.blend](art/Angler.blend) contém os 15 clipes editáveis com marcadores e a cena da [prévia](art/Angler.mp4). As chaves incluem tronco, pescoço, ombros, quadris, vara, flexão, manivela, peixe e cauda. A câmera da prévia mostra o movimento no Blender. O Roblox posiciona a boia e calcula o arco de acordo com a distância, as ondas e a posição do jogador.

Na raiz, execute `blender -b raft/art/Angler.blend -P raft/art/bake.py` depois de editar os ossos para atualizar `AnglerClips.luau`. Para recriar a cena a partir das poses em Python, use `blender -b -P raft/art/angler.py`. Este segundo comando substitui a cena e descarta alterações manuais no arquivo. Os modelos nativos de peixe e coletor vêm de `AnglingModels.luau`.

## Primeira viagem

1. Use o gancho ou pegue objetos próximos com **E** ou toque. O primeiro dia tem materiais à deriva e chuva comum. Aproveite os 3min30s para montar uma fonte de água.
2. Abra a mochila com **I** ou com o botão da mochila. Em **Craft → Utilidades**, use duas fibras para fazer uma corda. Escolha **Ferramentas** para a vara de pesca. Mova a ferramenta para um dos seis atalhos e selecione-o.
3. Encha o copo perto da borda com um clique ou **Encher**. Em **Construir → Utilidades**, instale o purificador. Ele recebe o copo com água do mar e uma madeira. Após 18 segundos, recolha a água. Beber ou regar devolve o copo vazio.
4. Pesque com a vara e asse sua captura. A grelha leva 14 segundos e uma madeira por peixe. Selecione o peixe desejado ou deixe a grelha escolher o primeiro da mochila.
5. Nas ilhas, use o machado nas árvores e a picareta nas rochas. Cada árvore ou rocha acaba depois da última coleta. Procure frutas, fibras, madeira e baús. Os feixes de fibra trazem sementes de tomate, cenoura ou melancia. Selecione uma semente e interaja com o canteiro duas vezes para plantar e regar. A colheita devolve uma semente. Preparos e plantações permanecem na jangada durante a viagem.
6. Para proteger as novas fundações, mantenha a lança e o martelo nos atalhos. O martelo repara 48 pontos de uma fundação por madeira. Uma fundação comum tem 100 pontos e uma reforçada tem 220. Se outra peça depende dela ou há alguém em cima, sobra um apoio com 1 ponto até o reparo.
7. Use a bandagem no atalho para recuperar 38 de vida. Para reanimar, chegue a até 8 studs do marcador de um aliado e use **E** ou toque em **Reanimar** com uma bandagem na mochila. O aliado retorna ao convés com 42 de vida e o inventário preservado. Se todos caírem, use **Return to Lobby** para formar uma nova equipe no porto.

O recorde individual conta os dias concluídos com vida durante a participação. A gravação usa UpdateAsync e mantém o maior valor. Se o DataStore estiver indisponível, a tela de resultado informa que a gravação ficou sem confirmação.

## Ajustes de jogo

- [Scavenge](src/Scavenge.luau) reúne consumo, peixes, receitas, cultivos, ferramentas e estágios da ameaça. A dificuldade aumenta nos dias 6, 11 e 21 e continua a progredir depois disso. O ataque às fundações usa um intervalo médio de 78, 60, 48 ou 38 segundos nos primeiros 21 dias, além da busca e da aproximação.
- [BuildRules](src/BuildRules.luau) define encaixes, volumes de colisão, custos de construção, estações e resistência. O convés estável e o casco visual usam a mesma transformação local de cada peça. Os cantos compartilham um arremate que dá lugar ao pilar.
- [DayConfig](src/DayConfig.luau) controla os 210 segundos de cada dia e os 6 segundos de viagem. [WatersConfig](src/WatersConfig.luau) controla os pesos e as recompensas. Cada sorteio exclui o último evento e redistribui os pesos entre os demais.

## Ilhas e eventos

O desembarque ocorre pelo lado oeste da ilha. A jangada se aproxima durante 36 segundos e a terra permanece fixa desde o primeiro instante. O jogador pode nadar até a praia antes da ancoragem. Durante a tempestade, a corrente e a queda de visibilidade dificultam a coleta. Depois de 8 segundos contínuos no mar, o nadador sofre dano até sair.

| Evento | Peso inicial | Durante a viagem |
| --- | ---: | --- |
| Ilha tropical | 28% | As aves anunciam a chegada. A jangada ancora em 36 segundos. As cinco ilhas mantêm as proporções da 1.4.0. |
| Suprimentos | 13% | O mercador oferece um desconto diário. Dois comboios trazem caixas e barris pela esquerda sem aumentar o limite de objetos na água. |
| Tempestade | 13% | Quando a onda aparecer, use o martelo no centro da jangada. Uma madeira reduz o dano da próxima onda para 30%, arredondado para cima. |
| Nevoeiro | 8% | Aproveite as aberturas na névoa e acenda três boias. As duas primeiras dão uma corda cada. A última revela um mapa. |
| Naufrágio | 7% | Siga as bolhas no recife sul. Leia a ordem indicada no baú e ative os três selos. Há seis sequências possíveis. |
| Águas-vivas | 5% | Desvie dos tentáculos. As conchas das grutas dão o dobro de nácar. |
| Mar bioluminescente | 9% | Procure seis estrelas com coral e nácar. A dourada vale três nácares. A chance de peixes raros aumenta. |
| Navio fantasma | 6% | Apague as chamas da proa e do convés. O saque do capitão fica na cabine da popa. |
| Redemoinho | 6% | A força da corrente oscila a cada 30 segundos. Busque os salvados quando a espuma baixar. A carga perto do olho pode render ferro e vidro. |
| Monte Brasa | 5% | Minere obsidiana, desvie das erupções e recolha núcleos de magma. |

O dia 1 fica livre de eventos. Os encontros do Megalodon e do Sea Beast têm prioridade sobre o sorteio comum. As chuvas normais usam uma névoa mais leve que a tempestade. Ambas dispensam blocos de nuvens.

![Emerald Isle, Rocky Haven e Palm Cove no Blender](art/Coasts.jpg)

Da esquerda para a direita, Emerald Isle, Rocky Haven e Palm Cove. Esta imagem mostra a versão anterior dos modelos no Blender com os pontos possíveis de coleta. Cada partida usa uma seleção desses pontos. [Avisos de descoberta no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=9-921).

Para reconstruir os modelos, execute `blender -b -t 3 --python-exit-code 1 -P art/islands.py` em raft. O script atualiza [IslandForms.blend](art/IslandForms.blend) e a tabela Luau. Os vértices e faces de cada terreno estão em [shores.py](art/shores.py). A exportação converte essas faces desenhadas à mão em prismas nativos. As posições ficam em [IslandLayouts](src/IslandLayouts.luau).

## A New Dawn

Cada partida inicia no dia 1 e repete dias de 3min30s com uma viagem de seis segundos entre eles. O aviso aparece no último minuto. Os dez segundos finais têm contagem sonora. Até o fim dos 3min30s, todos podem construir, fabricar e recolher materiais. Quem está na água volta automaticamente durante a transição. A jangada, as construções e os itens armazenados permanecem na partida.

| Período | Segundos de jogo |
| --- | --- |
| Amanhecer | 0–21 |
| Manhã | 21–84 |
| Tarde | 84–147 |
| Pôr do sol | 147–189 |
| Anoitecer | 189–210 |

[Contador e avisos no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=8-903). O cliente interpola as cores nos painéis originais do céu, na iluminação e na água. A sequência de sons de sino é uma adaptação de uma composição original para amostras internas do cliente Roblox. Não exige permissões de um novo áudio externo.

### Arquitetura

- DayConfig reúne tempos e fases. Voyage publica o estado e o instante de início em um único atributo de ReplicatedStorage. Dawn usa o relógio do servidor para conduzir DayHUD, Daylight e VoyageCamera.
- Harvest bloqueia os pedidos de jogo durante a viagem e finaliza capturas reservadas. ReturnCrew consulta a colisão da jangada e reserva posições antes de mover nadadores. A busca avisa no log se faltar espaço físico para alguém.
- DayServer registra os módulos em SeaEvents. Uncharted registra os eventos de exploração. OpenOcean fica disponível para diagnóstico e recuperação de falhas. Ao adicionar um evento, use a assinatura de OpenOcean, registre o módulo em DayServer e inclua o arquivo no gerador. O peso é relativo. A função opcional scale recebe a dificuldade. A duração aceita segundos ou day. Os callbacks executam sem esperas. Coloque objetos efêmeros em ctx.folder e registre conexões ou funções de limpeza em ctx.own. A pasta é exclusiva da rodada. A limpeza nunca percorre a jangada para excluir objetos.
- Os marcadores de TestWaters só podem ser forçados no Studio. No console do servidor do Studio durante Play, use os comandos abaixo individualmente.

```lua
local debugDay = game.ServerScriptService.DayDebug
print(debugDay:Invoke("inspect"))
debugDay:Invoke("length", 80)
debugDay:Invoke("approach", 8)
debugDay:Invoke("island", "PalmCove") -- RockyHaven, EmeraldIsle, Needles ou Sundial
debugDay:Invoke("next")
-- Durante outro dia ativo
debugDay:Invoke("dock") -- atracar já, se estiver em aproximação
print(debugDay:Invoke("reward", "TideChest")) -- simular sem creditar
debugDay:Invoke("weights", {island=35,supply=30,storm=20,fog=15})
debugDay:Invoke("event", "storm") -- island, supply, storm, fog, port, starboard ou open
debugDay:Invoke("film") -- ou next
debugDay:Invoke("length", 210)
```

O comando de evento escolhe a próxima preparação. O marcador de diagnóstico deve sumir na passagem da noite seguinte. Em uma sessão com dois clientes, entre durante a viagem, nade longe da base e teste com um andar superior e o baú aberto. Confira a recuperação da câmera, do toque e do gancho. Verifique o áudio e as cores em um cliente Roblox. Os testes locais simulam a lógica e a projeção e não executam o motor.

## Construção e fabricação

Entre em um servidor novo. Recolha quatro madeiras, abra **Construir**, escolha **Fundações** e mire na água ao lado do convés. As estruturas são compartilhadas e duram a partida inteira, enquanto restar algum sobrevivente. Uma nova partida começa na jangada original.

| Ação | PC | Celular |
| --- | --- | --- |
| Construção | B | Martelo |
| Posicionar | Clique esquerdo | Mire pelo centro e toque em Colocar |
| Girar 90° | R | Girar |
| Mudar andar | + e − na tela | + e − na tela |
| Sair | Esc, Q ou B | Cancelar |
| Desmontar | X e clique na peça | Remover, mire e confirme |
| Abrir porta, baú ou rede | E | Toque na ação próxima |
| Fazer corda | I, Craft, Utilidades | Mochila, Craft, Utilidades |

Verde indica encaixe válido. Amarelo indica que faltam materiais. Vermelho sinaliza posição inválida. O servidor confere também os personagens na área antes de descontar materiais. A mochila permite escolher a quantidade ou fabricar o máximo. Cada folha coletada concede uma fibra.

| Peça | Madeira | Cordas |
| --- | ---: | ---: |
| Fundação | 4 | 0 |
| Piso superior | 3 | 0 |
| Parede | 3 | 0 |
| Meia parede, cerca ou pilar | 2 | 0 |
| Escada | 5 | 0 |
| Telhado inclinado ou plano | 4 | 0 |
| Moldura ou porta | 3 | 0 |
| Baú | 6 | 0 |
| Rede coletora | 4 | 3 |

- A grade mede 8 studs por lado e andar. Pilares se encaixam nos cantos. Paredes e molduras ocupam arestas. A porta exige uma moldura. Para subir, coloque o piso na saída superior da escada e deixe livre o espaço acima dos degraus.
- O baú aceita 12 pilhas. Escolha uma pilha na mochila para depositar ou no baú para retirar. O gancho fica com o jogador. A rede ocupa uma célula da borda. Instale-a no caminho dos objetos, por exemplo ao lado dos barris laranja da jangada. Cada objeto ocupa uma das cinco vagas e o barril mantém o conteúdo original.
- O autor pode remover uma peça enquanto estiver conectado. Ao sair, libera a peça para a tripulação. A remoção devolve metade de cada material, arredondada para baixo. A base inicial é protegida. Esvazie depósitos e redes e remova as peças dependentes antes dos apoios.
- O servidor administra inventários e encaixes em uma fila de eventos sem esperas. A colisão usa o mesmo referencial estável de Deck. Os modelos visuais ficam no Hull local que já navega com as ondas. O servidor envia as mudanças e o estado inicial para quem entra depois.
- [Planejamento no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=7-796). Os 39 modelos editáveis de construção, pesca e coleta ficam em [Structures.blend](art/Structures.blend). Rode `blender -b -t 3 --python-exit-code 1 -P art/structures.py` na pasta raft para regenerar a cena e a tabela Structures.luau.

## O que mudou na 0.2.1

- A distribuição no mar tem como alvo 8 a 11 objetos. A reposição começa longe da jangada. O intervalo, o lado, a velocidade, a distância, o ângulo e a curva variam. O servidor estima a separação durante o percurso antes de criar cada objeto. Barris têm chance de 5% por tentativa válida e um intervalo mínimo de 34 segundos. A carga e o alcance do gancho continuam iguais.
- A mochila tem 24 espaços internos ou 39 com Bigger Backpack, seleção de origem e destino, capacidade e quantidade por pilha. A barra de seis atalhos destaca o item selecionado. Os avisos somam as coletas por material e somem após uma pausa. No celular, os botões mudam conforme a fase do arremesso. Quem está nadando ainda pode recolher itens próximos.
- O [projeto editável no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=2-2) contém as telas, os componentes e as variantes. O fundo simplificado das telas serve para conferir o contraste. O oceano do jogo foi mantido.
- Em uma simulação de 30 minutos por versão, sem coletas, a média caiu de 17,08 para 9,30 itens. Na 0.2.1 apareceram 23 barris em 633 objetos. Esses resultados dependem da sequência aleatória. A simulação usa Lua 5.3, semente 24, com 10 atualizações por segundo.

## Coleta no mar

Cada jogador entra com um gancho de madeira no primeiro atalho. Os recursos são compartilhados no oceano. A mochila é individual e dura até sair do servidor, inclusive em uma reanimação.

| Ação | PC | Celular |
| --- | --- | --- |
| Mirar e carregar | Segure o clique esquerdo, mova o cursor | Aponte a câmera e segure Lançar |
| Arremessar | Solte o clique | Solte o botão |
| Recolher | Clique de novo | Toque em Puxar |
| Cancelar | Q | Toque no símbolo vermelho de cancelar |
| Pegar de perto, inclusive nadando | E | Toque no indicador |
| Selecionar | 1 a 6 | Toque no atalho |
| Abrir a mochila | I | Toque na mochila |

Com a mochila aberta, escolha o item e depois o destino. Pilhas do mesmo tipo se juntam até 50 unidades. Os 24 espaços da mochila e os seis atalhos aceitam trocas. Para equipar o gancho que foi guardado, mova-o para um atalho e selecione esse atalho.

O gancho alcança até 40 studs, carrega em 1,05 s e captura materiais na volta. A capacidade é de três itens comuns, uma caixa ou um barril de três a seis materiais. A coleta direta tem alcance de 7,5 studs. O servidor valida cada ação, reserva cada objeto para um jogador e só credita a carga no final. Se a recompensa inteira de um barril não couber, ele permanece disponível no mar. Os limites de jogo ficam em `src/Scavenge.luau`.

## Modelos

O arquivo [Scavenging.blend](art/Scavenging.blend) contém as duas peças do gancho e dez variantes de recursos. [Scavenging.glb](art/Scavenging.glb) contém a exportação de referência. Para reconstruir a arte, rode `blender -b -t 3 --python-exit-code 1 -P art/kit.py` a partir de raft. Isso recria os dois arquivos e a tabela `src/Forms.luau` a partir das transformações do Blender. Salve edições manuais em outra cópia.

O jogo monta os objetos do mundo com peças nativas a partir da tabela. Os ícones são ilustrações separadas com contorno e fundo transparente. [Icons.blend](art/Icons.blend) contém as camadas em projeção ortográfica. [Icons.json](art/Icons.json) guarda as formas usadas no jogo e no Figma em coordenadas de 64 unidades. Para regerar a cena de ícones e a tabela de execução, rode `blender -b -t 3 --python-exit-code 1 -P art/icons.py` na pasta raft. Isso substitui a cena de ícones e `src/Icons.luau`. A interface usa camadas 2D nativas reaproveitadas, sem câmeras por espaço ou uploads de imagens.

O braço direito R6 recebe poses procedurais por cima do Animator. A corda do gancho e a linha de pesca usam Beam. Os novos efeitos sonoros usam arquivos internos do cliente Roblox.

## Reconstrução

Execute dentro da pasta raft com Python 3.9+ e Lua 5.3+. O gerador sobrescreve o arquivo na raiz do repositório. Guarde edições manuais do Studio separadamente.

```sh
python3 build.py
python3 tests/verify.py
lua tests/motion.lua
lua tests/ocean.lua
lua tests/current.lua
lua tests/spray.lua 30
lua tests/harvest.lua
lua tests/harvest.lua profile
lua tests/pack.lua
lua tests/building.lua
lua tests/placement.lua
lua tests/voyage.lua
lua tests/waters.lua
lua tests/survival.lua
lua tests/angler.lua
lua tests/refinement.lua
lua tests/shark.lua
lua tests/harvest.lua profile supply
lua tests/rescue.lua
python3 tests/framing.py
```

Os testes de interface usam eventos e medidas simulados. Verifique fontes, recortes de tela, toque e desempenho em um cliente Roblox.

## Mar e movimento

O servidor cria um único volume de água, sem fundo sólido. A iluminação usa o estilo Soft do Roblox. A água usa a cor do Terrain e os reflexos das ondas. A variação de cor usa faixas suaves e alongadas de turquesa, água-marinha e azul profundo. Elas desaparecem ao mergulhar. Os respingos laterais usam 30 gotas 3D reutilizadas localmente, sem colisão. Cada grupo começa fora dos barris. As gotas se alongam no lançamento, arredondam no alto e encolhem na queda. O código calcula a altura da água na saída e na chegada de cada gota.

O script Current aplica uma corrente de até 4,6 studs/s na direção das tábuas que passam pela jangada. A corrente aumenta ao longo de 0,38 s ao começar a nadar, contorna a proa e perde força quando o jogador nada de volta perto da borda. O controle atua em um único eixo horizontal. A velocidade de nado usada no cálculo segue a [documentação do Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid/Swimming). O servidor mantém o resgate anterior se o jogador ultrapassar o limite de 56 studs ou mergulhar demais.

O Terrain desenha toda a água. Sailing, HaulView e SeaLife usam o mesmo relógio para estimar a altura da superfície. A fórmula aproxima as dimensões das ondas [observadas no DevForum](https://devforum.roblox.com/t/sampling-terrain-water-height-at-any-position/1239132). A fase real do renderizador pode divergir, especialmente quando a qualidade gráfica muda. A estimativa só afeta a apresentação.

O casco responde a quatro pontos da água com uma pequena defasagem. O piso de colisão permanece fixo. No gerador, a jangada, o spawn e a câmera avançam juntos 4,5 studs em Z para afastar o centro do casco da linha de amplitude nula da aproximação.

## Teste no Roblox

- Construa fundações ao redor da base, teste o gancho na extensão e tente remover uma fundação que sustenta outra. Confira portas, subida da escada, alinhamento de pisos e prévia nas quatro rotações.
- Com dois jogadores, abra o mesmo baú e tente retirar a mesma pilha. Teste a rede cheia, a mochila cheia e a entrada em uma partida com estruturas existentes. Verifique a leitura da interface nas duas orientações do celular.

- Entre num servidor novo e confira o mar com gráficos baixos e altos. A prévia do Studio é substituída pelo Terrain ao iniciar.
- Com a câmera baixa e depois vista de cima, observe o arco das gotas brancas e azuis junto aos barris dos dois lados. Afaste a câmera e confira se os grupos continuam visíveis sem formar linhas contínuas. Mergulhe e confira se a cor de superfície e os respingos somem, se o mar está livre de terreno sólido e se os efeitos voltam ao emergir.
- Aguarde um minuto. As gaivotas devem cruzar o céu e sumir por um tempo. Confira o horizonte dando uma volta completa com a câmera.
- Confira se os materiais passam pelos dois lados sem atravessar o convés. Teste um lançamento curto e outro longo, inclusive quando dois objetos passarem próximos. Puxe um barril e confira o total recebido.
- Teste com dois jogadores tentando pegar o mesmo item. Verifique o cancelamento no ar, o recolhimento vazio, a saída de um jogador durante a captura e a recuperação de uma carga que não coube na mochila.
- Em PC e celular, confira o braço R6, a corda, os sons, os atalhos, a área de toque perto do salto e o tempo de quadro com o inventário aberto e fechado.
- Pule da lateral, solte os controles por três segundos e observe a jangada se afastar. Nade de volta e pule na borda. Confira se o personagem fica parado no convés ao soltar os controles.
- Repita pela proa, pela traseira e depois de renascer. Confira também o nado vertical. Os testes em Lua medem os alvos de velocidade e as trajetórias das gotas. A resposta do motor físico e a aparência precisam ser avaliadas no Roblox.
