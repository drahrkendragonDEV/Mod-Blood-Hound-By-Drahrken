
require "BH/rage/BloodRage"

local function reduceStress(p, v)
    local ok = pcall(function() p:getStats():remove(CharacterStat.STRESS, v) end)
    if not ok then
        pcall(function()
            local s = p:getStats()
            s:setStress(math.max(0, s:getStress() - v))
        end)
    end
end

local function addEndurance(p, v)
    pcall(function()
        local s = p:getStats()
        s:setEndurance(math.min(1, s:getEndurance() + v))
    end)
end

Events.OnZombieDead.Add(function(zed)
    if isClient() or not BH.opt("RageEffects", true) then return end
    local killer = zed:getAttackedBy()
    if not (killer and instanceof(killer, "IsoPlayer")) then return end
    local ok, name = pcall(function() return zed:getOutfitName() end)
    if not (ok and name and BH.OUTFIT_TO_CASTE[name]) then return end
    local pd = BH.playerData(killer)
    if pd.frozen or pd.level <= 0 then return end
    local md = killer:getModData()
    md.BHLustUntil = BH.now() + 0.03 * (1 + pd.level)
    md.BHLustActive = true
    if BH.unlockEntry then BH.unlockEntry(killer, "rage_intro", 2) end
end)

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("RageEffects", true) then return end
    for _, p in ipairs(BH.players()) do
        local pd = BH.playerData(p)
        local md = p:getModData()
        if not pd.frozen and pd.level > 0 then
            reduceStress(p, 0.002 * pd.level)
            if md.BHLustActive then
                if BH.now() < (md.BHLustUntil or 0) then
                    reduceStress(p, 0.02)
                    addEndurance(p, 0.02)
                else
                    md.BHLustActive = false
                    pcall(function()
                        local s = p:getStats()
                        s:setEndurance(math.max(0, s:getEndurance() - 0.2))
                        s:setFatigue(math.min(1, s:getFatigue() + 0.05))
                    end)
                    sendServerCommand(p, "BH", "alert", { kind = "say", text = "A sede passa. Resta o cansaco." })
                end
            end
        end
    end
end)
