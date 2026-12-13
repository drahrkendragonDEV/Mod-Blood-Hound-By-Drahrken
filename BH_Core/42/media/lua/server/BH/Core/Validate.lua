require "BH/Core/Util"

local function validate()
    local o = BH.override
    local keep, minDragged = BH.opt("OdorKeepMin", 5), BH.opt("OdorMinDragged", 10)
    if keep > minDragged then
        o.OdorKeepMin = minDragged
        print("[BH] OdorKeepMin ajustado para " .. minDragged .. " (nao pode exceder OdorMinDragged)")
    end
    local base, max = BH.opt("CamoBaseDoses", 2), BH.opt("CamoMaxDoses", 12)
    if max < base then
        o.CamoMaxDoses = base
        print("[BH] CamoMaxDoses ajustado para " .. base)
    end
    if BH.opt("MigrationMinDays", 20) > BH.opt("MigrationMaxDays", 45) then
        o.MigrationMaxDays = BH.opt("MigrationMinDays", 20)
        print("[BH] MigrationMaxDays ajustado para o minimo")
    end
    local hide, arrival = BH.opt("OdorHideDist", 60), BH.opt("OdorTeleArrival", 60)
    if arrival < 30 then
        o.OdorTeleArrival = 30
        print("[BH] OdorTeleArrival ajustado para 30")
    end
    BH.log("validacao concluida; hide", hide)
end

Events.OnInitGlobalModData.Add(function() if not isClient() then validate() end end)
