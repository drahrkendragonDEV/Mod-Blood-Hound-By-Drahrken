
require "BH/core/Data"

function BH.isNight()
    local t = getGameTime():getTimeOfDay()
    return t < 6 or t >= 21
end

function BH.rainLevel()
    local ok, v = pcall(function() return getClimateManager():getPrecipitationIntensity() end)
    return ok and (v or 0) or 0
end

function BH.envDetect()
    local f = 1
    if BH.isNight() then f = f * BH.opt("NightDetectMult", 1.4) end
    return f * (1 - 0.3 * math.min(1, BH.rainLevel()))
end

function BH.envSpawnMult()
    if BH.isNight() then return BH.opt("NightSpawnMult", 1.3) end
    return 1
end
