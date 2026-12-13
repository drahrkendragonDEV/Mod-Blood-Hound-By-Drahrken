require "BH/core/Data"
require "BH/core/Env"

local CELL = 8
local CASTE_ATTR = { collector = 0.35, scout = 0.25, hunter = 0.10 }

local function od()
    local d = BH.data()
    d.odor2 = d.odor2 or { cells = {} }
    return d.odor2
end

local function ckey(ix, iy) return ix .. "," .. iy end

local function countBodies(sq)
    local ok, n = pcall(function() return sq:getDeadBodys():size() end)
    return ok and n or 0
end

local function findPile(x, y, z)
    local c = od().cells[ckey(math.floor(x / CELL), math.floor(y / CELL))]
    if not c then return nil end
    for _, r in ipairs(c.list) do
        if r.x == x and r.y == y and r.z == z then return r, c end
    end
end

local function activate(x, y, z, n)
    local r = findPile(x, y, z)
    if r then
        if n > r.n then r.n, r.t = n, BH.now() end
        return false
    end
    local ix, iy = math.floor(x / CELL), math.floor(y / CELL)
    local k = ckey(ix, iy)
    local o = od()
    local c = o.cells[k]
    if not c then c = { ix = ix, iy = iy, list = {} }; o.cells[k] = c end
    c.list[#c.list + 1] = { x = x, y = y, z = z, n = n, t = BH.now() }
    if BH.Bus then BH.Bus.emit("pileStarted", x, y, z, n) end
    return true
end

BH.pileActivate = activate

local function recordWeight(r, now)
    if r.b then
        if now - r.b >= BH.opt("BurnedOdorHours", 48) then return 0 end
        return r.n * BH.opt("OdorBurnMult", 2)
    end
    local life = BH.opt("CorpseOdorHours", 72)
    local age = now - r.t
    if age >= life then return 0 end
    if age <= life / 2 then return r.n end
    return r.n * (1 - 0.8 * (age - life / 2) / (life / 2))
end

function BH.corpseHandled(p)
    p:getModData().BHCorpseT = BH.now()
end

Events.OnClientCommand.Add(function(module, command, player)
    if module == "BH" and command == "corpseHandled" and BH.rateLimit(player, "corpse", 1) then BH.corpseHandled(player) end
end)

local function carrying(p)
    local ok, res = pcall(function()
        for _, item in ipairs({ p:getPrimaryHandItem(), p:getSecondaryHandItem() }) do
            if item and string.find(item:getType(), "^Corpse") then return true end
        end
        return false
    end)
    return ok and res
end

local function scanAround(p)
    local cell = getCell()
    local px, py, pz = math.floor(p:getX()), math.floor(p:getY()), math.floor(p:getZ())
    local started = false
    for dx = -4, 4 do
        for dy = -4, 4 do
            local sq = cell:getGridSquare(px + dx, py + dy, pz)
            if sq then
                local n = countBodies(sq)
                if n >= 2 and activate(px + dx, py + dy, pz, n) then started = true end
            end
        end
    end
    return started
end

Events.OnNewFire.Add(function(fire)
    if isClient() or not BH.opt("OdorEnabled", true) then return end
    local ok, sq = pcall(function() return fire:getSquare() end)
    if not ok or not sq then return end
    local fx, fy, fz = sq:getX(), sq:getY(), sq:getZ()
    local o, now = od(), BH.now()
    local ix, iy = math.floor(fx / CELL), math.floor(fy / CELL)
    local burned = 0
    for dx = -1, 1 do
        for dy = -1, 1 do
            local c = o.cells[ckey(ix + dx, iy + dy)]
            if c then
                for _, r in ipairs(c.list) do
                    if not r.b and r.z == fz and math.abs(r.x - fx) <= 2 and math.abs(r.y - fy) <= 2 then
                        r.b = now
                        burned = burned + r.n
                    end
                end
            end
        end
    end
    if burned > 0 and BH.Bus then BH.Bus.emit("pileBurned", fx, fy, burned) end
end)

local function maintain()
    local o, now, cell = od(), BH.now(), getCell()
    for k, c in pairs(o.cells) do
        for i = #c.list, 1, -1 do
            local r = c.list[i]
            if recordWeight(r, now) <= 0 then
                table.remove(c.list, i)
            elseif not r.b then
                local sq = cell:getGridSquare(r.x, r.y, r.z)
                if sq then
                    local n = countBodies(sq)
                    if n < BH.opt("OdorKeepMin", 5) then table.remove(c.list, i)
                    elseif n ~= r.n then
                        if n > r.n then r.t = now end
                        r.n = n
                    end
                end
            end
        end
        if #c.list == 0 then o.cells[k] = nil end
    end
end
Events.EveryTenMinutes.Add(function()
    if isClient() or not BH.opt("OdorEnabled", true) then return end
    maintain()
end)

local function computeClusters()
    local o, now = od(), BH.now()
    local maxR = BH.opt("OdorMaxRadius", 100)
    local minPile = BH.opt("OdorMinPile", 10)
    local rainMult = 1 - math.min(0.5, (BH.rainLevel and BH.rainLevel() or 0) * 0.5)
    local info = {}
    for k, c in pairs(o.cells) do
        local sx, sy, sz, w, wb = 0, 0, 0, 0, 0
        for _, r in ipairs(c.list) do
            local rw = recordWeight(r, now)
            if rw > 0 then
                sx, sy, sz, w = sx + r.x * rw, sy + r.y * rw, sz + r.z * rw, w + rw
                if r.b then wb = wb + rw end
            end
        end
        if w > 0 then info[k] = { ix = c.ix, iy = c.iy, sx = sx, sy = sy, sz = sz, w = w, wb = wb } end
    end
    local seen, out = {}, {}
    for k in pairs(info) do
        if not seen[k] then
            local stack, cl = { k }, { sx = 0, sy = 0, sz = 0, w = 0, wb = 0 }
            seen[k] = true
            while #stack > 0 do
                local cur = info[table.remove(stack)]
                cl.sx, cl.sy, cl.sz, cl.w, cl.wb = cl.sx + cur.sx, cl.sy + cur.sy, cl.sz + cur.sz, cl.w + cur.w, cl.wb + cur.wb
                for dx = -1, 1 do
                    for dy = -1, 1 do
                        local nk = ckey(cur.ix + dx, cur.iy + dy)
                        if info[nk] and not seen[nk] then seen[nk] = true; stack[#stack + 1] = nk end
                    end
                end
            end
            if cl.w >= minPile then
                out[#out + 1] = {
                    x = cl.sx / cl.w, y = cl.sy / cl.w, z = math.floor(cl.sz / cl.w + 0.5),
                    weight = cl.w, burnedW = cl.wb, radius = math.min(maxR, cl.w * rainMult),
                }
            end
        end
    end
    return out
end

local function eatCorpse(zed)
    local o = od()
    local zx, zy = zed:getX(), zed:getY()
    local ix, iy = math.floor(zx / CELL), math.floor(zy / CELL)
    for dx = -1, 1 do
        for dy = -1, 1 do
            local c = o.cells[ckey(ix + dx, iy + dy)]
            if c then
                for i = #c.list, 1, -1 do
                    local r = c.list[i]
                    if not r.b and BH.dist(zx, zy, r.x, r.y) <= 5 then
                        local sq = getCell():getGridSquare(r.x, r.y, r.z)
                        if sq then
                            local body = sq:getDeadBody()
                            if body and BH.hostSeedFromCorpse and BH.hostSeedFromCorpse(body, zed) then
                                r.n = r.n - 1
                                if r.n < BH.opt("OdorKeepMin", 5) then table.remove(c.list, i) end
                                return true
                            end
                            if body then
                                local ok = pcall(function() sq:removeCorpse(body, true) end)
                                if not ok then pcall(function() body:removeFromWorld() end) end
                                if BH.addRemains then BH.addRemains(r.x, r.y, r.z, 1) end
                                r.n = r.n - 1
                                if r.n < BH.opt("OdorKeepMin", 5) then table.remove(c.list, i) end
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

local function hiddenFromPlayers(x, y)
    local hide = BH.opt("OdorHideDist", 60)
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), x, y) < hide then return false end
    end
    return true
