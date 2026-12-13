
require "BH/knowledge/AntiBlood"

local function tdata(p)
    local m = p:getModData()
    m.BHTox = m.BHTox or { level = 0, contactAt = -99, lastHit = -99 }
    return m.BHTox
end

function BH.toxinLevel(p) return tdata(p).level end

function BH.toxinContact(player, st)
    local t = tdata(player)
    local now = BH.now()
    if now - t.lastHit < 0.0007 then return end
    t.lastHit, t.contactAt = now, now
    t.level = math.min(100, t.level + BH.opt("ToxinPerHit", 8))
    if BH.unlockEntry then BH.unlockEntry(player, "toxin", 1) end
end

local function cancelKnox(p)
    pcall(function()
        local bd = p:getBodyDamage()
        if bd:isInfected() then
            bd:setInfected(false)
            bd:setInfectionLevel(0)
            bd:setInfectionTime(-1.0)
            bd:setInfectionMortalityDuration(-1.0)
        end
    end)
end

local function effects(p, lvl)
    pcall(function()
        local st = p:getStats()
        if lvl >= 25 then st:set(CharacterStat.ENDURANCE, math.max(0, st:get(CharacterStat.ENDURANCE) - 0.01 * (lvl / 25))) end
        if lvl >= 50 then st:set(CharacterStat.FATIGUE, math.min(1, st:get(CharacterStat.FATIGUE) + 0.005)) end
    end)
    if lvl >= 80 then pcall(function() p:getBodyDamage():ReduceGeneralHealth(0.3) end) end
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    for _, p in ipairs(BH.players()) do
        local t = tdata(p)
        if BH.opt("BHCancelKnox", true) and BH.now() - t.contactAt < 0.05 then cancelKnox(p) end
        if t.level > 0 then
            effects(p, t.level)
            t.level = math.max(0, t.level - BH.opt("ToxinDecay", 0.5))
            if t.level >= 50 and BH.unlockEntry then BH.unlockEntry(p, "toxin", 2) end
        end
    end
end)

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "useAntidote" then return end
    local inv = player:getInventory()
    if not inv:containsType("BHAntidote") then return end
    local item = inv:FindAndReturn("BHAntidote")
    if item then inv:Remove(item) end
    local t = tdata(player)
    t.level = math.max(0, t.level - 60)
    if BH.camoAntidote then BH.camoAntidote(player) end
    pcall(function() player:getXp():AddXP(Perks.BH_AntiBlood, 12) end)
    if BH.unlockEntry then BH.unlockEntry(player, "toxin", 3) end
end)
