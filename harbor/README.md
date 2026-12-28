# 4 Weeks on a Raft • The Harbor 0.6.0

Execute na raiz do repositório com Python 3. O arquivo original 0.5.1 continua intacto.

- `python3 harbor/survival.py` gera Survival.rbxlx para 114663547468277. A transformação exige os trechos exatos da 0.5.1.
- `python3 harbor/lobby.py` gera Lobby.rbxlx para 8505391483. O modelo nativo do barco vem do Blender (`blender -b -P harbor/skiff.py` para regenerar).
- `python3 harbor/check.py` confere as Places e compila os scripts se luau-compile estiver no PATH.
- No GitHub Actions, The Harbor permite republicar survival ou lobby individualmente. No Studio, use Publish to Roblox As e selecione a Place indicada acima na experiência 10795128460. Não troque os destinos.
- Para música, importe o áudio original em Creator Hub, autorize o uso na experiência e informe o ID numérico em ReplicatedStorage.HarborMusic.Value no lobby ou substitua o 0 de HarborMusic em lobby.py antes de republicar.
- Se a Place inicial for a sobrevivência, o servidor público encaminha os jogadores ao porto. Somente servidores reservados com lista autorizada iniciam personagens fora do Studio.
- Valide no aplicativo Roblox com dois jogadores. Crie uma sala privada, troque o líder, saia e reentre, embarque e confira Dia 1. Teste também sala solo e outra equipe simultânea. Valide resgate com bandagem, derrota, retorno, recorde e ranking após 120 segundos. Confira lotação mínima de 5 na sobrevivência e de preferência 25 no lobby.
