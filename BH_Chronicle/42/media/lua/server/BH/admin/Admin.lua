
require "BH/knowledge/Onboarding"

local function isAdmin(player)
    return BH.isAdmin(player)
end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or not isAdmin(player) then return end
    if command == "invokeNomad" then
        local m = BH.opt("NomadMode", 2)
        if m == 1 or m == 2 then return end
        BH.startNomad(BH.regionKey(player:getX(), player:getY()), player:getX(), player:getY(), "admin")
    elseif command == "debugDen" then
        BH.createDen("incubator", math.floor(player:getX()) + 20, math.floor(player:getY()), 0)
    elseif command == "seedCampaign" then
        BH.seedCampaign(math.floor(player:getX()) + 60, math.floor(player:getY()))
    elseif command == "skipStage" then
        for _, c in pairs(BH.data().campaigns) do if c.stage < 8 then c.stage = c.stage + 1 end end
    elseif command == "killAlpha" then
        BH.alpha().alive = false
    end
end)

function BH.debugDen(player)
    return BH.createDen("incubator", math.floor(player:getX()) + 20, math.floor(player:getY()), 0)
end
