
require "BH/core/Data"

function BH.spawn(caste, x, y, z, denId, opts)
    opts = opts or {}
    if BH.activeCount() >= BH.opt("MaxActive", 60) then return nil end
    if BH.canSpawnAt and not BH.canSpawnAt(x, y) then return nil end
    local c = BH.CASTES[caste]
    if not c then return nil end
    local size = opts.size or 0
    local outfit = BH.sizedOutfit(caste, size) or c.outfit
    local mult = BH.opt("HealthMult", 3.0) * (1 + 0.75 * size)
    if caste == "queen" then
        local form = BH.QUEEN_FORMS[opts.form or "standard"]
        outfit = form.outfit
        mult = mult * form.healthMult
    end
    if caste == "alpha" then mult = mult * (opts.scale or 1) end
    local ok, zed = pcall(function()
        return VirtualZombieManager.instance:createRealZombieNow(x, y, z)
    end)
    if not ok or not zed then return nil end
    if BH.noteSpawn then BH.noteSpawn(x, y) end
    pcall(function() zed:dressInPersistentOutfit(outfit) end)
    pcall(function() zed:setHealth(zed:getHealth() * mult) end)
    BH.state[zed] = { caste = caste, den = denId, load = 0, form = opts.form, size = size }
    if caste == "queen" and not opts.mobile then pcall(function() zed:setCanWalk(false) end) end
    return zed
end

function BH.spawnNear(caste, cx, cy, cz, rmin, rmax, denId, opts)
    for _ = 1, 8 do
        local a = ZombRand(360) * math.pi / 180
        local r = rmin + ZombRand(math.max(1, rmax - rmin))
        local x, y = math.floor(cx + math.cos(a) * r), math.floor(cy + math.sin(a) * r)
        local sq = getCell():getGridSquare(x, y, cz)
        if sq and sq:isFree(false) then
            return BH.spawn(caste, x + 0.5, y + 0.5, cz, denId, opts)
        end
    end
    return nil
end

function BH.sendTo(zed, x, y, z)
    pcall(function() zed:pathToLocation(math.floor(x), math.floor(y), math.floor(z)) end)
end
