
require "BH/creatures/Controller"

local XP_PER_LEVEL = 100
local MAX_LEVEL = 10

local function loadToGroupSize(load)
    if load <= 0 then return 0 end
    if load < 10 then return 3 end
    if load < 30 then return 7 end
    return 14
end

function BH.effectiveRage(level, regionKey)
    local stage = BH.regionStage and BH.regionStage(regionKey) or 9
    return math.min(level, BH.STAGE_RAGE_CAP[stage] or 10)
end

local function applyAssist(helper, zed)
    if BH.opt("ShareMode", 1) ~= 1 then return end
    local t = zed:getTarget()
    if not t or not instanceof(t, "IsoPlayer") or t == helper then return end
    if BH.groupKey(t) == BH.groupKey(helper) then return end
    if BH.dist(helper:getX(), helper:getY(), t:getX(), t:getY()) > BH.opt("AssistRadius", 25) then return end
    local hd, td = BH.playerData(helper), BH.playerData(t)
    if td.level <= hd.level then return end
    if BH.now() < hd.assistCd then return end
    hd.xp = hd.xp + (td.level - hd.level) * 3 * BH.opt("AssistFactor", 0.5)
    hd.assistCd = BH.now() + 0.1
    if ZombRand(1000) < BH.opt("AssistLesserChance", 0.35) * 1000 then
        hd.lesserUntil = BH.now() + 24
    end
end

function BH.onBHKilledByPlayer(player, zed, caste, st)
    if BH.Bus then BH.Bus.emit("bhKilled", player, zed, caste) end
    applyAssist(player, zed)
    local pd = BH.playerData(player)
    if not pd.frozen then
        pd.xp = pd.xp + 5 * BH.opt("RageGain", 1.0)
        while pd.xp >= XP_PER_LEVEL * (pd.level + 1) and pd.level < MAX_LEVEL do
            pd.xp = pd.xp - XP_PER_LEVEL * (pd.level + 1)
            pd.level = pd.level + 1
            if BH.unlockEntry then BH.unlockEntry(player, "rage_intro", math.min(3, 1 + math.floor(pd.level / 3))) end
        end
        pd.mark = math.min(100, pd.mark + 1 + pd.level * 0.5)
    end
    if BH.unlockEntry then BH.unlockEntry(player, "hunter_basic", 2) end
    if st.load and st.load > 0 then
        local size = loadToGroupSize(st.load)
        if st.loadKind == "player" then size = size + 4 end
        local d = BH.data()
        d.raids[#d.raids + 1] = {
            kind = "retaliation", x = zed:getX(), y = zed:getY(), z = zed:getZ(),
            left = size, expires = BH.now() + 2, den = st.den,
        }
    end
end

function BH.clearRegion(key, x, y)
    local reg = BH.data().regions[key]
    if not reg then return end
    local mode = BH.opt("ClearMode", 1)
    reg.clearedAt = BH.now()
    for _, p in ipairs(BH.players()) do
        local pd = BH.playerData(p)
        if mode == 2 then pd.level, pd.xp, pd.mark, pd.frozen = 0, 0, 0, false
        else pd.frozen = true end
    end
    if mode == 2 then
        reg.state, reg.permanent = "cleared", true
    else
        reg.state = "silence"
        local mn, mx = BH.opt("MigrationMinDays", 20), BH.opt("MigrationMaxDays", 45)
        reg.migrateAt = BH.now() + (mn + ZombRand(math.max(1, mx - mn + 1))) * 24
    end
end

local function migrate(reg)
    local cx, cy = reg.key:match("(-?%d+),(-?%d+)")
    cx, cy = tonumber(cx) * BH.CELL_SIZE, tonumber(cy) * BH.CELL_SIZE
    for _ = 1, 20 do
        local x, y = cx + ZombRand(BH.CELL_SIZE), cy + ZombRand(BH.CELL_SIZE)
        local sq = getCell():getGridSquare(x, y, 0)
        if sq and sq:isFree(false) then
            if BH.seedCampaign then BH.seedCampaign(x, y) else BH.createDen("incubator", x, y, 0) end
            reg.state, reg.rampStart = "active", BH.now()
            for _, p in ipairs(BH.players()) do BH.playerData(p).frozen = false end
            return true
        end
    end
    return false
end

local function raidChance(player, reg)
    local pd = BH.playerData(player)
    if pd.frozen or reg.state ~= "active" then return 0, 0 end
    local ramp = 1.0
    if reg.rampStart ~= 0 then
        ramp = math.min(1.0, (BH.now() - reg.rampStart) / (BH.opt("RampDays", 21) * 24))
    end
    local lvl = BH.effectiveRage(pd.level, reg.key)
    local chance = BH.opt("RaidBaseChance", 0.05) * (pd.mark / 100) * (0.3 + lvl / MAX_LEVEL) * ramp
    if BH.now() < pd.lesserUntil then chance = chance * 0.5 end
    chance = math.max(chance, BH.opt("RaidFloorChance", 0.01))
    local threat = BH.baseThreat and BH.baseThreat(player) or 1
    chance = chance * threat
    local size = math.floor((2 + lvl * 3) * ramp * (1 + pd.mark / 100) * threat)
    return chance, math.min(size, BH.opt("RaidMaxSize", 30))
end

Events.EveryHours.Add(function()
    if isClient() then return end
    local d = BH.data()
    for _, reg in pairs(d.regions) do
        if reg.state == "silence" and BH.now() >= reg.migrateAt then migrate(reg) end
    end
    local done = {}
    for _, p in ipairs(BH.players()) do
        local pd = BH.playerData(p)
        local gk = BH.groupKey(p)
        pd.mark = math.max(0, pd.mark - 0.5)
        if not done[gk] then
            local reg = BH.region(p:getX(), p:getY())
            local chance, size = raidChance(p, reg)
            if reg.state == "active" and chance > 0 and ZombRand(1000) < chance * 1000 then
                d.raids[#d.raids + 1] = { kind = "base", group = gk, left = size, expires = BH.now() + 6 }
                done[gk] = true
            end
        end
    end
end)

local function groupTarget(groupKey)
    local best
    for _, p in ipairs(BH.players()) do
        if BH.groupKey(p) == groupKey and (not best or ZombRand(2) == 0) then best = p end
    end
    return best
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local d = BH.data()
    local wave = BH.opt("RaidWaveSize", 5)
    for i = #d.raids, 1, -1 do
        local r = d.raids[i]
        if r.left <= 0 or BH.now() > r.expires then
            table.remove(d.raids, i)
        else
            local n = math.min(wave, r.left)
            for _ = 1, n do
                local z
                if r.kind == "retaliation" then
                    z = BH.spawn("hunter", r.x + ZombRand(-30, 30), r.y + ZombRand(-30, 30), r.z, r.den)
                    if z then BH.sendTo(z, r.x, r.y, r.z) end
                else
                    local p = groupTarget(r.group)
                    if not p then break end
                    local a = ZombRand(360) * math.pi / 180
                    local caste = ZombRand(3) == 0 and "scout" or "hunter"
                    local size = (caste == "hunter" and BH.rollSize) and BH.rollSize(BH.playerData(p).level) or 0
                    z = BH.spawn(caste, p:getX() + math.cos(a) * 35, p:getY() + math.sin(a) * 35, 0, nil, { size = size })
                    if z then BH.sendTo(z, p:getX(), p:getY(), p:getZ()) end
                end
                r.left = r.left - 1
            end
        end
    end
end)
