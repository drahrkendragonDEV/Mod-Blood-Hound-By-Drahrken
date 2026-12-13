
require "BH/core/Env"

local function sdata(p)
    local m = p:getModData()
    m.BHScent = m.BHScent or { v = 0 }
    return m.BHScent
end

function BH.scentOf(p)
    if not BH.opt("ScentEnabled", true) then return 0 end
    return sdata(p).v
end

Events.OnZombieDead.Add(function(zed)
    if isClient() or not BH.opt("ScentEnabled", true) then return end
    local killer = zed:getAttackedBy()
    if killer and instanceof(killer, "IsoPlayer") then
        local ok, name = pcall(function() return zed:getOutfitName() end)
        local isBH = ok and name and BH.OUTFIT_TO_CASTE[name]
        local s = sdata(killer)
        s.v = math.min(100, s.v + (isBH and 8 or 2))
    end
end)

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("ScentEnabled", true) then return end
    local rain = BH.rainLevel()
    for _, p in ipairs(BH.players()) do
        local s = sdata(p)
        s.v = math.max(0, s.v - (0.3 + rain * 1.2))
        if s.v > 40 then
            local pd = BH.playerData(p)
            pd.mark = math.min(100, pd.mark + s.v / 2000)
            if s.v > 60 and BH.unlockEntry then BH.unlockEntry(p, "scent", 1) end
        end
    end
end)
