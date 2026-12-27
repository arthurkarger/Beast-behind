# 4 Weeks on a Raft · 0.1.3

O arquivo publicado é [4WeeksOnARaft_0.1.3.rbxlx](../4WeeksOnARaft_0.1.3.rbxlx). Esta pasta contém a fonte do mapa. O fluxo da main envia o arquivo ao Place 114663547468277 quando o mapa ou o fluxo muda.

## Reconstrução

Execute dentro da pasta raft com Python 3.9+ e Lua 5.3+. O gerador sobrescreve o arquivo na raiz do repositório. Guarde edições manuais do Studio separadamente.

```sh
python3 build.py
python3 tests/verify.py
lua tests/motion.lua
```

## Teste no Roblox

- No modo Play, a prévia do Studio dá lugar à água do Terrain. Confira o tom azul, a ondulação baixa e os reflexos com gráficos baixos e altos.
- Gire a câmera e afaste o zoom. O céu deve se misturar à névoa sem revelar os cantos do mapa.
- Observe a espuma junto aos barris. As faixas devem se abrir e desaparecer atrás da jangada. Os reflexos curtos devem passar no mesmo sentido.
- Mergulhe e volte à superfície. A espuma deve desaparecer sob a água e retornar quando a câmera emergir. Confira o retorno à jangada e a colisão do deck.
- Observe as gaivotas planando e batendo as asas. Os grupos passam em alturas diferentes.
- As sombras dos cardumes devem cruzar a corrente e desaparecer aos poucos. São silhuetas vistas da superfície.
- Tábuas, galhos e pedaços de caixote devem passar pelos lados com a corrente. São decorativos e não têm colisão nem coleta.
