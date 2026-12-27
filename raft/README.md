# 4 Weeks on a Raft · 0.2.0

O arquivo publicado é [4WeeksOnARaft_0.2.0.rbxlx](../4WeeksOnARaft_0.2.0.rbxlx). Esta pasta contém a fonte do mapa. O fluxo da main envia o arquivo ao Place 114663547468277 quando o mapa ou o fluxo muda.

## Ocean Scavenging

Cada jogador entra com um Wooden Hook no primeiro atalho. Os recursos são compartilhados no oceano. A mochila é individual e dura até sair do servidor, inclusive ao renascer.

| Ação | PC | Celular |
| --- | --- | --- |
| Mirar e carregar | Segure o clique esquerdo, mova o cursor | Aponte a câmera e segure Lançar |
| Arremessar | Solte o clique | Solte o botão |
| Recolher | Clique de novo | Toque em Puxar |
| Cancelar | Q | Toque em × |
| Pegar de perto, inclusive nadando | E | Toque em Pegar |
| Selecionar | 1 a 6 | Toque no atalho |
| Abrir a mochila | B | Toque na mochila |

Com a mochila aberta, escolha o item e depois o destino. Pilhas do mesmo tipo se juntam até 50 unidades. Os 24 espaços da mochila e os seis atalhos aceitam trocas. Para equipar o gancho que foi guardado, mova-o para um atalho e selecione esse atalho.

O gancho alcança até 40 studs, carrega em 1,05 s e captura materiais na volta. A capacidade é de três itens comuns ou um barril de três a seis materiais. A coleta direta tem alcance de 7,5 studs. O servidor valida cada ação, reserva cada objeto para um jogador e só credita a carga no final. Se a recompensa inteira de um barril não couber, ele permanece disponível no mar. Os limites de jogo ficam em `src/Scavenge.luau`.

## Modelos

O arquivo [Scavenging.blend](art/Scavenging.blend) contém as duas peças do gancho e dez variantes de recursos. [Scavenging.glb](art/Scavenging.glb) contém a exportação de referência. Para reconstruir a arte, rode `blender -b -t 3 --python-exit-code 1 -P art/kit.py` a partir de raft. Isso recria os dois arquivos e a tabela `src/Forms.luau` a partir das transformações do Blender. Salve edições manuais em outra cópia.

O jogo usa peças nativas montadas a partir dessa tabela e reutiliza os mesmos modelos nos ícones dos atalhos e da mochila. Não requer permissões de meshes privadas. O braço direito R6 recebe poses procedurais por cima do Animator. A corda é um Beam somente do gancho. Os novos efeitos sonoros usam arquivos internos do cliente Roblox.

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
```

## Mar e movimento

O servidor cria um único volume de água, sem fundo sólido. A iluminação usa o estilo Soft do Roblox. A cor varia com partículas horizontais em tons de azul e turquesa. Os respingos laterais usam 30 gotas 3D reutilizadas localmente, sem colisão. Cada grupo começa fora dos barris. As gotas se alongam no lançamento, arredondam no alto e encolhem na queda. O código calcula a altura da água na saída e na chegada de cada gota.

O script Current aplica uma corrente de até 4,6 studs/s na direção das tábuas que passam pela jangada. A corrente aumenta ao longo de 0,38 s ao começar a nadar, contorna a proa e perde força quando o jogador nada de volta perto da borda. O controle atua em um único eixo horizontal. A velocidade de nado usada no cálculo segue a [documentação do Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid/Swimming). O servidor mantém o resgate anterior se o jogador ultrapassar o limite de 56 studs ou mergulhar demais.

O Terrain desenha toda a água. Sailing, HaulView e SeaLife usam o mesmo relógio para estimar a altura da superfície. A fórmula aproxima as dimensões das ondas [observadas no DevForum](https://devforum.roblox.com/t/sampling-terrain-water-height-at-any-position/1239132). A fase real do renderizador pode divergir, especialmente quando a qualidade gráfica muda. A estimativa só afeta a apresentação.

O casco responde a quatro pontos da água com uma pequena defasagem. O piso de colisão permanece fixo. No gerador, a jangada, o spawn e a câmera avançam juntos 4,5 studs em Z para afastar o centro do casco da linha de amplitude nula da aproximação.

## Teste no Roblox

- Entre num servidor novo e confira o mar com gráficos baixos e altos. A prévia do Studio é substituída pelo Terrain ao iniciar.
- Com a câmera baixa e depois vista de cima, observe o arco das gotas brancas e azuis junto aos barris dos dois lados. Afaste a câmera e confira se os grupos continuam visíveis sem formar linhas contínuas. Mergulhe e confira se a cor de superfície e os respingos somem, se o mar está livre de terreno sólido e se os efeitos voltam ao emergir.
- Aguarde um minuto. As gaivotas devem cruzar o céu e sumir por um tempo. Confira o horizonte dando uma volta completa com a câmera.
- Confira se os materiais passam pelos dois lados sem atravessar o convés. Tente alcançar uma fileira de três objetos. Puxe um barril e confira o total recebido.
- Teste com dois jogadores tentando pegar o mesmo item. Verifique o cancelamento no ar, o recolhimento vazio, a saída de um jogador durante a captura e a recuperação de uma carga que não coube na mochila.
- Em PC e celular, confira o braço R6, a corda, os sons, os atalhos, a área de toque perto do salto e o tempo de quadro com o inventário aberto e fechado.
- Pule da lateral, solte os controles por três segundos e observe a jangada se afastar. Nade de volta e pule na borda. Confira se o personagem fica parado no convés ao soltar os controles.
- Repita pela proa, pela traseira e depois de renascer. Confira também o nado vertical. Os testes em Lua medem os alvos de velocidade e as trajetórias das gotas. A resposta do motor físico e a aparência precisam ser avaliadas no Roblox.