end

local function spotAround(cx, cy, cz, rmin, rmax)
    local cell = getCell()
    for _ = 1, 14 do
        local a = ZombRand(360) * math.pi / 180
        local r = rmin + ZombRand(math.max(1, math.floor(rmax - rmin) + 1))
        local x, y = math.floor(cx + math.cos(a) * r), math.floor(cy + math.sin(a) * r)
        local sq = cell:getGridSquare(x, y, cz)
        if sq and sq:isFree(false) and hiddenFromPlayers(x, y) then return x + 0.5, y + 0.5 end
    end
    return nil
end

local function teleportZed(zed, x, y, z)
    local ok = pcall(function()
        if math.floor(zed:getZ()) ~= z then zed:setZ(z) end
        zed:teleportTo(math.floor(x), math.floor(y))
    end)
    if not ok then
        pcall(function()
            zed:setX(x); zed:setY(y); zed:setZ(z)
        end)
    end
    pcall(function() zed:setTarget(nil) end)
end

local function denOf(zed, st)
    return (st.den and BH.data().dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
end

local function dispatch(zed, st, pile)
    if st.caste == "collector" and BH.opt("OdorTeleport", true) then
        local den = denOf(zed, st)
        if den and BH.dist(zed:getX(), zed:getY(), den.x, den.y) <= BH.opt("OdorTeleLeaveRadius", 12)
            and BH.dist(den.x, den.y, pile.x, pile.y) >= BH.opt("OdorTeleMinDist", 80) then
            local x, y = spotAround(pile.x, pile.y, pile.z, 25, BH.opt("OdorTeleArrival", 60))
            if x then
                teleportZed(zed, x, y, pile.z)
                st.odorTrip = "out"
            end
        end
    end
    BH.sendTo(zed, pile.x + ZombRand(-2, 3), pile.y + ZombRand(-2, 3), pile.z)
end

local function tickReturn(zed, st)
    if not zed:isAlive() or (st.load or 0) <= 0 or zed:getTarget() or not BH.opt("OdorTeleport", true) then
        st.odorTrip = nil
        return
    end
    local den = denOf(zed, st)
    if not den then st.odorTrip = nil return end
    local zx, zy = zed:getX(), zed:getY()
    local home = st.odorPile
    if home and BH.dist(zx, zy, home.x, home.y) < BH.opt("OdorTeleReturnMin", 30) then return end
    if BH.dist(zx, zy, den.x, den.y) < BH.opt("OdorTeleMinDist", 80) / 2 then st.odorTrip = nil return end
    if not hiddenFromPlayers(zx, zy) then return end
    local rings = BH.TIER_RINGS[math.min(den.tier or 1, #BH.TIER_RINGS)]
    local x, y = spotAround(den.x, den.y, den.z, 4, rings.mid)
    if x then
        teleportZed(zed, x, y, den.z)
        st.odorTrip = nil
    end
end

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("OdorEnabled", true) then return end
    local now = BH.now()
    local armWindow = BH.opt("OdorArmMinutes", 10) / 60
    for _, p in ipairs(BH.players()) do
        local started = BH.stackDetect and BH.stackDetect(p) or {}
        if #started > 0 and BH.setFlag then BH.setFlag(p, "odorSeen") end
    end

    BH.odorClusters = computeClusters()
    local clusters = BH.odorClusters
    if #clusters == 0 then return end

    if BH.setFlag then
        for _, p in ipairs(BH.players()) do
            for _, cl in ipairs(clusters) do
                if BH.dist(p:getX(), p:getY(), cl.x, cl.y) <= 60 and cl.burnedW > 0 then BH.setFlag(p, "odorBurned") end
            end
        end
    end

    local colonyCells = {}
    for _, den in pairs(BH.data().dens) do
        if den.type == "incubator" then colonyCells[BH.regionKey(den.x, den.y)] = true end
    end
    local range = BH.opt("OdorColonyCellRange", 0)
    local function cellHasColony(x, y)
        local cx, cy = math.floor(x / BH.CELL_SIZE), math.floor(y / BH.CELL_SIZE)
        for dx = -range, range do
            for dy = -range, range do
                if colonyCells[(cx + dx) .. "," .. (cy + dy)] then return true end
            end
        end
        return false
    end
    local served = {}
    for _, cl in ipairs(clusters) do
        for _, p in ipairs(BH.players()) do
            if BH.dist(p:getX(), p:getY(), cl.x, cl.y) <= cl.radius + 80 and cellHasColony(p:getX(), p:getY()) then
                served[#served + 1] = cl
                break
            end
        end
    end

    local value = BH.BIOMASS_VALUE and BH.BIOMASS_VALUE.zombie or 5
    local cap = BH.opt("OdorLoadCap", 20)
    local maxCollectors = BH.opt("OdorMaxCollectors", 4)
    local counts = {}
    for z2, st2 in pairs(BH.state) do
        if st2.dissect then
            local k = math.floor(st2.dissect.x / CELL) .. "," .. math.floor(st2.dissect.y / CELL)
            counts[k] = (counts[k] or 0) + 1
        end
    end
    for zed, st in pairs(BH.state) do
        local base = CASTE_ATTR[st.caste]
        if st.odorTrip == "back" and not st.dissect then tickReturn(zed, st) end
        if st.dissect then
            local ds = st.dissect
            if not zed:isAlive() or zed:getTarget() then
                st.dissect = nil
            elseif now >= ds.untilT or (st.load or 0) >= cap then
                st.dissect = nil
                st.odorCd = now + BH.opt("OdorDissectCooldownHours", 2.0)
                st.odorTrip, st.odorPile = "back", { x = ds.x, y = ds.y }
            else
                if BH.dist(zed:getX(), zed:getY(), ds.x, ds.y) > 4 then
                    BH.sendTo(zed, ds.x + ZombRand(-2, 3), ds.y + ZombRand(-2, 3), ds.z)
                end
                ds.acc = ds.acc + ds.rate
                if ds.acc >= 1 then
                    ds.acc = ds.acc - 1
                    if eatCorpse(zed) then
                        st.load = (st.load or 0) + value
                        st.loadKind = st.loadKind or "zombie"
                    else
                        st.dissect = nil
                        st.odorCd = now + BH.opt("OdorDissectCooldownHours", 2.0)
                st.odorTrip, st.odorPile = "back", { x = ds.x, y = ds.y }
                    end
                end
            end
        elseif base and zed:isAlive() and not zed:getTarget() then
            local best, bd = nil, 1e9
            for _, cl in ipairs(served) do
                local d = BH.dist(zed:getX(), zed:getY(), cl.x, cl.y)
                if d <= cl.radius and d < bd then best, bd = cl, d end
            end
            if best then
                local share = best.burnedW / best.weight
                local chance = base
                if st.caste == "collector" then chance = base * (1 - share)
                elseif st.caste == "hunter" then chance = base * (1 + share) end
                local bkey = math.floor(best.x / CELL) .. "," .. math.floor(best.y / CELL)
                local room = (counts[bkey] or 0) < maxCollectors
                if bd <= 5 then
                    if st.caste == "collector" and room and (st.load or 0) < cap and now >= (st.odorCd or 0) and share < 0.5 then
                        local hours = math.max(0.05, BH.opt("OdorDissectHours", 1.0))
                        local needed = math.ceil((cap - (st.load or 0)) / value)
                        st.dissect = {
                            x = best.x, y = best.y, z = best.z, untilT = now + hours,
                            acc = 0, rate = needed / (hours * 60),
                        }
                        counts[bkey] = (counts[bkey] or 0) + 1
                    end
                elseif (st.caste ~= "collector" or room) and ZombRand(100) < chance * 100 then
                    dispatch(zed, st, best)
                    if BH.setFlag then
                        for _, p in ipairs(BH.players()) do
                            if BH.dist(p:getX(), p:getY(), best.x, best.y) <= 80 then BH.setFlag(p, "odorAttracted") end
                        end
                    end
                end
            end
        end
    end
end)

function BH.odorRadiusAt(x, y)
    local r = 0
    for _, cl in ipairs(BH.odorClusters or {}) do
        if BH.dist(x, y, cl.x, cl.y) <= cl.radius and cl.radius > r then r = cl.radius end
    end
    return r
end

Events.OnClientCommand.Add(function(module, command, player)
    if module ~= "BH" or command ~= "odorDebug" then return end
    if not BH.isAdmin(player) then return end
    local lines = {}
    for i, cl in ipairs(BH.odorClusters or {}) do
        lines[#lines + 1] = string.format("pilha %d: (%d,%d) peso %.1f queimado %.1f raio %.0f", i, cl.x, cl.y, cl.weight, cl.burnedW, cl.radius)
    end
    sendServerCommand(player, "BH", "diag", { lines = lines })
end)
