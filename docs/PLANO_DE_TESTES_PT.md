# Plano de testes manual - Blood-Hound v1.0

Rode cada bloco com o servidor limpo e depois repita com os mods em ordem inversa de carga.

## 1. Carregamento
1. Ative os seis mods. Confira console.txt e translationProblems.txt: nenhum erro de script, receita ou traducao.
2. Como admin, envie o comando `diag` (ou `bhState`): os seis modulos aparecem em "API 1" e sem linhas ERRO.
3. Desative Chronicle, Survivor e Military um por vez: Core e Colonies devem seguir sem erro.

## 2. Integracao inicial e oficial
1. Mensageiro aparece, carrega DocMilitaryGuide e uma tintura. Matar e pegar o documento sem ler.
2. Afastar 30 tiles: oficial aparece, fala, vagueia, atira em zumbis, some depois de OfficerWanderHours.
3. Aproximar do oficial: dialogo abre; terminar o dialogo cria a flag officerKnows e a entrada do diario.

## 3. Camuflagem
1. Prove plasma/tintura: dose de teste (enjoo curto, sem dano). Conferir contador de doses no painel.
2. Primeira ampola: quase-morte (saude entre 8 e 12 por 1 h), recuperacao, enjoo sem dano ate 28 h; ao fim, nivel 1.
3. Nivel 1: 4 doses/dia; a 5a pede confirmacao (overdose leve). Estagio 3 so com confirmacao dupla e CamoLethalOverdose ligado; antidoto reduz.
4. Confirme que FOOD_SICKNESS nunca passa de 88 fora do estagio 3 e que POISON > 5 bloqueia a dose.

## 4. Odor e coletores
1. Arraste 9 corpos para um tile: nada acontece. Arraste o 10o: pilha ativa (admin: odorDebug).
2. Corpos que ja estavam no tile nao contam. Queime a pilha: raio dobra (pileBurned), coletores deixam de dissecar.
3. Com colonia na celula do jogador, coletores chegam e dissecam por OdorDissectHours; sem colonia, ninguem vem.
4. Teletransporte: ida e volta so fora de OdorHideDist dos jogadores.

## 5. Multiplayer
1. Dois jogadores: doses, resistencia e dossie sao individuais; escopo do diario conforme sandbox.
2. Spam de comandos (useCamoItem, corpseHandled, diag) e ignorado pelo limite de taxa.

## 6. Dialogos e acordo (v1.2)
1. Ative OfficerAlwaysWatching e eleve o dossie (admin: diag). Ao sair a acao "offer", abre o dialogo de radio; abortar nao muda o estado, aceitar da 2 antidotos e inicia o prazo.
2. Entregue OfficerContractOrgans orgaos pelo menu do item "Entregar ao contato militar": sucesso zera parte do dossie; sem orgaos suficientes nada e retirado.
3. Deixe o prazo vencer: oficial passa a hostil e o dossie de grupo sobe.
4. Vigilancia: sem OfficerAlwaysWatching, destruir tocas so soma "kills" depois de uma acao watch/recon/signal (watchUntil).

## 7. Odor (v1.2)
1. Mais de OdorMaxCollectors coletores nao dissecam a mesma pilha ao mesmo tempo.
2. Com mutacao 15+ o personagem sente "cheiro de carne podre/queimada" da pilha mais proxima.

## 8. Territorio das tocas (v1.3)
1. Aproxime-se de uma toca devagar (furtivo) e depois correndo: a consciencia (admin: territoryDebug) sobe mais rapido correndo.
2. Fique a ate 3 tiles de agua natural: a exposicao cai (flag agua) pelo multiplicador TerritoryWaterMask. Se a flag nunca aparecer, IsoFlagType.water nao marca rios/lagos como esperado.
3. Dentro de um abrigo (isInARoom) a exposicao cai 30%; com chuva cai ate 50%.
4. Ao ser detectado: tocas de batedores avisam vizinhas, guardioes enviam cacadores, armazem/incubadora recolhem coletores, vingativas ficam agressivas por 24 h.
5. Saia do territorio: consciencia decai (x0,8/min) e territoryLost dispara abaixo de 50.
