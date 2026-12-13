
require "BH/dens/Provocation"

local function totalPop(den)
    local n = 0
    for _, v in pairs(den.pop) do n = n + v end
    return n
end

-- Manutencao horaria: consumo de biomassa, fome, ruido de carnica, recontagem
Events.EveryHours.Add(function()
    if isClient() then return end
    local d = BH.data()
    for _, den in pairs(d.dens) do
        local upkeep = (totalPop(den) + den.tier * 2) * BH.opt("UpkeepRate", 0.15) / 24
        den.biomass = math.max(0, den.biomass - upkeep)

        if den.biomass <= 0 then
            den.hungryHours = (den.hungryHours or 0) + 1
            if den.hungryHours >= 24 then den.starving = true end
        else
            den.hungryHours = 0
            den.starving = false
        end

        if den.tier >= 2 and den.biomass > BH.TIER_BIOMASS[2] and ZombRand(1000) < BH.opt("CarrionChance", 0.1) * 1000 then
            local radius = 40 + den.tier * 20
            pcall(function() getWorldSoundManager():addSound(nil, den.x, den.y, den.z, radius, radius) end)
            for _, p in ipairs(BH.players()) do
                if BH.dist(p:getX(), p:getY(), den.x, den.y) < radius * 2 and BH.unlockEntry then
                    BH.call("unlockEntry", p, "carrion", 1)
                end
            end
        end
    end

    -- recontagem de populacao (corrige deriva por descargas de chunk)
    for _, den in pairs(d.dens) do for k in pairs(den.pop) do den.pop[k] = 0 end end
    for z, st in pairs(BH.state) do
        if z:isAlive() and st.caste then
            local den = (st.den and d.dens[st.den]) or BH.nearestDen(z:getX(), z:getY(), 150)
            if den and den.pop[st.caste] ~= nil then den.pop[st.caste] = den.pop[st.caste] + 1 end
        end
    end
end)

Events.OnZombieDead.Add(function(zed)
    if isClient() then return end
    local ok, name = pcall(function() return zed:getOutfitName() end)
    local caste = ok and name and BH.OUTFIT_TO_CASTE[name]
    if caste == "queen" then pcall(function() zed:getInventory():AddItem("BH.BHGland") end) end
    if caste == "alpha" then pcall(function() zed:getInventory():AddItem("BH.BHHeart") end) end
end)
