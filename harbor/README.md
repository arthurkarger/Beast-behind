# DON'T SINK! • Porto 1.0.1

![Vista da ilha renderizada pelo Blender, sem a interface gerada durante o jogo](Quay.jpg)

O lobby usa a Place 8505391483. A sobrevivência usa a Place 114663547468277. Ambas fazem parte da experiência 10795128460. A visibilidade e a Start Place são administradas no Creator Hub. Se a entrada inicial for a sobrevivência, o servidor público encaminha quem chega ao porto. No Studio é possível abrir cada mapa separadamente.

## Embarque

Pise no quadrado de um dos cinco píeres ou use **Escolher píer** na praça. Cada botão leva ao píer da mesma cor e número. Em **Criar sala**, selecione de 1 a 5 vagas, **Pública** ou **Só amigos**, e **Manual** ou **Auto 20s**. Confirme em **Criar**. O líder pode usar **Iniciar** mesmo com vagas abertas. Para jogar sozinho, selecione 1, Criar e Iniciar.

A configuração expira em 45 s. O próximo integrante assume quando o líder sai. A sala fecha para novas entradas durante a viagem. Uma falha permite até três tentativas na mesma reserva. O servidor libera as vagas ao receber a saída ou ao atingir o limite de 50 segundos. A sobrevivência valida a origem, o servidor reservado e a lista temporária de embarque. Os dados de teleporte não autorizam jogadores.

A viagem começa no Dia 1. Após cair, aguarde resgate com bandagem ou use **Voltar ao porto**. Quando todos caem com a jangada intacta, há 35 segundos para voltar. O naufrágio encerra a viagem. O servidor registra partidas, dias totais e recorde. O placar da praça usa os dez melhores resultados positivos, com atualização a cada dois minutos.

## Diário e loja

O servidor importa o recorde antigo e o histórico do porto e grava os contadores em DontSinkCrew_v1. Os marcos de 5, 10, 20, 30, 50 e 100 dias e a primeira vitória contra o Megalodon liberam títulos. As conquistas ficam no jogo. O placar global continua usando HarborTop1. Em Studio, o diário fica na memória e as compras são desativadas.

| Item | Origem | Efeito |
| --- | --- | --- |
| VIP | Passe 2134673218 | Bússola dourada, tag VIP e 12 moedas por dia completo em vez de 10 |
| Bigger Backpack | Passe 2134876804 | 45 espaços no total, incluindo os seis de acesso rápido. Use o botão de página na mochila ou no baú. |
| Custom Raft | Passe 2134533327 | Em Ajustes, escolha Laguna, Coral ou Noite. Vale a escolha do primeiro dono a embarcar ainda presente. |
| Donation | Passe 2134545270 | Medalha e tag de apoiador, sem bônus de jogo |
| Revive | Produto 3755197216 | Na tela de morte, restaura vida total e metade da fome e sede. Proteção de 5 s. |

O servidor valida os nomes e o cliente consulta os preços da conta no Roblox. Não há preço fixo no jogo.
O Revive é processado só por ProcessReceipt. Um pagamento confirmado fora da janela de resgate gera crédito para usar em outra morte.
O resgate por bandagem permanece independente. Os saldos de moedas são acumulados no diário e ainda não há itens compráveis com elas.

## Arquivos e publicação

Rode os comandos na raiz do projeto com Python 3 e os executáveis luau e luau-compile disponíveis.

```sh
python3 raft/build.py
python3 raft/tests/verify.py
python3 raft/tests/luau_checks.py
python3 harbor/lobby.py
python3 harbor/survival.py
python3 harbor/check.py --compile
```

- Lobby.rbxlx é gerado de forma independente. O Blender regenera os barcos com `blender -b -P harbor/skiff.py` e a vista da geometria com `blender -b -P harbor/preview.py`.
- Survival.rbxlx parte da versão [Ocean Survival 1.0.1](../raft/README.md) gerada dos scripts da jangada. A transformação não grava por cima do arquivo de origem.
- Em Actions, Rain and Fishing permite escolher lobby, survival, both ou test. Para publicação, o destino é conferido novamente pelo conteúdo no script publish.sh. Os dois mapas ficam no artefato Harbor-Places.
- A gravação original Departure.ogg tem um ciclo de 20 s. Se a chave puder registrar áudio para o criador da experiência, a primeira inclusão tenta um único upload. Para reutilizar um ID aprovado, configure HARBOR_MUSIC nas variáveis do repositório e execute o destino lobby. Se o registro estiver pendente, verifique o Creator Hub antes de repetir qualquer envio.

## Teste no Roblox

Entre em um servidor novo. Verifique a seleção por toque e por caminhada, uma sala de amigos com troca de líder, saída e reentrada, solo manual e dois grupos simultâneos. Confira a separação das jangadas, o Dia 1, a chegada com HUD, o resgate, o retorno individual e o retorno após derrota. Verifique o ranking após um dia completo. Os testes automatizados simulam o serviço de teleporte e não substituem a viagem real.
