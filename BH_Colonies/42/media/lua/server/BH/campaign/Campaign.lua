

local function campaigns() return BH.data().campaigns end
local function denOf(id) return BH.data().dens[id] end

function BH.regionStage(key)
    local best
    for _, c in pairs(campaigns()) do
        if c.region == key and (not best or c.stage < best) and c.stage < 9 then best = c.stage end
    end
    return best
end

function BH.seedCampaign(x, y, opts)
    opts = opts or {}
    local den = BH.createDen("incubator", x, y, 0)
    den.role = "A"
    local id = 1
    for k in pairs(campaigns()) do if k >= id then id = k + 1 end end
    den.campaign = id
    local c = {
        id = id, region = BH.regionKey(x, y), stage = 1,
        colonies = { A = den.id }, support = {}, targetTier = 1,
        cocoon = nil, origin = opts.origin or "seed",
    }
    campaigns()[id] = c
    return c, den
end

local function randomSpot(den, dist)
    for _ = 1, 30 do
        local a = ZombRand(360) * math.pi / 180
        local x, y = math.floor(den.x + math.cos(a) * dist), math.floor(den.y + math.sin(a) * dist)
        local sq = getCell():getGridSquare(x, y, 0)
        if sq and sq:isFree(false) then return x, y end
    end
end
BH.randomSpot = randomSpot

local function foundColony(c, role, parent)
    local x, y = randomSpot(parent, BH.opt("ColonyDistance", 350))
    if not x then return nil end
    local den = BH.createDen("incubator", x, y, 0, parent.id)
    den.role, den.campaign = role, c.id
    c.colonies[role] = den.id
    return den
end

function BH.buildSupport(c, den)
    for _, t in ipairs(BH.SUPPORT_DENS) do
        local cur = c.support[t] and denOf(c.support[t])
        if not cur then
            local x, y = randomSpot(den, 80)
            if x then
                local s = BH.createDen(t, x, y, 0, den.id)
                s.campaign = c.id
                c.support[t] = s.id
            end
        end
    end
end

local function supportComplete(c)
    for _, t in ipairs(BH.SUPPORT_DENS) do
        if not (c.support[t] and denOf(c.support[t])) then return false end
    end
    return true
end

local function networkAtTier(c, tier)
    for _, den in pairs(BH.data().dens) do
        if den.campaign == c.id and den.tier < tier then return false end
    end
    return true
end

local function liveRoles(c)
    local n = 0
    for _, role in ipairs({ "A", "B", "C", "D", "E" }) do
        if c.colonies[role] and denOf(c.colonies[role]) then n = n + 1 end
    end
    return n
end

local function adjacentAtTier(c, tier)
    for _, role in ipairs({ "B", "C", "D", "E" }) do
        local den = c.colonies[role] and denOf(c.colonies[role])
        if den and den.tier < tier then return false end
    end
    return true
end

local function tierUpStep(c)
    local chance = 1 / math.max(1, BH.opt("TierUpHours", 240) / 10)
    for _, den in pairs(BH.data().dens) do
        if den.campaign == c.id and den.tier < c.targetTier and ZombRand(1000) < chance * 1000 then
            den.tier = den.tier + 1
            den.biomass = math.max(den.biomass, BH.TIER_BIOMASS[math.min(den.tier, #BH.TIER_BIOMASS)])
        end
    end
end

local function advance(c)
    local A = c.colonies.A and denOf(c.colonies.A)
    if not A and c.stage < 7 then
        -- rede perdeu a incubadora inicial: casulo no ultimo ponto vivo
        for _, id in pairs(c.colonies) do A = A or denOf(id) end
        if A then c.stage = 6 else c.stage = 9 return end
    end
    tierUpStep(c)

    if c.stage == 1 then
        BH.buildSupport(c, A)
        if supportComplete(c) and A.biomass >= BH.TIER_BIOMASS[2] * 0.5 then c.stage = 2 end
    elseif c.stage == 2 then
        if foundColony(c, "B", A) then c.targetTier = 2; c.stage = 3 end
    elseif c.stage == 3 then
        if networkAtTier(c, 2) then
            local C, D = foundColony(c, "C", A), foundColony(c, "D", A)
            if C and D then c.targetTier = 3; c.stage = 4 end
        end
    elseif c.stage == 4 then
        if networkAtTier(c, 3) then
            c.targetTier = 4
            c.nomadQueen = { wandering = true }
            c.stage = 5
        end
    elseif c.stage == 5 then
        if A.tier >= 4 and foundColony(c, "E", A) then c.stage = 6 end
    elseif c.stage == 6 then
        if adjacentAtTier(c, 3) and not c.cocoon then
            local x, y = randomSpot(A, BH.opt("ColonyDistance", 350) * 2)
            if x then c.cocoon = { x = x, y = y, progress = 0 }; c.stage = 7 end
        end
    end

    if c.stage == 7 and c.cocoon then
        local lost = 5 - liveRoles(c)
        c.cocoon.progress = c.cocoon.progress + 1 + lost * BH.opt("CocoonAccelPerLoss", 0.35)
        if c.cocoon.progress >= BH.opt("CocoonHours", 336) then
            c.stage = 8
            BH.startNomad(c.region, c.cocoon.x, c.cocoon.y, "campaign", c.id)
        end
    end
end

Events.EveryHours.Add(function()
    if isClient() or not BH.opt("CampaignEnabled", true) then return end
    for _, c in pairs(campaigns()) do
        if c.stage < 8 then advance(c) end
    end
end)
