# Lore militar e infeccao BH

## Niveis dos hospedeiros
| Nivel | Nome | Corpo | Observacao |
|---|---|---|---|
| 1 | Hospede Maldito | infectado comum com DNA BH | so estado |
| 2 | Possesso Maldito | infectado comum com DNA BH | mais vida |
| 3 | Aglutinante Maldito | corpo proprio (item de corpo + outfit) | estoura ao morrer e devolve biomassa a toca |
| 4 | Brutalizador Maldito | corpo proprio | variante unica por mundo (inspirada nos Brawlers), evolui do Brutalizador comum |

Os nomes aparecem sem acento no codigo; as traducoes podem ganhar acento.

## O que o exercito sabia
Armas convencionais eram ineficazes contra os BHs e havia muita perda humana; os esforcos pareciam em vao. Veiculos comuns nao serviam, e so tanques resistiam, mesmo assim vulneraveis a brutalidade de cada individuo. Por isso o exercito passou a estudar a biomassa (experimentos) em vez de apenas combate. Entradas de diario: "O que o exercito sabia" (3 graus: cena do oficial, oferta/recusa, abate de um Brutalizador).

## Vias de infeccao (inspiradas em Please Don't Feed The Zombies)
1. Restos: coletores que dissecam cadaveres deixam restos de biomassa mista. Eles emitem um som de atracao periodico (sem empilhar raio), e zumbis comuns que ficam perto por N minutos podem se infectar. Controle de spawn: ate 1 hospedeiro para cada 10 zumbis na regiao.
2. Infestados: nova casta de BH que mata um zumbi comum; o corpo reanima, ja como Hospede.

Referencia de cuidado: o mod original e criticado por empilhar atracao por cadaver; aqui o raio e fixo, os restos tem teto e validade.

## Restricao provisoria: so zumbis padrao (v1.7)
- Atracao, alimentacao nos restos, vitimas dos Infestados e sementes so valem para zumbis cujo nome de roupa esta na lista vanilla (BH.VANILLA_OUTFITS, tirada do PZwiki; a fonte esta incompleta). Roupas fora da lista sao ignoradas e contadas; o comando `hostsDebug` mostra as mais frequentes, para voce completar a lista (HostStandardExtra) ou ignorar prefixos (HostIgnoreOutfits).
- A atracao deixou de usar som de mundo (que alcancaria qualquer zumbi): cada zumbi padrao elegivel e enviado por caminho direto aos restos, no maximo 15 por ciclo de 5 minutos.

## Reanimacao (guia: Zombie Lore > Reanimate Time do vanilla)
O vanilla define o tempo entre a morte de um corpo infectado e o levantar em seis passos: instantaneo, 0-30 s, 0-1 min (padrao), 0-12 h, 2-3 dias e 1-2 semanas. A opcao HostReanimate repete os mesmos seis passos e, por padrao, segue o valor do jogo. Se o corpo for queimado ou removido antes do prazo, a reanimacao e cancelada; corpos de hospedeiros mortos nunca reanimam, o que evita lacos. Em areas descarregadas o prazo espera ate 48 h.

## Infeccao letal por mordida
Mordida de hospedeiro inicia infeccao BH (chance configuravel) so em quem nao tem nivel da habilidade Camuflagem Sanguinea, mutacao nem camuflagem ativa. Quem tem qualquer um resiste. Estagios: 33% (febre), 66% (tremores e saude limitada a 60) e 100% (saude levada ao minimo). O antidoto cura nos tres primeiros.
