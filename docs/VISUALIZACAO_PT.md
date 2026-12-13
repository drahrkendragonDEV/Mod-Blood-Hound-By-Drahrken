# Visualizacao dos mods BH

## Gerenciador de mods (nome, descricao, poster, icone)
| Pasta/ID (nao muda) | Nome exibido | Requer |
|---|---|---|
| BH_Core | Blood-Hound | - |
| BH_Colonies | BH - Colonias | Blood-Hound |
| BH_Chronicle | BH - Cronica | Blood-Hound, BH - Colonias |
| BH_Survivor | BH - Sobrevivente | Blood-Hound, BH - Colonias, BH - Cronica |
| BH_Military | BH - Militar | Blood-Hound, BH - Cronica |
| BH_Assets | BH - Arte | Blood-Hound |

Os IDs foram mantidos para nao quebrar dependencias nem saves; so o campo `name` muda. Cada mod tem `poster.png` (512x512) e `icon.png` (64x64) em `42/`, cores por modulo e a descricao em duas linhas (resumo e dependencias).

## Abas do Sandbox (uma por tema)
| Aba | Mod que a fornece | Conteudo |
|---|---|---|
| Blood-Hound (Base) | Blood-Hound | DebugLog |
| BH - Colonias | BH - Colonias | populacao, vida, crescimento, hordas, migracao, campanha, Nomade, Alfa, filhotes, carnica |
| BH - Odor e Territorio | BH - Colonias | odor de cadaveres, coletores, teletransporte, deteccao do territorio |
| BH - Cronica | BH - Cronica | nivel de guia, integracao inicial, marcadores, cena do oficial |
| BH - Sobrevivente | BH - Sobrevivente | Blood-Rage, compartilhamento, limpeza de regiao, toxina, cheiro |
| BH - Camuflagem | BH - Sobrevivente | doses, resistencia, overdose, primeira exposicao, mutacao |
| BH - Militar | BH - Militar | orcamento, vigilancia, oferta e contrato |

As opcoes continuam no namespace `BH.*` (SandboxVars.BH), entao o codigo nao muda; so a aba (`page`) e o mod dono de cada opcao. Desativar um mod esconde as abas dele.

## Pontos a confirmar no jogo
- Tamanho ideal de poster/icone e se `description` junta as linhas repetidas com quebra de linha.
- Ordem das abas e se a aba "Blood-Hound (Base)" aparece mesmo com poucas opcoes.
