require "BH/dens/Provocation"
require "BH/core/Env"

local RING_BASE = { [0] = 0, 0.6, 1.2, 2.5 }
local NOTICED, DETECTED, LOSE = 30, 70, 50

local waterCache = setmetatable({}, { __mode = "k" })

local function hasWater(sq)
    local ok, r = pcall(function() return sq:has(IsoFlagType.water) end)
    if ok then return r end
    local ok2, r2 = pcall(function() return sq:Is(IsoFlagType.water) end)
    return ok2 and r2 or false
end

-- varredura 7x7 em torno do jogador, em cache de 5 minutos de jogo (como um irrigador que so reexamina por intervalo)
local function nearWater(p, now)
    local px, py = math.floor(p:getX()), math.floor(p:getY())
    local c = waterCache[p]
    if c and now - c.t < 5 / 60 and math.abs(c.x - px) <= 2 and math.abs(c.y - py) <= 2 then return c.near end
    local cell, near = getCell(), false
    for dx = -3, 3 do
        for dy = -3, 3 do
            if not near then
                local sq = cell:getGridSquare(px + dx, py + dy, 0)
                if sq and hasWater(sq) then near = true end
            end
        end
    end
    waterCache[p] = { x = px, y = py, t = now, near = near }
    return near
end

local function ringOf(d, rings, prev)
    local h = BH.opt("TerritoryHysteresis", 5)
    local function inside(r, lim) return d <= lim + ((prev >= r) and h or 0) end
    if inside(3, rings.inner) then return 3 end
    if inside(2, rings.mid) then return 2 end
    if inside(1, rings.outer) then return 1 end
    return 0
end

local function scoutsNear(den, p)
    local n = 0
    for z, st in pairs(BH.state) do
        if st.caste == "scout" and st.den == den.id and z:isAlive()
            and BH.dist(z:getX(), z:getY(), p:getX(), p:getY()) <= 25 then n = n + 1 end
    end
    return n
end

local function exposure(p, den, ring, now)
    local e = RING_BASE[ring]
    if e == 0 then return 0, {} end
    local f = {}
    if nearWater(p, now) then e = e * BH.opt("TerritoryWaterMask", 0.6); f.agua = true end
    local sq = p:getCurrentSquare()
    if sq and sq:isInARoom() then e = e * 0.7; f.abrigo = true end
    if p:isSneaking() then e = e * 0.6; f.furtivo = true elseif p:isRunning() then e = e * 1.3 end
    e = e * (BH.envDetect and BH.envDetect() or 1)
    e = e * (1 - 0.5 * (BH.rainLevel and BH.rainLevel() or 0))
    e = e * (1 + (BH.scentOf and BH.scentOf(p) or 0) / 100)
    if BH.camoIndifference then e = e * (1 - BH.camoIndifference(p, "scout")) end
    local sc = scoutsNear(den, p)
    if sc > 0 then e = e * (1 + 0.5 * math.min(sc, 3)); f.batedores = sc end
    return e, f
end

function BH.territoryAware(den)
    local best = 0
    for _, w in pairs(den.watch or {}) do
        if w.aw > best then best = w.aw end
    end
    return best
end

local function dispatchDefenders(den, p, now)
    if now - (den.reactAt or 0) < 2 / 60 then return end
    den.reactAt = now
    local limit = math.min(3, den.tier) * ((den.type == "guardian") and 2 or 1)
    local sent = 0
    for z, st in pairs(BH.state) do
        if sent >= limit then break end
        if st.den == den.id and (st.caste == "hunter") and z:isAlive() and not z:getTarget() then
            BH.sendTo(z, p:getX() + ZombRand(-4, 5), p:getY() + ZombRand(-4, 5), p:getZ())
            sent = sent + 1
        end
    end
end

