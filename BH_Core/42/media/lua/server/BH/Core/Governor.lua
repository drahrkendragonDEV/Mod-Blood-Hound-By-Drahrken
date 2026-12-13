
require "BH/core/Env"

local cache = {}

local function countNear(p)
    local n = 0
    for z, _ in pairs(BH.state) do
        if z:isAlive() and BH.dist(z:getX(), z:getY(), p:getX(), p:getY()) < 120 then n = n + 1 end
    end
    return n
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    cache = {}
    for _, p in ipairs(BH.players()) do cache[p] = countNear(p) end
end)

function BH.canSpawnAt(x, y)
    local cap = BH.opt("MaxPerPlayer", 40)
    for p, n in pairs(cache) do
        if BH.dist(p:getX(), p:getY(), x, y) < 120 and n >= cap then return false end
    end
    return true
end

function BH.noteSpawn(x, y)
    for p, n in pairs(cache) do
        if BH.dist(p:getX(), p:getY(), x, y) < 120 then cache[p] = n + 1 end
    end
end
