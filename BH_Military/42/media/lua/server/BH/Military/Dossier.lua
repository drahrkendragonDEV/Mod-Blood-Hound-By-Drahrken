require "BH/Core/Util"
require "BH/Chronicle/JournalText"
if not BH.registerModule("military", 1, "1.11") then return end

function BH.dossier(p)
    local pd = BH.pdata(p)
    pd.dos = pd.dos or { doc = 0, skill = 0, kills = 0, base = 0, group = 0 }
    return pd.dos
end
function BH.learn(p, cat, amount)
    local d = BH.dossier(p)
    d[cat] = math.min(100, (d[cat] or 0) + amount)
    BH.Bus.emit("dossierChanged", p, cat, d[cat])
end
-- unico ponto de entrada; BH.addInterest e alias para compatibilidade
function BH.addInterest(p, n) BH.learn(p, "doc", n) end

function BH.nemesis(p)
    local pd = BH.pdata(p)
    pd.nem = pd.nem or { budget = 0, cool = {}, soldiersKilled = 0, queensKilled = 0, accepted = nil, hostile = false }
    return pd.nem
end

local function watching(p)
    return (BH.nemesis(p).watchUntil or 0) > BH.now()
end

function BH.observerNear(p)
    return BH.opt("OfficerAlwaysWatching", false) or watching(p)
end

function BH.patrolNear(x, y)
    if BH.opt("OfficerAlwaysWatching", false) then return true end
    for _, p in ipairs(BH.players()) do
        if watching(p) and BH.dist(p:getX(), p:getY(), x, y) <= 200 then return true end
    end
    return false
end

BH.Bus.on("sceneEnded", function(p, met, denied)
    BH.learn(p, "doc", met and 15 + (denied or 0) * 3 or 5)
end)
BH.Bus.on("officerAttacked", function(p)
    BH.nemesis(p).hostile = true
    BH.learn(p, "group", 20)
end)
BH.Bus.on("entryUnlocked", function(p, id, grade)
    if string.find(id, "origin") and BH.observerNear(p) then BH.learn(p, "skill", 8 * grade) end
end)
BH.Bus.on("denDestroyed", function(den)
    local p = den and den.lastAttackerName and BH.playerByName(den.lastAttackerName)
    if p and BH.patrolNear(den.x, den.y) then BH.learn(p, "kills", 6) end
end)
BH.Bus.on("queenKilled", function(den, killer)
    if killer then BH.nemesis(killer).queensKilled = BH.nemesis(killer).queensKilled + 1 end
end)
BH.Bus.on("camoStart", function(p) BH.learn(p, "skill", 2) end)

-- decaimento diario do dossie
Events.EveryDays.Add(function()
    if isClient() then return end
    for _, p in ipairs(BH.players()) do
        local d = BH.dossier(p)
        for k, v in pairs(d) do d[k] = math.max(0, v - 1) end
    end
end)

BH.Bus.on("pileStarted", function(x, y, z, n)
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), x, y) <= 60 then BH.learn(p, "kills", 4) end
    end
end)

BH.Bus.on("pileBurned", function(x, y, n)
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), x, y) <= 150 then BH.learn(p, "base", math.min(15, 3 + n * 0.3)) end
    end
end)

BH.Bus.on("camoLevelUp", function(p, level) BH.learn(p, "skill", 5) end)
