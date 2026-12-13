require "BH/dens/Provocation"

-- Golpe em area do individuo colossal (hoje a Rainha Nomade): linha de tiles a frente dela. So dispara se houver alvos
-- nessa linha e so atinge o que esta nela: sobreviventes, zumbis, corpos e estruturas (nunca o chao nem a vegetacao).
local function enabled() return BH.opt("QueenSlamEnabled", true) end

local function paramsFor(zed, st)
    if st.caste == "queen" and st.form == "nomad" then
        return { length = BH.opt("QueenSlamLength", 5), width = BH.opt("QueenSlamWidth", 1) }
    end
    return nil
end

local function hasFlag(o, name)
    local flag = IsoFlagType and IsoFlagType[name]
    if not flag then return false end
    local ok, r = pcall(function() return o:getProperties():has(flag) end)
    if ok and r ~= nil then return r end
    local ok2, r2 = pcall(function() return o:getProperties():Is(flag) end)
    return ok2 and r2 or false
end

local function structureKind(o)
    if instanceof(o, "IsoThumpable") then return "built" end
    if instanceof(o, "IsoDoor") or instanceof(o, "IsoWindow") then return "world" end
    if instanceof(o, "IsoTree") or instanceof(o, "IsoWorldInventoryObject") or instanceof(o, "IsoDeadBody") then return nil end
    if hasFlag(o, "solidfloor") or hasFlag(o, "vegitation") then return nil end
    for _, f in ipairs({ "collideN", "collideW", "solid", "solidtrans", "windowN", "windowW", "DoorWallN", "DoorWallW" }) do
        if hasFlag(o, f) then return "world" end
    end
    return nil
end

local function isOurs(z)
    if BH.state[z] then return true end
    if z:getModData().BHHost then return true end
    local ok, name = pcall(function() return z:getOutfitName() end)
    return ok and name and BH.OUTFIT_TO_CASTE[name] ~= nil
end

