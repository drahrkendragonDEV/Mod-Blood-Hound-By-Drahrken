require "BH/Chronicle/JournalText"
require "BH/knowledge/Journal"

local function guide() return BH.opt("GuideLevel", 1) end

local function tip(p, text)
    if guide() == 1 then sendServerCommand(p, "BH", "alert", { kind = "say", text = text }) end
end

BH.Bus.on("flagSet", function(p, k)
    if guide() >= 3 and k ~= "officerKnows" and not string.find(k, "^odor") and not string.find(k, "^offer") and not string.find(k, "^territory") and not string.find(k, "^hostLevel") and k ~= "brutalizerKilled" and k ~= "contractDone" then return end
    if k == "briefed" then BH.unlockEntry(p, "camo_idea", 1)
    elseif k == "hasAmpoule" then
        BH.unlockEntry(p, "camo_prep", 1)
        tip(p, "Preciso de um lugar fechado antes de beber isto.")
    elseif k == "camoFirstExposure" then BH.unlockEntry(p, "camo_first", 1)
    elseif k == "camoFirstDone" then
        BH.unlockEntry(p, "camo_first", 3)
        BH.unlockEntry(p, "camo_prep", 3)
        BH.unlockEntry(p, "camo_effects", 1)
    elseif k == "bloodyFirst" then BH.unlockEntry(p, "camo_blood", 1)
    elseif k == "mutSensed" then BH.unlockEntry(p, "camo_mutation", 1)
    elseif k == "officerKnows" then BH.unlockEntry(p, "officer", 3)
    elseif k == "offerAccepted" then BH.unlockEntry(p, "contract", 1); BH.unlockEntry(p, "army", 2)
    elseif k == "offerRefused" then BH.unlockEntry(p, "contract", 2); BH.unlockEntry(p, "army", 2)
    elseif k == "contractDone" then BH.unlockEntry(p, "contract", 3)
    elseif k == "territoryNoticed" then BH.unlockEntry(p, "territory", 1)
    elseif k == "territoryDetected" then BH.unlockEntry(p, "territory", 3)
    elseif k == "hostLevel1" then BH.unlockEntry(p, "hosts", 1)
    elseif k == "hostLevel2" or k == "hostLevel3" then BH.unlockEntry(p, "hosts", 2)
    elseif k == "hostLevel4" then BH.unlockEntry(p, "hosts", 3)
    elseif k == "brutalizerKilled" then BH.unlockEntry(p, "army", 3)
    elseif k == "siegeSign" then BH.unlockEntry(p, "brands", 1)
    elseif k == "siegeFire" then BH.unlockEntry(p, "brands", 2); BH.unlockEntry(p, "siege", 2)
    elseif k == "siegeFirst" then BH.unlockEntry(p, "siege", 1)
    elseif k == "odorSeen" then BH.unlockEntry(p, "odor", 1)
    elseif k == "odorAttracted" then BH.unlockEntry(p, "odor", 2)
    elseif k == "odorBurned" then BH.unlockEntry(p, "odor", 3)
    end
end)

BH.Bus.on("camoStart", function(p, mode)
    BH.unlockEntry(p, "camo_prep", 2)
    tip(p, "Respirar devagar. Isso passa. Nao vou sair daqui.")
end)

BH.Bus.on("camoLevelUp", function(p, level)
    if level >= 2 then BH.unlockEntry(p, "camo_effects", 2) end
    if level >= 4 then BH.unlockEntry(p, "camo_effects", 3) end
end)

BH.Bus.on("sceneEnded", function(p, met)
    BH.unlockEntry(p, "officer", met and 2 or 1)
    if met then BH.unlockEntry(p, "army", 1) end
end)

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    for _, p in ipairs(BH.players()) do
        local inv = p:getInventory()
        if not BH.hasFlag(p, "hasAmpoule") and (inv:containsType("BHAmpouleT1") or inv:containsType("BHAmpouleT2")) then
            BH.setFlag(p, "hasAmpoule")
        end
        if BH.bloodCover and not BH.hasFlag(p, "bloodyFirst") and BH.bloodCover(p) > 0.4 then
            BH.setFlag(p, "bloodyFirst")
        end
    end
end)
