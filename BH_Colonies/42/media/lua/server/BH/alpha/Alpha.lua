
require "BH/campaign/Migrants"

function BH.alpha()
    local d = BH.data()
    d.alpha = d.alpha or { exists = false, alive = false, cycles = 0, state = nil,
        cost = 0, corpseX = 0, corpseY = 0, sacrificeAt = 0, sacrifice = nil }
    return d.alpha
end

function BH.networkPower()
    local power = 0
    for _, den in pairs(BH.data().dens) do
        if den.type == "incubator" then power = power + den.tier * 10 + den.biomass * 0.05
        else power = power + den.tier * 2 end
    end
    return power
end

function BH.alphaScale()
    local a = BH.alpha()
    local s = 1 + math.min(BH.networkPower() / 200, 5) + a.cycles * 0.15
    return math.min(s, BH.opt("AlphaMaxScale", 6))
end

function BH.spawnAlpha(x, y, z)
    local a = BH.alpha()
    local zed = BH.spawn("alpha", x, y, z, nil, { scale = BH.alphaScale() })
    if not zed then a.sacrificeAt = BH.now() + 1; return false end
    a.exists, a.alive, a.state, a.sacrifice = true, true, nil, nil
    if BH.alert then BH.alert("alpha", "O Blood Hunter caminha de novo.", x, y) end
    return true
end

function BH.onNomadCompleted(den)
    local a = BH.alpha()
    den.aggressive = true
    den.prov = 50
    if a.exists and a.alive then a.cycles = a.cycles + 1 return end
    a.exists = true
    BH.spawnAlpha(den.x, den.y, den.z)
end

function BH.onAlphaDeath(zed)
    local a = BH.alpha()
    a.alive, a.state = false, "awaiting"
    a.corpseX, a.corpseY = zed:getX(), zed:getY()
    a.cost = BH.opt("AlphaSacrificeCost", 600) + a.cycles * BH.opt("AlphaCostPerCycle", 150)
    a.sacrificeAt = BH.now() + 6
    a.sacrifice = nil
end

local function strongestIncubator()
    local best
    for _, den in pairs(BH.data().dens) do
        if den.type == "incubator" and (not best or den.tier > best.tier) then best = den end
    end
    return best
end

local function spawnSacrificialNomad(den)
    local a = BH.alpha()
    a.sacrifice = { phase = "collecting", biomass = 0, x = den.x, y = den.y, home = den.id }
    a.state = "sacrificing"
    if BH.alert then BH.alert("prephase", "Algo antigo se agita. O Blood Hunter vai voltar.",
        math.floor(den.x / 300) * 300, math.floor(den.y / 300) * 300) end
    return true
end

local function dropBiomass(a)
    local s = a.sacrifice
    local den = strongestIncubator()
    if den and s then BH.addBiomass(den, s.biomass * 0.25) end
    a.sacrifice = nil
    a.state = "awaiting"
    a.sacrificeAt = BH.now() + BH.opt("SacrificeRetryHours", 96)
end

function BH.onSacrificialNomadDeath()
    local a = BH.alpha()
    BH.sacZed = nil
    if a.state == "sacrificing" then dropBiomass(a) end
end

function BH.depositToNomad(amount)
    local a = BH.alpha()
    if a.state ~= "sacrificing" or not a.sacrifice or a.sacrifice.phase ~= "collecting" then return false end
    a.sacrifice.biomass = a.sacrifice.biomass + amount
    if a.sacrifice.biomass >= a.cost then a.sacrifice.phase = "travelling" end
    return true
end

local function materializeRitual(a)
    if BH.sacZed and BH.sacZed:isAlive() then return end
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), a.corpseX, a.corpseY) < 100 then
            local z = BH.spawn("queen", a.corpseX, a.corpseY, 0, nil, { form = "nomad", mobile = false })
            if z then BH.state[z].alphaSacrifice = true; BH.sacZed = z end
            return
        end
    end
end

local function completeRitual(a)
    a.cycles = a.cycles + 1
    a.sacrifice = nil
    if BH.sacZed and BH.sacZed:isAlive() then
        BH.state[BH.sacZed].consumed = true
        pcall(function() BH.sacZed:removeFromWorld(); BH.sacZed:removeFromSquare() end)
    end
    BH.sacZed = nil
    BH.spawnAlpha(a.corpseX, a.corpseY, 0)
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local a = BH.alpha()
    if not a.exists or a.alive then return end

    if a.state == "awaiting" and BH.now() >= (a.sacrificeAt or 0) then
        local den = strongestIncubator()
        if den then spawnSacrificialNomad(den)
        elseif BH.opt("AlphaPermanentRebirth", true) == false then a.exists = false end
    end

    local s = a.sacrifice
    if a.state == "sacrificing" and s then
        if s.phase == "travelling" then
            s.x = s.x + (a.corpseX - s.x) * 0.02
            s.y = s.y + (a.corpseY - s.y) * 0.02
            if BH.dist(s.x, s.y, a.corpseX, a.corpseY) < 5 then
                s.phase = "ritual"
                s.ritualEnd = BH.now() + BH.opt("RitualMinutes", 90) / 60
                if BH.alert then BH.alert("ritual", "O ritual comecou. Ainda da tempo de impedi-lo.", a.corpseX, a.corpseY) end
            end
        elseif s.phase == "ritual" then
            materializeRitual(a)
            if BH.now() >= s.ritualEnd then completeRitual(a) end
        end
    end
end)
