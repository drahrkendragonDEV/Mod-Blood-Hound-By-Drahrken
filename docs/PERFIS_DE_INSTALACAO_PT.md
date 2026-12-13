# Perfis de instalacao

| Perfil | Ative | Inclui |
|---|---|---|
| Fauna (so os BHs) | BH - Fauna | Blood-Hound, Colonias, Sobrevivente, Hospedeiros, Arte |
| Completo | Fauna + BH - Cronica + BH - Militar | diario, documentos, oficial, dossie |

BH - Fauna e um mod sem codigo: so declara dependencias, que o jogo ativa junto. Sem BH - Cronica, os desbloqueios de diario viram no-op (stub no Core). Sem BH - Militar, o dossie e o oficial nao existem.

## Hospedeiros (BH - Hospedeiros)
- Fases: 1 Portador (zumbi comum com DNA BH), 2 Colonizado, 3 Rompido, 4 Colosso, 5 Bruto (unico, evolucao do Colosso).
- Origem: so zumbis Knox. Cadaveres consumidos por coletores so se levantam se `IsoDeadBody:isZombie()`; humanos sem infeccao nunca viram hospedeiros.
- Visual: HostVisuals desligado ate existirem os outfits BH_Host_* (BH - Arte). Sem ele, as fases valem so como estado e vida.
- Bruto: espaco unico por mundo; so evolui se nao houver outro vivo e, apos morrer, conforme HostBruteRespawnDays (0 = nunca).
