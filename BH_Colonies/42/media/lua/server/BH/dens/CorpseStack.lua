require "BH/dens/Odor"

local RADIUS = 4
local prev = setmetatable({}, { __mode = "k" })

local function countBodies(sq)
    local ok, n = pcall(function() return sq:getDeadBodys():size() end)
    return ok and n or 0
end

local function carrying(p)
    local ok, res = pcall(function()
        for _, item in ipairs({ p:getPrimaryHandItem(), p:getSecondaryHandItem() }) do
            if item and string.find(item:getType(), "^Corpse") then return true end
        end
        return false
    end)
    return ok and res
end

local function snapshot(p)
    local cell = getCell()
    local cx, cy, cz = math.floor(p:getX()), math.floor(p:getY()), math.floor(p:getZ())
    local map = {}
    for dx = -RADIUS, RADIUS do
        for dy = -RADIUS, RADIUS do
            local sq = cell:getGridSquare(cx + dx, cy + dy, cz)
            if sq then
                local n = countBodies(sq)
                if n > 0 then map[(cx + dx) .. "," .. (cy + dy) .. "," .. cz] = n end
            end
        end
    end
    return { cx = cx, cy = cy, cz = cz, map = map }
end

local function candidates()
    local d = BH.data()
    d.odorCand = d.odorCand or {}
    return d.odorCand
end

function BH.stackDetect(p)
    local now = BH.now()
    local md = p:getModData()
    if carrying(p) then md.BHCorpseT = now end
    local armed = md.BHCorpseT and (now - md.BHCorpseT) <= BH.opt("OdorArmMinutes", 10) / 60

    local before = prev[p]
    if not armed and before and before.empty and now - before.t < 3 / 60 then return {} end
    local snap = snapshot(p)
    snap.t, snap.empty = now, next(snap.map) == nil
    prev[p] = snap
    if not before or before.cz ~= snap.cz then return {} end

    local cand = candidates()
    local minDragged = BH.opt("OdorMinDragged", 10)
    local started = {}

    local function covered(x, y)
        return math.abs(x - before.cx) <= RADIUS and math.abs(y - before.cy) <= RADIUS
    end

    if armed then
        for key, n in pairs(snap.map) do
            local x, y = string.match(key, "(-?%d+),(-?%d+),")
            if covered(tonumber(x), tonumber(y)) then
                local delta = n - (before.map[key] or 0)
                if delta > 0 then
                    local c = cand[key] or { d = 0 }
                    c.d, c.t = c.d + delta, now
                    cand[key] = c
                end
            end
        end
    end

    for key, c in pairs(cand) do
        local x, y, z = string.match(key, "(-?%d+),(-?%d+),(-?%d+)")
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if now - c.t > 24 then
            cand[key] = nil
        elseif z == snap.cz and covered(x, y) then
            local n = snap.map[key] or 0
            if n < c.d then c.d = n end
            if c.d <= 0 then
                cand[key] = nil
            elseif c.d >= minDragged and n >= minDragged then
                if BH.pileActivate(x, y, z, n) then started[#started + 1] = { x = x, y = y, z = z, n = n } end
            end
        end
    end
    return started
end
