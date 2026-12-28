# 4 Weeks on a Raft · 0.6.0

O arquivo publicado é [4WeeksOnARaft_0.6.0.rbxlx](../4WeeksOnARaft_0.6.0.rbxlx). Esta pasta contém a fonte do mapa. O fluxo da main envia o arquivo ao Place 114663547468277 quando o mapa ou o fluxo muda.

## Survival Instinct

**Pode nadar até a ilha assim que ela aparecer.** A jangada percorre 142 studs em 36 segundos e freia perto da praia. A ilha fica parada, com colisão e coleta ativas. Se você ainda estiver em terra ou na água ao entardecer, o retorno acontece durante a transição. A ilha só é removida depois desse retorno.

Use **E** ou toque na ação junto ao objeto. A tecla F também funciona. Só aparece um alvo de cada vez. Mirar ajuda a escolher entre objetos próximos. A etiqueta mede 116 × 28 pixels, com área de toque de 116 × 48. O [estudo de interface no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=11-958) mostra os ícones, as barras e a janela de pesca.

### Primeiros dias

1. Recolha madeira, fibras, plástico e sucata. Abra a mochila e use **Fabricar** para trançar uma corda com duas fibras. Faça a vara com três madeiras e uma corda. Se ela estiver na mochila, mova-a para um dos seis atalhos e selecione-o.
2. Na jangada, mire em água livre e clique ou toque em **Pescar**. Espere a mordida e puxe quando o cursor estiver na faixa verde. Q ou o botão de cancelar solta a linha. No nevoeiro e na tempestade cresce a chance de peixes maiores.
3. Em **Construir → Utilidades**, coloque a grelha e o purificador no piso. Cada uso consome uma madeira. O purificador capta água do mar automaticamente. Para assar um peixe específico, selecione-o. Sem seleção de peixe, a grelha usa o primeiro peixe cru na mochila.
4. Interaja de novo quando aparecer **Recolher**. Qualquer tripulante pode buscar o resultado. Se não couber, o item fica na estação. Coma ou beba pela mochila ou selecione o atalho e clique ou toque no botão de ação.

| Estação | Materiais de construção | Tempo por uso |
| --- | --- | --- |
| Grelha | 4 madeiras e 2 sucatas | 14 s |
| Purificador | 4 madeiras e 3 plásticos | 18 s |

| Consumo | Saciedade | Hidratação |
| --- | ---: | ---: |
| Coco | 12 | 24 |
| Manga | 22 | 10 |
| Água potável | 0 | 42 |
| Sardinha assada | 32 | 0 |
| Pargo assado | 43 | 0 |
| Atum assado | 56 | 0 |

Cada jogador começa com 100 de saciedade e hidratação. A saciedade cai um ponto a cada 8 segundos e a hidratação a cada 6 segundos, ou 7 durante tempestades. Na água o consumo sobe 35%. Abaixo de 21 há um aviso. Com qualquer barra vazia o jogador perde vida. Com as duas em 55 ou mais a vida se recupera. O desgaste para durante a transição. Quem renasce mantém o inventário da sessão e volta com 70 nos dois medidores.

### Navegação e testes

O servidor cria uma única ilha ancorada no espaço do dia. O atributo Course do convés sincroniza origem, duração e horário com os clientes. Os volumes de colisão e o ponto de renascimento estão soldados ao convés. A corrente simulada de mar aberto é desligada durante o evento. O servidor reserva o trajeto para impedir a construção dentro da costa. Na transição, o grupo volta a bordo antes que o servidor recoloque a jangada e os passageiros na origem, sob o escurecimento da câmera.

No Studio, force cada variante com os comandos abaixo. Em dois clientes, pule na água antes da atracação, suba na praia e pegue uma fruta enquanto o outro jogador continua no convés. Confira a estabilidade ao saltar, andar em pisos superiores e entrar no servidor durante a aproximação. Teste a pesca antes e depois de atracar e dispute a mesma refeição. Confira ainda a passagem de dia com alguém na ilha e o retorno da câmera.

## Uncharted Waters

