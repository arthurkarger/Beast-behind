# 4 Weeks on a Raft · 0.1.6

O arquivo publicado é [4WeeksOnARaft_0.1.6.rbxlx](../4WeeksOnARaft_0.1.6.rbxlx). Esta pasta contém a fonte do mapa. O fluxo da main envia o arquivo ao Place 114663547468277 quando o mapa ou o fluxo muda.

## Reconstrução

Execute dentro da pasta raft com Python 3.9+ e Lua 5.3+. O gerador sobrescreve o arquivo na raiz do repositório. Guarde edições manuais do Studio separadamente.

```sh
python3 build.py
python3 tests/verify.py
lua tests/motion.lua
lua tests/ocean.lua
```

## Mar e movimento

O servidor cria um único volume de água, sem fundo sólido. A iluminação usa o estilo Soft do Roblox. A cor varia com partículas horizontais em tons de azul e turquesa. A espuma acompanha a altura das ondas por menos de um segundo após se soltar do casco. Os respingos descrevem um arco curto quando a onda sobe contra os barris.

O Terrain desenha toda a água. Os dois scripts locais usam o mesmo relógio para estimar a altura da superfície. A fórmula aproxima as dimensões das ondas [observadas no DevForum](https://devforum.roblox.com/t/sampling-terrain-water-height-at-any-position/1239132). A fase real do renderizador pode divergir, especialmente quando a qualidade gráfica muda. A estimativa só afeta a apresentação.

O casco responde a quatro pontos da água com uma pequena defasagem. O piso de colisão permanece fixo. No gerador, a jangada, o spawn e a câmera avançam juntos 4,5 studs em Z para afastar o centro do casco da linha de amplitude nula da aproximação.

## Teste no Roblox

- Entre num servidor novo e confira o mar com gráficos baixos e altos. A prévia do Studio é substituída pelo Terrain ao iniciar.
- Com a câmera perto dos barris, observe a espuma sair em pequenos grupos. Mergulhe e confira se a cor de superfície e os respingos somem, se o mar está livre de terreno sólido e se os efeitos voltam ao emergir.
- Aguarde um minuto. As gaivotas devem cruzar o céu e sumir por um tempo. Confira o horizonte dando uma volta completa com a câmera.
- Compare a reação das tábuas e da jangada às ondas. Galhos, tábuas e pedaços de caixa são decorativos, sem colisão ou coleta.
- Ande até os cantos da jangada, pule e nade de volta. O movimento visual do casco não deve deslocar o jogador.
