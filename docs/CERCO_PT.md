# BH - Cerco: sabotagem da base

## Como funciona
1. **Deteccao da base:** a cada 2 horas, jogadores com Blood-Rage no nivel minimo fazem uma varredura fatiada (600 tiles por minuto) num raio de 25 tiles, nos andares 0 e 1. Procura gerador, fogao, composteira, galinheiro, coletor de chuva (objeto externo com capacidade de fluido), plantas (SFarmingSystem), animais e veiculos. Com 3 itens vitais ou mais, o local vira uma base, com pontuacao de 0 a 100 (autossustentavel = pontuacao alta).
2. **Orcamento:** a cada hora o jogador ganha orcamento = 0,4 x (1 + nivel x 0,4) x (1 + pontuacao/60) x intensidade, com teto 3 + 1,5 x nivel x intensidade. Custos: animal 1, plantacao 1, veiculo 2, composteira 2, coletor 3, fogao 3, galinheiro 3, gerador 4.
3. **Cacadores:** cacadores de tocas hostis ou de raids que estejam perto de uma base e sem jogador como alvo escolhem um alvo ponderado (itens menos criticos primeiro), vao ate la e executam a acao. Dar combate a eles interrompe a sabotagem.
4. **Raids:** a pontuacao da base multiplica a chance e o tamanho dos raids do Blood-Rage (SiegeRaidScale).

## Modos (SiegeMode)
| Modo | Efeito |
|---|---|
| Desligado | sem sabotagem |
| Leve | reduz a condicao do gerador (-15), danifica plantas e pecas de veiculo, fere e estressa animais, esvazia coletor e composteira; nunca destroi nem toca no fogao |
| Padrao | tudo acima, com mais dano (gerador -35 de condicao; fogao so quebra quando ha 2 ou mais); destroi vitais so quando ha 2 ou mais do mesmo tipo (30% de chance); mata ate N animais por dia; respeita o orcamento |
| Total | sem orcamento e sem protecao; qualquer alvo pode ser destruido (so para quem pediu) |

## O que nao esta confirmado
- API de plantas (SFarmingSystem, getObjectAt, destroyThis, saveData) vem de um espelho do Lua vanilla mais antigo.
- Esvaziar coletor (FluidContainer:Empty, setWaterAmount), remover objetos (RemoveTileObject), pecas de veiculo (transmitPartCondition) e animais em galinheiro (killAnimal) precisam ser testados, inclusive em multiplayer.
- A deteccao de coletor de chuva (capacidade de fluido em objeto externo) e uma aproximacao.

## Regra de dano (v1.8.1)
Os BHs nunca simulam acao humana: nao desligam gerador nem fogao e nao mexem em combustivel. O gerador perde condicao (ou e destruido se a regra permitir); o fogao, que nao tem condicao, so quebra (setBroken) ou e destruido; coletor e composteira perdem o conteudo por dano. Se a condicao do gerador chega a zero, o comportamento depende do motor do jogo (nao confirmado).

## Destruicao por golpes (v1.8.2)
Nenhum objeto e removido do mundo por codigo. O BH fica no alvo e bate varias vezes, uma por decisao do controlador (cerca de meio segundo), chamando `Thump` do proprio objeto, que e a mesma rotina que os zumbis usam em portas, barricadas e estruturas; quando a vida chega a zero o motor executa a destruicao normal (som, itens soltos, sincronizacao).
- Leve para a 40% de vida; Padrao para a 15%, a menos que o sorteio de destruicao (30%, so com 2+ do mesmo tipo e respeitando "poupar o ultimo") permita seguir ate o fim; Total segue ate destruir.
- Gerador: cada golpe tira 8 de condicao (sem remover); condicao zero conta como destruido, e o jogador ainda pode reparar.
- Fogao: golpes; se o objeto nao reagir a Thump apos 3 golpes, so a destruicao permitida o marca como quebrado (setBroken).
- Coletor, composteira e galinheiro: golpes; se nao reagirem, coletor esvazia, composteira perde 60% da vida e galinheiro perde animais (limite diario).
- Plantas continuam com destroyThis (a mesma rotina que as destroi ao serem pisadas); veiculos perdem condicao de pecas.
Nao confirmado: se getThumpCondition retorna a fracao de vida (0 a 1), e quais destes objetos respondem a Thump no Build 42. O contador de golpes tem teto de 60 por alvo.