local function gather(sq, zed, structMode)
    local r = { players = {}, zombies = {}, body = nil, structs = {}, vehicle = nil }
    local mov = sq:getMovingObjects()
    for i = 0, mov:size() - 1 do
        local m = mov:get(i)
        if instanceof(m, "IsoPlayer") and m:isAlive() then r.players[#r.players + 1] = m
        elseif instanceof(m, "IsoZombie") and m ~= zed and m:isAlive() and not isOurs(m) then r.zombies[#r.zombies + 1] = m end
    end
    local okB, body = pcall(function() return sq:getDeadBody() end)
    if okB then r.body = body end
    if structMode > 1 then
        local objs = sq:getObjects()
        for i = 0, objs:size() - 1 do
            local o = objs:get(i)
            local k = structureKind(o)
            if k and (structMode == 3 or k == "built") then r.structs[#r.structs + 1] = o end
        end
        local okV, veh = pcall(function() return sq:getVehicleContainer() end)
        if okV then r.vehicle = veh end
    end
    return r
end

local function direction(zed)
    local t = zed:getTarget()
    local dx, dy
    if t then
        dx, dy = t:getX() - zed:getX(), t:getY() - zed:getY()
    else
        local ok, v = pcall(function() return zed:getForwardDirection() end)
        if ok and v then dx, dy = v:getX(), v:getY() else return 1, 0 end
    end
    local a = math.atan2(dy, dx)
    local step = math.floor(a / (math.pi / 4) + 0.5) % 8
    local dirs = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }
    return dirs[step + 1][1], dirs[step + 1][2]
end

local function area(zed, p)
    local sx, sy = direction(zed)
    local px, py = -sy, sx
    local qx, qy, qz = math.floor(zed:getX()), math.floor(zed:getY()), math.floor(zed:getZ())
    local half = math.floor((p.width - 1) / 2)
    local out = {}
    for k = 1, p.length do
        for o = -half, half do
            local sq = getCell():getGridSquare(qx + sx * k + px * o, qy + sy * k + py * o, qz)
            if sq then out[#out + 1] = sq end
        end
    end
    return out, sx, sy
end

local function splat(sq)
    pcall(function()
        local chunk = sq:getChunk()
        for _ = 1, 3 do chunk:addBloodSplat(sq:getX() + ZombRand(100) / 100, sq:getY() + ZombRand(100) / 100, sq:getZ(), ZombRand(8)) end
    end)
end

local function destroyStructure(zed, o, sq)
    if instanceof(o, "IsoThumpable") or instanceof(o, "IsoDoor") or instanceof(o, "IsoWindow") then
        pcall(function() o:Damage(1000000) end)
        pcall(function() o:Thump(zed, 99) end)
        local gone = false
        pcall(function() gone = o:isDestroyed() end)
        if gone then return end
    end
    pcall(function() sq:transmitRemoveItemFromSquare(o) end)
    pcall(function() sq:RemoveTileObject(o) end)
end

local function smite(p, zed)
    if BH.opt("QueenSlamPlayers", 1) == 1 then
        local ok = pcall(function() p:Kill(zed) end)
        if not ok and BH.healthCap then BH.healthCap(p, 0) end
    elseif BH.healthCap then
        BH.healthCap(p, 5)
    end
    BH.Bus.emit("queenSlamHit", p, zed)
end

local function evaluate(zed, tiles, structMode)
    local pl, zo, st = 0, 0, 0
    for _, sq in ipairs(tiles) do
        local r = gather(sq, zed, structMode)
        pl, zo, st = pl + #r.players, zo + #r.zombies, st + #r.structs + (r.vehicle and 1 or 0)
    end
    if pl >= 1 or zo >= 3 then return true end
    if st >= 1 then
        for _, p in ipairs(BH.players()) do
            if BH.dist(p:getX(), p:getY(), zed:getX(), zed:getY()) <= 25 then return true end
        end
    end
    return false
end

local function execute(zed, params)
    local structMode = BH.opt("QueenSlamStructures", 3)
    local tiles = area(zed, params)
    if not evaluate(zed, tiles, structMode) then return false end
    for _, sq in ipairs(tiles) do
        local r = gather(sq, zed, structMode)
        for _, p in ipairs(r.players) do smite(p, zed) end
        for _, z in ipairs(r.zombies) do pcall(function() z:Kill(zed) end) end
        if r.body then
            pcall(function() sq:removeCorpse(r.body, true) end)
            splat(sq)
        end
        for _, o in ipairs(r.structs) do destroyStructure(zed, o, sq) end
        if r.vehicle then
            pcall(function()
                for i = 0, r.vehicle:getPartCount() - 1 do
                    local part = r.vehicle:getPartByIndex(i)
                    if part and part:getInventoryItem() then
                        part:setCondition(0)
                        pcall(function() r.vehicle:transmitPartCondition(part) end)
                    end
                end
            end)
        end
        pcall(function() getWorldSoundManager():addSound(nil, sq:getX(), sq:getY(), sq:getZ(), 40, 60) end)
    end
    if BH.signature and tiles[1] then BH.signature(tiles[1]) end
    BH.Bus.emit("queenSlam", zed, #tiles)
    return true
end

-- chamado pelo Controller a cada decisao da rainha (cerca de meio segundo)
BH.slamTick = function(zed, st)
    if not enabled() then return end
    local params = paramsFor(zed, st)
    if not params then return end
    if BH.now() < (st.slamCd or 0) then return end
    if st.slamWind then
        st.slamWind = st.slamWind - 1
        if st.slamWind <= 0 then
            st.slamWind = nil
            if execute(zed, params) then st.slamCd = BH.now() + BH.opt("QueenSlamCooldownHours", 0.25) end
        end
        return
    end
    local tiles = area(zed, params)
    if evaluate(zed, tiles, BH.opt("QueenSlamStructures", 3)) then
        st.slamWind = 3
        for _, p in ipairs(BH.players()) do
            if BH.dist(p:getX(), p:getY(), zed:getX(), zed:getY()) <= 30 then
                sendServerCommand(p, "BH", "alert", { kind = "say", text = "O chao treme. Algo enorme se prepara para golpear." })
            end
        end
    end
end
