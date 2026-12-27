# 4 Weeks on a Raft · 0.1.1

O arquivo publicado é [4WeeksOnARaft_0.1.1.rbxlx](../4WeeksOnARaft_0.1.1.rbxlx). Esta pasta é a fonte do mapa. Os scripts do jogo anterior na raiz do repositório não entram na compilação.

Para reconstruir a partir desta pasta, execute com Python 3.9 ou mais recente

```sh
python3 build.py ../4WeeksOnARaft_0.1.1.rbxlx
python3 tests/verify.py ../4WeeksOnARaft_0.1.1.rbxlx
lua tests/motion.lua
```

O último teste usa Lua 5.3+. O gerador substitui o destino. Salve mudanças manuais do Studio separadamente. Um push na main com alterações no arquivo de lugar ou no fluxo de publicação envia o mapa ao Place 114663547468277.

## Teste visual

Ao pressionar Play, a superfície de prévia dá lugar ao oceano animado. Os painéis do céu usam gradientes locais e acompanham a posição da câmera. Gire 360° e confira as junções, o sol quadrado e o horizonte. Compare a espuma vista do deck e com o zoom afastado. Pule na água e suba de volta. O deck, o suporte a R6, o limite de nado e os sons permanecem como na versão anterior.
