require "BH/Core/Util"

function BH.camoStage(over)
    if over <= 0 then return 0 end
    if over <= 1 then return 1 end
    if over <= BH.opt("CamoLethalOver", 3) then return 2 end
    return 3
end
