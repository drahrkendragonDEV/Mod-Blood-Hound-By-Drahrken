require "BH/Survivor/Camo"

local ITEMS = {
    BHAmpouleT1    = { mode = "ampoule", q = 1, lvl = 0, xp = 60 },
    BHAmpouleT2    = { mode = "ampoule", q = 3, lvl = 2, xp = 90 },
    BHTopicalFlask = { mode = "topical", q = 2, lvl = 1, xp = 70 },
    BHBloodPlasma  = { mode = "test", lvl = 0, xp = 15, w = 0.5, peak = 35, hours = 1.5 },
    BHTincture     = { mode = "test", lvl = 0, xp = 25, w = 0.5, peak = 45, hours = 2.0 },
}

local function say(p, text) sendServerCommand(p, "BH", "alert", { kind = "say", text = text }) end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" then return end
    if command == "camoStatusReq" then
        if BH.rateLimit(player, "camoStatus", 1) then BH.sendCamoStatus(player) end
        return
    end
    if command ~= "useCamoItem" then return end
    if not BH.rateLimit(player, "useCamo", 2) then return end
    if not BH.validArgs(args, { type = "string" }) then return end
    local def = ITEMS[args.type]
    if not def then return end
    local inv = player:getInventory()
    if not inv:containsType(args.type) then return end
    local c = BH.camo(player)
    if c.phase == "reject" then say(player, "Ainda estou me recuperando."); return end
    if BH.camoLevel(player) < def.lvl then say(player, "Ainda nao sei lidar com esta mistura."); return end

    local first = (not c.firstDone) and def.mode ~= "test"
    if first then
        local poison = 0
        pcall(function() poison = player:getStats():get(CharacterStat.POISON) end)
        local health = 100
        pcall(function() health = player:getBodyDamage():getOverallBodyHealth() end)
        if poison > 5 or health < 60 then say(player, "Meu corpo esta fraco demais para a primeira dose."); return end
        if not args.first then say(player, "A primeira dose quase me mata. Preciso confirmar."); BH.sendCamoStatus(player); return end
    end
    local w = def.w or ((def.mode == "ampoule") and 1 or 0.5)
    local used, tol = BH.camoDosesToday(player), BH.camoTolerance(player)
    local over = first and 0 or math.max(0, used + w - tol)
    local stage = BH.camoStage(over)
    if def.mode == "test" and over > 1 then say(player, "Meu corpo nao aguenta mais testes hoje."); BH.sendCamoStatus(player); return end
    if stage >= 3 and not BH.opt("CamoLethalOverdose", true) then
        say(player, "Meu corpo nao aguenta mais doses hoje.")
        BH.sendCamoStatus(player)
        return
    end
    if stage > 0 and (tonumber(args.force) or 0) < stage then
        say(player, "Estou acima do limite de hoje.")
        BH.sendCamoStatus(player)
        return
    end

    local item = inv:FindAndReturn(args.type)
    if item then inv:Remove(item) end
    if def.mode == "test" then BH.takeTestDose(player, def, over)
    elseif def.mode == "ampoule" then BH.drinkAmpoule(player, def.q, over)
    else BH.pourOnBody(player, def.q, over) end
    if not first then
        local xp = def.xp * (def.mode == "test" and 1 or (math.max(20, c.peak or 0) / 60)) * (1 + 0.5 * math.min(over, 3))
        pcall(function() player:getXp():AddXP(Perks.BH_BloodCamo, xp) end)
    end

    local after = BH.camoDosesToday(player)
    if stage >= 3 then say(player, "Fui longe demais. Isto pode me matar.")
    elseif stage > 0 then say(player, "Passei do limite. Isto vai doer.")
    elseif after >= tol then say(player, "Cheguei ao limite de doses de hoje.")
    elseif BH.opt("GuideLevel", 1) == 1 and tol - after < 1.01 then say(player, "Mais uma dose e chego ao limite de hoje.") end
end)

local function dropAt(x, y, z, itemType)
    local sq = getCell():getGridSquare(math.floor(x), math.floor(y), math.floor(z))
    if sq then pcall(function() sq:AddWorldInventoryItem(itemType, 0.5, 0.5, 0) end) end
end

BH.Bus.on("queenKilled", function(den, killer)
    if den then dropAt(den.x, den.y, den.z or 0, "BH.DocCamoFormula2") end
end)
BH.Bus.on("alphaDied", function(zed)
    dropAt(zed:getX(), zed:getY(), zed:getZ(), "BH.DocCamoTopical")
end)
