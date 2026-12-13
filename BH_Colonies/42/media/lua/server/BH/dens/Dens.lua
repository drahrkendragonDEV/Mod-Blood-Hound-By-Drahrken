
require "BH/core/Spawn"

function BH.createDen(dtype, x, y, z, parentId)
    local d = BH.data()
    local id = d.nextId
    d.nextId = id + 1
    local den = {
        id = id, type = dtype, x = x, y = y, z = z or 0,
        tier = 1, biomass = 0, hp = 500, parent = parentId, prov = 0, provAt = 0,
        pop = { pup = 0, hunter = 0, collector = 0, scout = 0, decoy = 0 },
        queenAlive = false, lastAlert = 0,
    }
    if parentId and d.dens[parentId] then den.campaign = d.dens[parentId].campaign end
    d.dens[id] = den
    if dtype == "incubator" then BH.spawnQueenFor(den) end
    return den
end

function BH.queenFormFor(den)
    if den.tier >= 4 then return "large" end
    if den.tier == 3 then return "medium" end
    return "standard"
end

function BH.spawnQueenFor(den)
    local q = BH.spawn("queen", den.x + 0.5, den.y + 0.5, den.z, den.id, { form = BH.queenFormFor(den) })
    den.queenAlive = q ~= nil
end

function BH.addBiomass(den, amount)
    den.biomass = den.biomass + amount * BH.opt("GrowthMult", 1.0)
    for t = #BH.TIER_BIOMASS, 1, -1 do
        if den.biomass >= BH.TIER_BIOMASS[t] then
            if t > den.tier then den.tier = t end
            break
        end
    end
end

local function incubatorsInRegion(key)
    local n = 0
    for _, den in pairs(BH.data().dens) do
        if den.type == "incubator" and BH.regionKey(den.x, den.y) == key then n = n + 1 end
    end
    return n
end

function BH.destroyDen(id)
    local d = BH.data()
    local den = d.dens[id]
    if not den then return end
    if BH.ruinDen then BH.ruinDen(id) end
    if BH.Bus then BH.Bus.emit("denDestroyed", den) end
    d.dens[id] = nil
    if den.type == "incubator" then
        local key = BH.regionKey(den.x, den.y)
        if incubatorsInRegion(key) == 0 and BH.clearRegion then BH.clearRegion(key, den.x, den.y) end
    end
    if BH.syncMarkers then BH.syncMarkers() end
end

function BH.damageDen(id, amount)
    local den = BH.data().dens[id]
    if not den then return end
    den.hp = den.hp - amount
    den.lastAlert = BH.now()
    if BH.addProvocation then BH.addProvocation(den, 2) end
    if den.hp <= 0 then BH.destroyDen(id) end
end

function BH.wantedPop(den)
    local t = den.tier
    local w = { pup = 2 + t, hunter = 2 + t * 2, collector = 1 + t,
                scout = (t >= 2) and t or 0, decoy = (t >= 3) and (t - 1) or 0 }
    if den.type == "guardian" then w.hunter = w.hunter * 2 end
    if den.type == "scout" then w.scout = w.scout * 2 + 1 end
    if den.type == "storage" then w.collector = w.collector * 2 end
    if den.aggressive then
        for k, v in pairs(w) do w[k] = math.floor(v * 1.5) end
    end
    return w
end

local function processDen(den)
    if den.starving then return end
    local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
    local nearest = 99999
    for _, p in ipairs(BH.players()) do
        local dd = BH.dist(p:getX(), p:getY(), den.x, den.y)
        if dd < nearest then nearest = dd end
    end
    local budget = 0
    if nearest <= rings.inner then budget = 6
    elseif nearest <= rings.mid then budget = 3
    elseif nearest <= rings.outer then budget = 1 end
    if budget == 0 then return end
    if BH.opt("TerritorySpawnNeedsAwareness", false) and nearest > rings.inner
        and BH.territoryAware and BH.territoryAware(den) < 30 then return end
    if den.aggressive then budget = budget + 1 end
    budget = math.max(1, math.floor(budget * (BH.envSpawnMult and BH.envSpawnMult() or 1)))

    local want = BH.wantedPop(den)
    local order = { "scout", "hunter", "decoy", "pup", "collector" }
    if nearest <= rings.inner then order = { "hunter", "pup", "hunter", "decoy", "scout" } end
    for _, caste in ipairs(order) do
        while budget > 0 and (den.pop[caste] or 0) < (want[caste] or 0) do
            local z = BH.spawnNear(caste, den.x, den.y, den.z, 3, 8, den.id)
            if not z then return end
            den.pop[caste] = den.pop[caste] + 1
            budget = budget - 1
        end
    end
end

local function fireCheck(den)
    local sq = getCell():getGridSquare(den.x, den.y, den.z)
    if not sq then return end
    local ok, burning = pcall(function() return sq:haveFire() end)
    if ok and burning then BH.damageDen(den.id, 15) end
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    for id, den in pairs(BH.data().dens) do
        processDen(den)
        fireCheck(den)
    end
end)
