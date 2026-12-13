
require "BH/Config"

BH.state = setmetatable({}, { __mode = "k" })

function BH.data()
    local d = ModData.getOrCreate("BH_World")
    d.dens = d.dens or {}
    d.nextId = d.nextId or 1
    d.regions = d.regions or {}
    d.raids = d.raids or {}
    d.groups = d.groups or {}
    d.campaigns = d.campaigns or {}
    d.markers = d.markers or {}
    d.traps = d.traps or {}
    return d
end

local function safehouseKey(p)
    local ok, sh = pcall(function() return SafeHouse.hasSafehouse(p) end)
    if ok and sh then return "sh:" .. sh:getX() .. "," .. sh:getY() end
end

local function factionKey(p)
    local ok, f = pcall(function() return Faction.getPlayerFaction(p) end)
    if ok and f then return "fa:" .. f:getName() end
end

function BH.groupKey(p)
    local mode = BH.opt("ShareMode", 1)
    local key
    if mode == 2 or mode == 4 then key = safehouseKey(p) end
    if not key and (mode == 3 or mode == 4) then key = factionKey(p) end
    return key or ("pl:" .. (p:getUsername() or "sp"))
end

function BH.playerData(p)
    local d = BH.data()
    local k = BH.groupKey(p)
    d.groups[k] = d.groups[k] or { level = 0, xp = 0, mark = 0, frozen = false, lesserUntil = 0, assistCd = 0 }
    return d.groups[k]
end

function BH.region(x, y)
    local d = BH.data()
    local k = BH.regionKey(x, y)
    d.regions[k] = d.regions[k] or { key = k, state = "active", rampStart = 0, migrateAt = 0, permanent = false }
    return d.regions[k]
end

function BH.activeCount()
    local n = 0
    for z, _ in pairs(BH.state) do
        if z and z:isAlive() then n = n + 1 end
    end
    return n
end

function BH.nearestDen(x, y, maxDist)
    local best, bestD = nil, maxDist or 150
    for _, den in pairs(BH.data().dens) do
        local dd = BH.dist(x, y, den.x, den.y)
        if dd < bestD then best, bestD = den, dd end
    end
    return best
end

function BH.playerByName(name)
    for _, p in ipairs(BH.players()) do
        if (p:getUsername() or "sp") == name then return p end
    end
end
