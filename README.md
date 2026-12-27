# BEAST BEHIND

Protótipo privado Roblox — teste de publicação 0.0.1.

## Desenvolvimento sem Studio
- Rojo 7.6.1 converte `default.project.json` e `src/` em um arquivo .rbxl.
- GitHub Actions compila e publica no mapa de teste em pushes na branch main; também permite execução manual.
- A chave Open Cloud fica somente no secret `ROBLOX_API_KEY` (permissão universe-places:write restrita à experiência).
- Universo: 10795128460; local: 114663547468277.
- A publicação cria uma nova versão do local existente; não altera a visibilidade da experiência.
- O nome da experiência deve ser alterado no Creator Dashboard, se desejado.

## Recuperação do mapa anterior
No Creator Dashboard, abra a experiência Blox Beasts > Configurações > Locais > local principal > Histórico de versões. Selecione a versão anterior à primeira publicação de BEAST BEHIND. Restaurar cria nova versão; a versão restaurada pode precisar de publicação separada pelo Roblox Studio. Não exclua o local nem seu histórico. O arquivo binário original do Blox Beasts não está neste repositório.

Cada build bem-sucedida também guarda o novo .rbxl como artefato por 30 dias.

## Teste
Abra https://www.roblox.com/games/114663547468277 com a conta proprietária. Deve aparecer uma sala com chão escuro, paredes e uma placa verde BEAST BEHIND / PUBLISH TEST 0.0.1. Verifique spawn e movimentação no celular.

## Build local (opcional)
```sh
rokit install
rojo build default.project.json --output BeastBehind.rbxl
```