O servidor sorteia um acontecimento por dia, inclusive no primeiro. Se o mesmo evento ocorrer por dois dias seguidos, o próximo sorteio o exclui e mantém os pesos relativos dos demais. Os pesos, as variantes, a densidade e as recompensas ficam em [WatersConfig](src/WatersConfig.luau).

| Evento | Peso inicial | Durante a viagem |
| --- | ---: | --- |
| Tropical Island | 35% | Em 36 segundos a jangada reduz a velocidade e para junto à praia. Use E ou toque na ação para recolher madeira, fibra, mangas e cocos e abrir um ou dois tesouros. |
| Supply Waters | 30% | Há mais objetos flutuando. Caixas e barris podem ser capturados pelo gancho, à mão ou pelas redes. As caixas rendem de três a cinco materiais e podem conter corda, água ou manga. |
| Ocean Storm | 20% | Entram nuvens, vento, chuva e raios distantes. Os materiais comuns ficam mais escassos. |
| Lost in the Fog | 15% | O nevoeiro encurta a visão das cargas. Algumas caixas passam em grupos. |

![Estudo das três ilhas no Blender](art/Coasts.jpg)

Da esquerda para a direita, Emerald Isle, Rocky Haven e Palm Cove. Esta imagem mostra os modelos no Blender com os pontos possíveis de coleta. Cada partida usa uma seleção desses pontos. [Avisos de descoberta no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=9-921).

Para reconstruir os modelos, execute `blender -b -t 3 --python-exit-code 1 -P art/islands.py` em raft. O script atualiza [IslandForms.blend](art/IslandForms.blend) e a tabela Luau. As posições ficam em [IslandLayouts](src/IslandLayouts.luau).

## A New Dawn

Cada servidor inicia no dia 1 e repete dias de cinco minutos com uma viagem de seis segundos entre eles. O aviso aparece no último minuto. Os dez segundos finais têm contagem sonora. Até o fim dos cinco minutos, todos podem construir, fabricar e recolher materiais. Quem está na água volta automaticamente durante a transição. A jangada, as construções e os itens armazenados permanecem na partida.

| Período | Segundos de jogo |
| --- | --- |
| Amanhecer | 0–30 |
| Manhã | 30–120 |
| Tarde | 120–210 |
| Pôr do sol | 210–270 |
| Anoitecer | 270–300 |

[Contador e avisos no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=8-903). O cliente interpola as cores nos painéis originais do céu, na iluminação e na água. A sequência de sons de sino é uma adaptação de uma composição original para amostras internas do cliente Roblox. Não exige permissões de um novo áudio externo.

### Arquitetura

- DayConfig reúne tempos e fases. Voyage publica o estado e o instante de início em um único atributo de ReplicatedStorage. Dawn usa o relógio do servidor para conduzir DayHUD, Daylight e VoyageCamera.
- Harvest bloqueia os pedidos de jogo durante a viagem e finaliza capturas reservadas. ReturnCrew consulta a colisão da jangada e reserva posições antes de mover nadadores. A busca avisa no log se faltar espaço físico para alguém.
- DayServer registra os módulos em SeaEvents. Uncharted registra os quatro eventos. OpenOcean fica disponível para diagnóstico e recuperação de falhas. Ao adicionar um evento, use a assinatura de OpenOcean, registre o módulo em DayServer e inclua o arquivo no gerador. O peso é relativo. A função opcional scale recebe a dificuldade. A duração aceita segundos ou day. Os callbacks executam sem esperas. Coloque objetos efêmeros em ctx.folder e registre conexões ou funções de limpeza em ctx.own. A pasta é exclusiva da rodada. A limpeza nunca percorre a jangada para excluir objetos.
- Os marcadores de TestWaters só podem ser forçados no Studio. No console do servidor do Studio durante Play, use os comandos abaixo individualmente.

