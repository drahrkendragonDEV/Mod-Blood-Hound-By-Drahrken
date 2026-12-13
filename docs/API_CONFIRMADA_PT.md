# APIs do Project Zomboid verificadas (Build 42.22.x) - Blood-Hound v1.1

Fonte: documentacao oficial (projectzomboid.com/modding), Lua Docs da comunidade e guias de modding da 42.22.

## Confirmadas e em uso
- Events: OnNewFire, OnDeadBodySpawn, OnZombieDead, LevelPerk (personagem, perk, nivel, aumentou), EveryOneMinute, OnInitGlobalModData (primeiro evento apos o sandbox), OnServerCommand/OnClientCommand (args chega nil quando a tabela esta vazia).
- OnGameStart e evento so de cliente; OnServerStarted so de servidor multiplayer -> migracoes/validacao usam OnInitGlobalModData.
- CharacterStat: ENDURANCE, FATIGUE, FOOD_SICKNESS, POISON, PAIN, SICKNESS, WETNESS... (nao existe NAUSEA); getMaximumValue(). Stats: get(stat), set(stat, valor), add, remove.
- BodyDamage: getOverallBodyHealth, isBodyPartBleeding, calculateOverallHealth, getBodyPart(BodyPartType); BodyPart: getHealth, SetHealth, AddHealth, ReduceHealth. A saude geral e DERIVADA das 17 partes; setOverallBodyHealth e sobrescrito no proximo tick -> a quase-morte ajusta as partes.
- IsoGridSquare: getDeadBody, getDeadBodys, removeCorpse(body, remoto), addCorpse, getFire, haveFire, isInARoom, getRoom, isFree.
- IsoGameCharacter: teleportTo(int, int), pathToLocation(int,int,int) / pathToLocationF, Say(String). IsoMovingObject: setX/setY/setZ, removeFromWorld, removeFromSquare.
- Globais: sendClientCommand(modulo, comando, args) e (jogador, modulo, comando, args); sendServerCommand(jogador, modulo, comando, args); getTimestampMs; getOnlinePlayers; isMultiplayer; isServer/isClient.
- ISModalRichText:new(x, y, w, h, texto, yesno, alvo, onclick) aceita <LINE>; ISGrabCorpseAction e ISDropCorpseAction existem na lista de classes Lua.
- Traducoes somente em JSON; mod.info dentro de 42/; custom perks via perks.txt (Perks.<Id>).

## Ainda NAO confirmadas
- Parametro de OnNewFire (assumido: o IsoFire) e se dispara a cada propagacao.
- Se ISGrabCorpseAction/ISDropCorpseAction.perform e o gancho certo para arrastar corpos em multiplayer (ha tambem o detector por item Corpse nas maos).
- teleportTo com Z diferente (o codigo ajusta o Z antes); Say em zumbi vestido; getAccessLevel esta deprecado (BH.isAdmin tenta isAccessLevel primeiro).
- Sincronizacao em MP de removeCorpse(..., true) e de teleportTo em zumbis.