local function onDetected(den, p, now)
    BH.Bus.emit("territoryDetected", den, p)
    if BH.setFlag then BH.setFlag(p, "territoryDetected") end
    if den.type == "scout" then
        BH.addProvocation(den, 10, p)
        for _, other in pairs(BH.data().dens) do
            if other ~= den and BH.dist(den.x, den.y, other.x, other.y) <= 150 then BH.addProvocation(other, 4, p) end
        end
    elseif den.type == "vengeful" then
        den.aggressive, den.aggressiveUntil = true, now + 24
    elseif den.type == "storage" or den.type == "incubator" then
        for z, st in pairs(BH.state) do
            if st.den == den.id and st.caste == "collector" and st.dissect then
                st.dissect = nil
                if (st.load or 0) > 0 then st.odorTrip = "back" end
            end
        end
    end
end

local function processDenTerritory(den, players, now)
    den.watch = den.watch or {}
    local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
    local present = {}
    for _, p in ipairs(players) do
        local name = p:getUsername() or "sp"
        local w = den.watch[name] or { aw = 0, ring = 0, state = "none" }
        local d = BH.dist(p:getX(), p:getY(), den.x, den.y)
        local ring = ringOf(d, rings, w.ring)
        if ring ~= w.ring then
            BH.Bus.emit(ring > w.ring and "territoryEnter" or "territoryExit", den, p, ring)
            w.ring = ring
        end
        local e, f = exposure(p, den, ring, now)
        w.e, w.f = e, f
        if ring > 0 then
            w.aw = math.min(100, w.aw + e * BH.opt("TerritoryDetectSpeed", 1.0) * 4)
            if e <= 0.01 then w.aw = math.max(0, w.aw - 1) end
        else
            w.aw = w.aw * 0.8
        end
        if w.state == "detected" and w.aw < LOSE then
            w.state = (w.aw >= NOTICED) and "noticed" or "none"
            BH.Bus.emit("territoryLost", den, p)
        elseif w.state ~= "detected" and w.aw >= DETECTED then
            w.state = "detected"
            onDetected(den, p, now)
        elseif w.state == "none" and w.aw >= NOTICED then
            w.state = "noticed"
            BH.Bus.emit("territoryNoticed", den, p)
            if BH.setFlag then BH.setFlag(p, "territoryNoticed") end
        elseif w.state == "noticed" and w.aw < NOTICED - 10 then
            w.state = "none"
        end
        if w.state == "detected" then
            BH.addProvocation(den, 1.5, p)
            dispatchDefenders(den, p, now)
        end
        den.watch[name] = w
        present[name] = true
    end
    for name, w in pairs(den.watch) do
        if not present[name] then
            w.aw = w.aw * 0.8
            if w.aw < 1 then den.watch[name] = nil end
        end
    end
    if den.aggressiveUntil and now > den.aggressiveUntil then
        den.aggressive, den.aggressiveUntil = false, nil
    end
end

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("TerritoryEnabled", true) then return end
    local now, players = BH.now(), BH.players()
    for _, den in pairs(BH.data().dens) do
        local ok, err = pcall(processDenTerritory, den, players, now)
        if not ok then BH.log("territorio", den.id, err) end
    end
end)

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "territoryDebug" then return end
    if not BH.isAdmin(player) or not BH.rateLimit(player, "terr", 2) then return end
    local lines = {}
    for _, den in pairs(BH.data().dens) do
        for name, w in pairs(den.watch or {}) do
            local flags = {}
            for k, v in pairs(w.f or {}) do flags[#flags + 1] = k .. "=" .. tostring(v) end
            lines[#lines + 1] = string.format("toca %d (%s t%d) %s anel %d consciencia %.0f %s exp %.2f [%s]",
                den.id, den.type, den.tier, name, w.ring, w.aw, w.state, w.e or 0, table.concat(flags, ","))
        end
    end
    if #lines == 0 then lines[1] = "sem jogadores monitorados por tocas" end
    sendServerCommand(player, "BH", "diag", { lines = lines })
end)
