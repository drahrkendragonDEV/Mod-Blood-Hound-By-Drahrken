# Golpe em area da Rainha Nomade

- **Gancho:** `BH.slamTick(zed, st)` e chamado pelo Controller a cada decisao de uma rainha. So a forma `nomad` tem parametros hoje (`paramsFor`); outros colossais podem ganhar entradas ali (por exemplo o Brutalizador unico).
- **Area:** linha de 5 tiles na frente dela (largura 1 por padrao), na direcao do alvo ou, sem alvo, de `getForwardDirection`, arredondada para 8 direcoes. Cada tile e avaliado separadamente; nada acontece nos tiles vazios.
- **Disparo:** precisa haver na linha um sobrevivente, 3 zumbis ou mais, ou uma estrutura com um jogador a ate 25 tiles. Antes do golpe ha uma preparacao de cerca de 1,5 s (3 decisoes) com aviso de fala aos jogadores a ate 30 tiles, e o alvo e reavaliado na hora do golpe. Espera entre golpes: 0,25 hora de jogo.
- **Efeitos por tile:**
  - sobreviventes: morte instantanea (`Kill`) ou dano gravissimo, conforme a opcao;
  - zumbis comuns: `Kill` (BHs, hospedeiros e variantes ficam de fora);
  - corpos: removidos com manchas de sangue;
  - estruturas: `Damage(1000000)` e `Thump(99)` para usar a destruicao do motor; se o objeto ainda existir, e demolido na hora, como uma marreta. Valem objetos construidos pelo jogador (IsoThumpable), portas, janelas e, no modo 3, paredes e moveis solidos do mundo. Chao, vegetacao, arvores e itens no chao nao entram;
  - veiculos: todas as pecas vao a zero.
- **Assinatura:** o tile de sangue BH (ou o vanilla) e deixado no inicio da linha, se o mod Cerco estiver ativo.

## Nao confirmado
- Se `Kill` mata um jogador diretamente (ha reserva: saude levada a zero com `BH.healthCap`, que pode nao matar).
- As flags de estrutura (`collideN`, `solid`, `windowN`, `DoorWallN` etc.), `IsoFlagType[nome]`, `getProperties():has(flag)` e a demolicao com `RemoveTileObject` precisam de teste, inclusive para nao atingir estruturas que nao deveriam.
- Em multiplayer, a remocao de objetos e corpos e a sincronizacao de veiculos nao foram verificadas.
