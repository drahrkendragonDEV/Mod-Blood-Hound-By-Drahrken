
require "BH/campaign/Nomad"

local function activeCampaigns()
    local n = 0
    for _, c in pairs(BH.data().campaigns) do if c.stage < 9 then n = n + 1 end end
    return n
end

local function tooCloseToPlayers(x, y)
    local minD = BH.opt("MigrantMinPlayerDist", 500)
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), x, y) < minD then return true end
    end
    local ok, houses = pcall(function() return SafeHouse.getSafehouseList() end)
    if ok and houses then
        for i = 0, houses:size() - 1 do
            local sh = houses:get(i)
            if BH.dist(sh:getX(), sh:getY(), x, y) < minD * 0.6 then return true end
        end
    end
    return false
end

local function regionBlocked(key, now)
    local reg = BH.data().regions[key]
    if not reg then return false end
    if reg.state == "silence" or reg.permanent then return true end
    local protect = BH.opt("MigrantProtectDays", 14) * 24
    return reg.clearedAt and (now - reg.clearedAt) < protect
end

local function pickLandingSpot(tries)
    local players = BH.players()
    if #players == 0 then return nil end
    for _ = 1, tries do
        local p = players[ZombRand(#players) + 1]
        local ang = ZombRand(360) * math.pi / 180
        local dist = 700 + ZombRand(1200)
        local x, y = math.floor(p:getX() + math.cos(ang) * dist), math.floor(p:getY() + math.sin(ang) * dist)
        local sq = getCell():getGridSquare(x, y, 0)
        if sq and sq:isFree(false) and not tooCloseToPlayers(x, y) then return x, y end
    end
end

Events.EveryHours.Add(function()
    if isClient() or not BH.opt("MigrantEnabled", true) then return end
    local d = BH.data()
    d.migrant = d.migrant or { nextCheck = 0, lastAt = 0 }
    local m, now = d.migrant, BH.now()
    if now < m.nextCheck then return end
    m.nextCheck = now + BH.opt("MigrantCheckHours", 48)
    if activeCampaigns() >= BH.opt("MigrantMaxCampaigns", 3) then return end
    local pressure = math.min(1.0, (now - m.lastAt) / (24 * 30))
    local chance = BH.opt("MigrantBaseChance", 0.08) * (0.5 + pressure)
    if ZombRand(1000) >= chance * 1000 then return end
    local x, y = pickLandingSpot(15)
    if not x or regionBlocked(BH.regionKey(x, y), now) then return end
    local c = BH.seedCampaign(x, y, { origin = "migrant" })
    m.lastAt = now
    print("[BH] rainha migrante pousou em " .. x .. "," .. y)
end)
