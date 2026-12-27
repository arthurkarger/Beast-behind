# BEAST BEHIND 0.2.0

Prévia privada com cinco terminais no Baseplate. A branch `feature/0.2.0-hacking-animation` compila o lugar sem publicar. O envio ao Roblox continua restrito à main, após aprovação visual e integração.

| Ação | PC | Celular |
| --- | --- | --- |
| Mover e cancelar a interação | WASD | Joystick |
| Câmera | Arrastar com botão direito ou mover o mouse em primeira pessoa | Arrastar à direita |
| Olhar para trás | Segurar Q | Girar a câmera |
| Correr | Segurar Shift | CORRER |
| Agachar ou levantar | C | AGACHAR ou LEVANTAR |
| Pular e transpor | Espaço | PULAR |
| Iniciar ou cancelar | E | HACKEAR ou CANCELAR |
| Teste de habilidade | Espaço | TOCAR no círculo |
| Mudar de perfil | T ou botão superior | Botão superior |

Em primeira pessoa no PC, segure Alt esquerdo para liberar o cursor. O modo Normal anda a 12, corre a 22 e agacha a 8 studs/s. O Perseguidor anda a 14, corre a 25,3 e não pode agachar nem hackear. Os parâmetros de movimento ficam em `src/shared/Motion.luau`. A travessia por pulo continua disponível para obstáculos com a tag VaultRail. O Baseplate desta versão não tem obstáculos de treino.

## Terminais

Aproxime-se pela frente, em pé, e solte a direção para ocupar uma das três posições. O servidor valida distância, orientação, perfil e atividade. Mover-se, morrer, desconectar ou trocar para Perseguidor libera a vaga. Cada computador mantém o progresso até o servidor fechar.

O tempo individual é de 60 segundos. Duas pessoas avançam a 1,7 vez a velocidade base e três a 2,2 vezes. Cada um recebe testes independentes. A faixa branca mantém o progresso. A verde acrescenta dois pontos. Um erro ou tempo esgotado desconta cinco pontos, pausa o grupo por dois segundos e marca o computador para os perseguidores durante cinco segundos. Uma pausa cancela os testes simultâneos da estação. Os parâmetros ficam em `src/shared/Hacking.luau`.

Os sons de interface e teclado são adaptações curtas de amostras do cliente Roblox. Confirmar disponibilidade e volume no aparelho. O quinto computador encerra somente o objetivo. Para repetir o teste completo, entre em um servidor novo.

## Animação e visualizador

As sequências de poses em `src/client/Clips` separam locomoção, perseguidor, salto e terminal. Os tempos vão de zero a um. Os canais representam a rotação XYZ do tronco, os deslocamentos vertical e longitudinal, os ângulos da cabeça, o balanço e a abertura de cada braço, o balanço e a elevação dos pés e o deslocamento lateral do tronco. As rotações são expressas em graus e as distâncias em studs. Rig interpola os canais e calcula as pernas rígidas. Poses combina as sequências com os dados locais ou os atributos replicados.

Execute `python3 tools/preview.py previa.mp4` na raiz com Luau ou texlua, g++, libcairo, fontes DejaVu e FFmpeg em Linux. O renderizador usa as sequências reais e o mesmo módulo Rig. O vídeo mostra os ciclos isolados e repete as ações curtas em câmera lenta. Os bonecos, as cores dos perfis, a mesa em corte lateral e as trajetórias de demonstração são ilustrativos. O jogo mantém o avatar do participante. O visualizador não reproduz a física do Roblox, as transições em rede, os acessórios ou a colisão de cada pacote de avatar.

## Verificação

O workflow de prévia executa a compilação Luau, os testes de regras e as simulações de toque e servidor antes de gerar o arquivo pelo Rojo. Após aprovação, o workflow da main publica no universo 10795128460 e lugar 114663547468277. O histórico de versões fica no [Creator Dashboard](https://create.roblox.com/dashboard/creations/experiences/10795128460/places/114663547468277/configure).

No Roblox, testar o alinhamento dos três avatares, o alcance das mãos, o toque simultâneo com a câmera, o alerta exclusivo após uma falha e a saída pelo joystick. Conferir a aparência do agachamento por trás, o salto em corrida, o áudio no aparelho e a estabilidade com vários jogadores.
