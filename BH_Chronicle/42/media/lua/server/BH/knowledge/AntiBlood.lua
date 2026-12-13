
require "BH/knowledge/Alerts"

function BH.readDocument(player, itemType)
    local def = BH.DOCS[itemType]
    if not def then return end
    local md = player:getModData()
    md.BHDocs = md.BHDocs or {}
    if md.BHDocs[itemType] then
        sendServerCommand(player, "BH", "alert", { kind = "say", text = "Ja li isto." })
        return
    end
    md.BHDocs[itemType] = true
    if def.briefing and BH.readMilitaryGuide then BH.readMilitaryGuide(player) end
    if def.xp then pcall(function() player:getXp():AddXP(Perks.BH_AntiBlood, def.xp) end) end
    if def.entry then BH.unlockEntry(player, def.entry, def.grade or 3) end
    if def.recipe then
        pcall(function() player:learnRecipe(def.recipe) end)
        md.BHKnown = md.BHKnown or {}
        md.BHKnown[def.recipe] = true
    end
    if def.rage then
        local pd = BH.playerData(player)
        pd.xp = pd.xp + def.rage
    end
end

function BH.placeTrap(player, quality)
    local d = BH.data()
    d.traps[#d.traps + 1] = {
        x = math.floor(player:getX()), y = math.floor(player:getY()), z = math.floor(player:getZ()),
        quality = quality or 1, ab = BH.antiLevel(player), owner = player:getUsername() or "sp",
        expires = BH.now() + 48,
    }
end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" then return end
    if command == "readDoc" and args.type and player:getInventory():containsType(args.type) then
        BH.readDocument(player, args.type)
    elseif command == "placeTrap" then
        local inv = player:getInventory()
        local md = player:getModData()
        if inv:containsType("BHBaitTrap") and BH.antiLevel(player) >= 2 and md.BHKnown and md.BHKnown.BHCraftBaitTrap then
            local item = inv:FindAndReturn("BHBaitTrap")
            if item then inv:Remove(item) end
            BH.placeTrap(player, tonumber(args.quality) or 1)
        end
    end
end)

local RESIST = { pup = 0, scout = 10, decoy = 5, collector = 15, hunter = 25 }

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local d = BH.data()
    for i = #d.traps, 1, -1 do
        local t = d.traps[i]
        if BH.now() > t.expires then
            table.remove(d.traps, i)
        else
            for z, st in pairs(BH.state) do
                if z:isAlive() and RESIST[st.caste] then
                    local dd = BH.dist(z:getX(), z:getY(), t.x, t.y)
                    if dd < 40 and dd > 1.5 then
                        BH.sendTo(z, t.x, t.y, t.z)
                    elseif dd <= 1.5 then
                        local score = t.quality * 10 + t.ab * 6 - RESIST[st.caste]
                        if ZombRand(100) < math.max(10, math.min(95, score)) then
                            z:Kill(nil)
                            local pl = BH.playerByName(t.owner)
                            if pl then
                                pcall(function() pl:getXp():AddXP(Perks.BH_AntiBlood, 8) end)
                                BH.unlockEntry(pl, "bait_trap", 3)
                            end
                        else
                            local den = (st.den and d.dens[st.den]) or BH.nearestDen(t.x, t.y, 150)
                            BH.addProvocation(den, 12)
                            for _ = 1, 3 do BH.spawnNear("hunter", t.x, t.y, t.z, 6, 12, den and den.id) end
                            table.remove(d.traps, i)
                        end
                        break
                    end
                end
            end
        end
    end
end)
