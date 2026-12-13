# Batedor: fuga e encurralamento

## Geometria (orientada pela direcao de fuga, oposta ao jogador, em 8 direcoes)
```
 atras (zona do jogador)          nucleo           frente (area de obstaculos)
 [ 7 ][ 7 ] [regua]               [ B ]  [regua]   [ 7 ][ 7 ]
  r-3  r-2   r-1                   r0     r+1       r+2  r+3
```
- Nucleo: tile do batedor. Regua/espacador: 1 tile a frente (e 1 atras, espelhada).
- Area dianteira: linhas r+2 e r+3, 7 tiles de largura cada (14 tiles). Conta quantos nao sao caminhaveis (arvores, paredes, cercas, moveis). Minimo para encurralar: `ScoutObstacleMin` (2).
- Zona traseira: tile r-1 (lateral 0) e linhas r-2 e r-3 com 7 de largura. O jogador precisa estar nela.

## Decisao (a cada decisao do controlador, cerca de meio segundo)
1. O batedor foge em linha reta/diagonal para 6+2 tiles a frente, marcando o jogador como antes.
2. Encurrala-se quando as tres condicoes coincidem: obstaculos suficientes na area dianteira; jogador na zona traseira e se aproximando; e o menor caminho (busca em largura, 8 direcoes, sem cortar quina, respeitando `isBlockedTo`) para avancar 6 tiles na direcao de fuga e inexistente ou mais longo que 6 passos. Com a corrida livre o resultado e exatamente 6, entao nao ha ataque.
3. Encurralado, ele desiste de fugir e persegue o jogador; sai do estado se o jogador se afastar mais de 10 tiles.

## Ataque
- Roteirizado (sem o ataque vanilla, que causaria dano de vida e possivel infeccao): a cada 600 ms, a menos de 1,6 tile, risca uma parte do corpo (maos, antebracos, bracos, tronco, pernas) com `setScratched(true, true)`; o segundo parametro e `forceNoInfection` na API.
- Se a mesma parte for atingida em ataques seguidos (45% de chance de repetir), vira corte com `setCut(true, true)`. Nenhum dano direto de vida: so os ferimentos abertos fazem perder saude.
- Tres empurroes em 8 s matam o batedor (`isDoShove` no evento OnHitZombie).

## Nao confirmado
- `IsoGridSquare.isFree(false)` e `isBlockedTo` descrevem bem arvores, cercas e paredes; `isDoShove` identifica o empurrao no OnHitZombie.
- O motor pode voltar a mirar no jogador entre uma decisao e outra (o alvo e limpo a cada meio segundo) e disparar um ataque vanilla.
- O ataque roteirizado nao toca a animacao de ataque; `scoutDebug` (admin) mostra a ultima avaliacao de cada batedor.