```lua
local debugDay = game.ServerScriptService.DayDebug
print(debugDay:Invoke("inspect"))
debugDay:Invoke("length", 80)
debugDay:Invoke("approach", 8)
debugDay:Invoke("island", "PalmCove") -- RockyHaven ou EmeraldIsle
debugDay:Invoke("next")
-- Durante outro dia ativo
debugDay:Invoke("dock") -- atracar já, se estiver em aproximação
print(debugDay:Invoke("reward", "TideChest")) -- simular sem creditar
debugDay:Invoke("weights", {island=35,supply=30,storm=20,fog=15})
debugDay:Invoke("event", "storm") -- island, supply, storm, fog, port, starboard ou open
debugDay:Invoke("film") -- ou next
debugDay:Invoke("length", 300)
```

O comando de evento escolhe a próxima preparação. O marcador de diagnóstico deve sumir na passagem da noite seguinte. Em uma sessão com dois clientes, entre durante a viagem, nade longe da base e teste com um andar superior e o baú aberto. Confira a recuperação da câmera, do toque e do gancho. Verifique o áudio e as cores em um cliente Roblox. Os testes locais simulam a lógica e a projeção e não executam o motor.

## Construção e fabricação

Entre em um servidor novo. Recolha quatro madeiras, abra **Construir**, escolha **Fundações** e mire na água ao lado do convés. As estruturas são compartilhadas e duram a partida inteira, inclusive depois de morrer ou sair. Uma nova partida começa na jangada original.

| Ação | PC | Celular |
| --- | --- | --- |
| Construção | B | Martelo |
| Posicionar | Clique esquerdo | Mire pelo centro e toque em Colocar |
| Girar 90° | R | Girar |
| Mudar andar | + e − na tela | + e − na tela |
| Sair | Esc, Q ou B | Cancelar |
| Desmontar | X e clique na peça | Remover, mire e confirme |
| Abrir porta, baú ou rede | E | Toque na ação próxima |
| Fazer corda | I, Fabricar | Mochila, Fabricar |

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
- [Planejamento no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=7-796). Os 19 modelos editáveis de construção, pesca e coleta ficam em [Structures.blend](art/Structures.blend). Rode `blender -b -t 3 --python-exit-code 1 -P art/structures.py` na pasta raft para regenerar a cena e a tabela Structures.luau.

## O que mudou na 0.2.1

- A distribuição no mar tem como alvo 8 a 11 objetos. A reposição começa longe da jangada. O intervalo, o lado, a velocidade, a distância, o ângulo e a curva variam. O servidor estima a separação durante o percurso antes de criar cada objeto. Barris têm chance de 5% por tentativa válida e um intervalo mínimo de 34 segundos. A carga e o alcance do gancho continuam iguais.
- A mochila tem 24 espaços, seleção de origem e destino, capacidade e quantidade por pilha. A barra de seis atalhos destaca o item selecionado. Os avisos somam as coletas por material e somem após uma pausa. No celular, os botões mudam conforme a fase do arremesso. Quem está nadando ainda pode recolher itens próximos.
- O [projeto editável no Figma](https://www.figma.com/design/iaCFgKOUiEvuWh9DwSzn6s?node-id=2-2) contém as telas, os componentes e as variantes. O fundo simplificado das telas serve para conferir o contraste. O oceano do jogo foi mantido.
- Em uma simulação de 30 minutos por versão, sem coletas, a média caiu de 17,08 para 9,30 itens. Na 0.2.1 apareceram 23 barris em 633 objetos. Esses resultados dependem da sequência aleatória. A simulação usa Lua 5.3, semente 24, com 10 atualizações por segundo.

## Coleta no mar

Cada jogador entra com um gancho de madeira no primeiro atalho. Os recursos são compartilhados no oceano. A mochila é individual e dura até sair do servidor, inclusive ao renascer.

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

O jogo monta os objetos do mundo com peças nativas a partir da tabela. Os 24 ícones são ilustrações separadas com contorno e fundo transparente. [Icons.blend](art/Icons.blend) contém as camadas em projeção ortográfica. [Icons.json](art/Icons.json) guarda as formas usadas no jogo e no Figma em coordenadas de 64 unidades. Para regerar a cena de ícones e a tabela de execução, rode `blender -b -t 3 --python-exit-code 1 -P art/icons.py` na pasta raft. Isso substitui a cena de ícones e `src/Icons.luau`. A interface usa camadas 2D nativas reaproveitadas, sem câmeras por espaço ou uploads de imagens.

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