## Incendio em gerador e assinatura (v1.9)
- **Base real do jogo:** gerador com condicao <= 20 pode pegar fogo ou explodir enquanto funciona; na regra descrita pela comunidade, e 1 chance em 10 de incendio (com energia 1000) e depois 1 em 20 de explosao, e uma explosao incendeia tudo e mata quem estiver perto. IsoFireManager.StartFire e explode, e IsoGenerator.explode existem.
- **Plano do BH:** com Blood-Rage >= SiegeFireMinRage (6) e modo Padrao ou Total, um cacador pode escolher apenas UM gerador (no modo Padrao so se estiver ao ar livre) e bate ate a condicao chegar a zero; entao acende o fogo (modo Incendio, energia 500) ou explode o gerador (modo Explosao). Custo: gerador + 2 de orcamento; os outros cacadores nao tocam nesse gerador durante 1 hora; ha espera de 3 dias entre incendios.
- **Assinatura:** ao destruir, quebrar ou incendiar, ficam tres riscos paralelos de sangue (4 manchas cada) ao lado do local, via IsoChunk.addBloodSplat. O jogador que chegar a 5 tiles de uma marca desbloqueia a entrada de diario "Assinaturas" e uma fala.
- **Nao confirmado:** o tipo de mancha (SiegeBloodType) precisa ser escolhido no jogo; o espalhamento do fogo no Build 42 e descrito pela wiki como com defeito, entao o dano real do incendio varia.

## Golpe e apoio (v1.9.1)
O zumbi vanilla ataca objetos de cenario de duas formas: bate e danifica (golpe) ou se apoia no objeto (Thump). Os BHs imitam as duas.
- **Golpe:** `Damage(SiegeStrikeDamage)` no objeto; se nao houver efeito, cai para `Thump`. No gerador, cada golpe tira 12 de condicao.
- **Apoio:** `Thump(BH, n)`, onde n e o numero de BHs no mesmo alvo a ate 3 tiles. No gerador, tira 4 x n de condicao (maximo 16). Opcional: `setThumpTarget` marca o objeto como alvo do BH (SiegeThumpTarget, experimental).
- **Misto (padrao):** sozinho o BH golpeia; em grupo (2+) todos se apoiam. Tambem ha os modos so golpes e so apoio.
- **Confirmado na API:** Thump(IsoMovingObject, int), getThumpCondition, WeaponHit, setThumpTarget/getThumpTarget, getSurroundingThumpers e ThumpState existem. **Nao confirmado:** como o motor divide golpe e apoio por dentro, se o apoio realmente escala com os vizinhos e se `Damage` age nesses objetos.

## Sangue BH e dano em area (v1.9.2)
**Tile de sangue BH:** com `SiegeBloodTile` definido (por exemplo `bh_blood_01_`), a assinatura coloca nove tiles (tres linhas de tres) com o sprite `<prefixo><0..N-1>` no chao ao lado do que foi destruido. Cada sprite, o brilho vivo e a animacao borbulhante ficam no seu pack. Para tiles novos, a wiki indica: .pack em `media/texturepacks`, definicoes `.tiles` feitas no TileZed, e no mod.info as linhas `pack=<nome>` e `tiledef=<nome> <numero>` (o numero do tileset deve ser unico). Os sprites somem apos `SiegeBloodDays` (so os com esse prefixo). Sem o prefixo, usa as manchas vanilla (tipo `SiegeBloodType`). Nao confirmei como definir a animacao do tile no TileZed nem se `IsoObject.new` + `AddTileObject` e o caminho certo para esse tile em multiplayer; teste com um unico sprite primeiro.

**Dano em area:** alcance = 1 + tamanho (tamanho 0 = comum, so o alvo; tamanho 1 = alvo + 1 tile; 2 = +2; ate 4). A direcao e a do BH para o alvo. Cada tile seguinte recebe golpe ou apoio com dano reduzido por `SiegeAreaFalloff` (60% por tile, composto). `SiegeAreaMode`: 1 desligado; 2 so objetos vitais proximos (gerador, composteira, galinheiro, fogao); 3 tambem portas, janelas, paredes e cercas. Nunca no modo Leve. Fora do modo Total, o dano em area nao leva objeto a menos de 15% de vida e o gerador nao cai abaixo de condicao 1.

**Variantes de cacador:** outfits `BH_Hunter_L1` a `BH_Hunter_L4` (hoje so a regra; a arte e sua). `BH.spawn(caste, ..., {size = n})` veste a variante, multiplica a vida por (1 + 0,75 x n) e guarda o tamanho. Raids do Blood-Rage sorteiam o tamanho com `BH.rollSize`: nivel 4 pode gerar tamanho 1 (25%), nivel 6 tamanho 2, nivel 8 tamanho 3, nivel 10 tamanho 4. Enquanto nao houver outfits, `SiegeSizeFromTier` usa tier da toca menos 2 (0 a 4).
