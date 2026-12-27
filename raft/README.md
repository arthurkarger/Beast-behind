# 4 Weeks on a Raft · 0.1.8

O arquivo publicado é [4WeeksOnARaft_0.1.8.rbxlx](../4WeeksOnARaft_0.1.8.rbxlx). Esta pasta contém a fonte do mapa. O fluxo da main envia o arquivo ao Place 114663547468277 quando o mapa ou o fluxo muda.

## Reconstrução

Execute dentro da pasta raft com Python 3.9+ e Lua 5.3+. O gerador sobrescreve o arquivo na raiz do repositório. Guarde edições manuais do Studio separadamente.

```sh
python3 build.py
python3 tests/verify.py
lua tests/motion.lua
lua tests/ocean.lua
lua tests/current.lua
lua tests/spray.lua 30
```

## Mar e movimento

O servidor cria um único volume de água, sem fundo sólido. A iluminação usa o estilo Soft do Roblox. A cor varia com partículas horizontais em tons de azul e turquesa. Os respingos laterais usam 30 gotas 3D reutilizadas localmente, sem colisão. Cada grupo começa fora dos barris. As gotas se alongam no lançamento, arredondam no alto e encolhem na queda. O código calcula a altura da água na saída e na chegada de cada gota.

O script Current aplica uma corrente de até 4,6 studs/s na direção das tábuas que passam pela jangada. A corrente aumenta ao longo de 0,38 s ao começar a nadar, contorna a proa e perde força quando o jogador nada de volta perto da borda. O controle atua em um único eixo horizontal. A velocidade de nado usada no cálculo segue a [documentação do Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid/Swimming). O servidor mantém o resgate anterior se o jogador ultrapassar o limite de 56 studs ou mergulhar demais.

O Terrain desenha toda a água. Sailing e SeaLife usam o mesmo relógio para estimar a altura da superfície. A fórmula aproxima as dimensões das ondas [observadas no DevForum](https://devforum.roblox.com/t/sampling-terrain-water-height-at-any-position/1239132). A fase real do renderizador pode divergir, especialmente quando a qualidade gráfica muda. A estimativa só afeta a apresentação.

O casco responde a quatro pontos da água com uma pequena defasagem. O piso de colisão permanece fixo. No gerador, a jangada, o spawn e a câmera avançam juntos 4,5 studs em Z para afastar o centro do casco da linha de amplitude nula da aproximação.

## Teste no Roblox

- Entre num servidor novo e confira o mar com gráficos baixos e altos. A prévia do Studio é substituída pelo Terrain ao iniciar.
- Com a câmera baixa e depois vista de cima, observe o arco das gotas brancas e azuis junto aos barris dos dois lados. Afaste a câmera e confira se os grupos continuam visíveis sem formar linhas contínuas. Mergulhe e confira se a cor de superfície e os respingos somem, se o mar está livre de terreno sólido e se os efeitos voltam ao emergir.
- Aguarde um minuto. As gaivotas devem cruzar o céu e sumir por um tempo. Confira o horizonte dando uma volta completa com a câmera.
- Compare a reação das tábuas e da jangada às ondas. Galhos, tábuas e pedaços de caixa são decorativos, sem colisão ou coleta.
- Pule da lateral, solte os controles por três segundos e observe a jangada se afastar. Nade de volta e pule na borda. Confira se o personagem fica parado no convés ao soltar os controles.
- Repita pela proa, pela traseira e depois de renascer. Confira também o nado vertical. Os testes em Lua medem os alvos de velocidade e as trajetórias das gotas. A resposta do motor físico e a aparência precisam ser avaliadas no Roblox.
