require "BH/dens/Provocation"

-- Batedor: foge do jogador em linha reta (ou diagonal) ate uma corrida padrao de 6 tiles; se o cenario o encurrala
-- (obstaculos na area dianteira 7x2, desvio mais longo que a corrida padrao) e o jogador esta na zona traseira, desiste
-- de fugir e ataca com arranhoes que evoluem para cortes. Morre com poucos empurroes.

local PARTS = { "Hand_L", "Hand_R", "ForeArm_L", "ForeArm_R", "UpperArm_L", "UpperArm_R",
                "Torso_Upper", "Torso_Lower", "UpperLeg_L", "UpperLeg_R", "LowerLeg_L", "LowerLeg_R" }
local DIRS = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }

local function snap(dx, dy)
    local a = math.atan2(dy, dx)
    local d = DIRS[math.floor(a / (math.pi / 4) + 0.5) % 8 + 1]
    return d[1], d[2]
end

local function walkable(sq)
    if not sq then return false end
    local ok, free = pcall(function() return sq:isFree(false) end)
    return ok and free
end

local function blocked(a, b)
    local ok, r = pcall(function() return a:isBlockedTo(b) end)
    return ok and r
end

-- menor numero de passos (8 direcoes, sem cortar quina) ate avancar `run` tiles na direcao de fuga; nil se nao ha rota
local function escapeSteps(cx, cy, z, sx, sy, run)
    local cell, L = getCell(), sx * sx + sy * sy
    local start = cell:getGridSquare(cx, cy, z)
    if not start then return nil end
    local seen, queue, head = { [cx .. "," .. cy] = true }, { { cx, cy, 0 } }, 1
    while head <= #queue and #queue < 500 do
        local x, y, n = queue[head][1], queue[head][2], queue[head][3]
        head = head + 1
        if ((x - cx) * sx + (y - cy) * sy) / L >= run - 0.001 then return n end
        local cur = cell:getGridSquare(x, y, z)
        for _, d in ipairs(DIRS) do
            local nx, ny = x + d[1], y + d[2]
            local k = nx .. "," .. ny
            if not seen[k] and math.abs(nx - cx) <= run + 3 and math.abs(ny - cy) <= run + 3 then
                local nb = cell:getGridSquare(nx, ny, z)
                if walkable(nb) and not blocked(cur, nb) then
                    local ok = true
                    if d[1] ~= 0 and d[2] ~= 0 then
                        local o1, o2 = cell:getGridSquare(x + d[1], y, z), cell:getGridSquare(x, y + d[2], z)
                        ok = walkable(o1) and walkable(o2) and not blocked(cur, o1) and not blocked(cur, o2)
                    end
                    if ok then
                        seen[k] = true
                        queue[#queue + 1] = { nx, ny, n + 1 }
                    end
                end
            end
        end
    end
    return nil
end

-- obstaculos na area dianteira: duas linhas (2 e 3 tiles a frente do nucleo), 7 de largura
local function frontObstacles(cx, cy, z, sx, sy)
    local px, py, n = -sy, sx, 0
    for r = 2, 3 do
        for lat = -3, 3 do
            local sq = getCell():getGridSquare(cx + sx * r + px * lat, cy + sy * r + py * lat, z)
            if sq and not walkable(sq) then n = n + 1 end
        end
    end
    return n
end

-- zona traseira espelhada: tile da regua (1 atras) e duas linhas de 7 (2 e 3 atras)
local function inRearZone(p, cx, cy, sx, sy)
    local L = sx * sx + sy * sy
    local dx, dy = math.floor(p:getX()) - cx, math.floor(p:getY()) - cy
    local r = math.floor((dx * sx + dy * sy) / L + 0.5)
    local lat = math.floor((dx * (-sy) + dy * sx) / L + 0.5)
    if r == -1 then return lat == 0 end
    return (r == -2 or r == -3) and math.abs(lat) <= 3
end

local function scratch(p, st)
    local bd = p:getBodyDamage()
    local pick = PARTS[ZombRand(#PARTS) + 1]
    if st.lastPart and ZombRand(100) < 45 then pick = st.lastPart end
    local part = bd:getBodyPart(BodyPartType[pick])
    if not part then return end
    if st.lastPart == pick then
        st.sameHits = (st.sameHits or 1) + 1
    else
        st.sameHits = 1
    end
    st.lastPart = pick
    if st.sameHits >= BH.opt("ScoutCutAfter", 2) then
        pcall(function() part:setCut(true, true) end)
    else
        pcall(function() part:setScratched(true, true) end)
    end
    BH.Bus.emit("scoutScratch", p, pick, st.sameHits)
end

local function nearestPlayer(zed, maxd)
    local best, bd = nil, maxd
    for _, p in ipairs(BH.players()) do
        local d = BH.dist(zed:getX(), zed:getY(), p:getX(), p:getY())
        if d < bd then best, bd = p, d end
    end
    return best, bd
end

local function tickScoutFlee(zed, st, mode)
    if not BH.opt("ScoutFleeEnabled", true) or mode == "passive" or mode == "growl" then return false end
    local p, d = nearestPlayer(zed, BH.opt("ScoutFleeDistance", 14))
    if not p then st.cornered = nil; return false end
    pcall(function() zed:setTarget(nil) end)
    local pd = BH.playerData(p)
    pd.mark = math.min(100, pd.mark + 0.02)
    if BH.unlockEntry then BH.unlockEntry(p, "hunter_basic", 1) end

    if st.cornered then
        if d > 10 then
            st.cornered = nil
        else
            if d > 1.6 then
                BH.sendTo(zed, p:getX(), p:getY(), p:getZ())
            elseif getTimestampMs() >= (st.atkMs or 0) then
                st.atkMs = getTimestampMs() + BH.opt("ScoutAttackMs", 600)
                scratch(p, st)
            end
            return true
        end
    end

    local cx, cy, z = math.floor(zed:getX()), math.floor(zed:getY()), math.floor(zed:getZ())
    local sx, sy = snap(zed:getX() - p:getX(), zed:getY() - p:getY())
    local run = BH.opt("ScoutFleeRun", 6)
    local chasing = (st.lastD == nil) or d <= st.lastD + 0.3
    st.lastD = d
    local obstacles = frontObstacles(cx, cy, z, sx, sy)
    local rear = inRearZone(p, cx, cy, sx, sy)
    local steps = nil
    if obstacles >= BH.opt("ScoutObstacleMin", 2) and rear and chasing then
        steps = escapeSteps(cx, cy, z, sx, sy, run)
        if steps == nil or steps > run then
            st.cornered = true
            BH.Bus.emit("scoutCornered", zed, p)
            return true
        end
    end
    st.dbg = string.format("fugindo: obstaculos %d, traseira %s, perseguindo %s, passos %s", obstacles, tostring(rear), tostring(chasing), tostring(steps))
    BH.sendTo(zed, cx + sx * (run + 2), cy + sy * (run + 2), z)
    return true
end

BH.casteTicks = BH.casteTicks or {}
BH.casteTicks.scout = tickScoutFlee

-- empurroes: o batedor morre com poucos
local lastShove = setmetatable({}, { __mode = "k" })
Events.OnHitZombie.Add(function(zed, attacker, part, weapon)
    if isClient() then return end
    local st = BH.state[zed]
    if not (st and st.caste == "scout" and attacker and instanceof(attacker, "IsoPlayer")) then return end
    local shove = false
    pcall(function() shove = attacker:isDoShove() end)
    if not shove then return end
    local now = getTimestampMs()
    if now - (lastShove[zed] or 0) > 8000 then st.shoves = 0 end
    lastShove[zed] = now
    st.shoves = (st.shoves or 0) + 1
    if st.shoves >= BH.opt("ScoutShoveKills", 3) then
        pcall(function() zed:Kill(attacker) end)
        BH.Bus.emit("scoutShoved", zed, attacker)
    end
end)

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "scoutDebug" then return end
    if not BH.isAdmin(player) or not BH.rateLimit(player, "scoutdbg", 2) then return end
    local lines = {}
    for z, st in pairs(BH.state) do
        if st.caste == "scout" and z:isAlive() and BH.dist(z:getX(), z:getY(), player:getX(), player:getY()) <= 40 then
            lines[#lines + 1] = (st.cornered and "ENCURRALADO " or "") .. (st.dbg or "sem avaliacao") .. " empurroes " .. tostring(st.shoves or 0)
        end
    end
    if #lines == 0 then lines[1] = "nenhum batedor a 40 tiles" end
    sendServerCommand(player, "BH", "diag", { lines = lines })
end)
