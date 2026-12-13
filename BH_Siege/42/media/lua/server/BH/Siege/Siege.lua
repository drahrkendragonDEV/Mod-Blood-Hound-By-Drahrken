require "BH/Core/Util"
if not BH.registerModule("siege", 1, "1.11") then return end

-- Cerco: BHs atraidos pelo Blood-Rage podem sabotar a base autossustentavel do jogador,
-- com orcamento por hora, protecao do ultimo item vital e modo total opcional.

local MODE_OFF, MODE_LIGHT, MODE_STD, MODE_TOTAL = 1, 2, 3, 4
local COST   = { animal = 1, crop = 1, vehicle = 2, collector = 3, compost = 2, stove = 3, generator = 4, hutch = 3 }
local WEIGHT = { animal = 30, crop = 25, vehicle = 15, collector = 8, compost = 8, stove = 6, generator = 5, hutch = 8 }
local VITAL  = { collector = true, compost = true, stove = true, generator = true, hutch = true }

local function sd(p)
    local pd = BH.pdata(p)
    pd.siege = pd.siege or { budget = 0, bases = {}, lastScan = 0, animalDay = -1, animalKilled = 0, lastNotice = 0 }
    return pd.siege
end

local function rageLevel(p)
    local ok, lvl = pcall(function() return BH.playerData(p).level end)
    return ok and lvl or 0
end

-- ===== Deteccao da base (varredura fatiada, estilo objeto central) =====
local jobs = setmetatable({}, { __mode = "k" })

local function newJob(p)
    local r = BH.opt("SiegeScanRadius", 25)
    local x, y = math.floor(p:getX()), math.floor(p:getY())
    return { x0 = x - r, y0 = y - r, size = 2 * r + 1, idx = 0, found = {}, counts = {}, seenVeh = {}, cx = x, cy = y, r = r }
end

local function add(job, kind, x, y, z)
    job.found[#job.found + 1] = { kind = kind, x = x, y = y, z = z }
    job.counts[kind] = (job.counts[kind] or 0) + 1
end

local function classify(job, sq)
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local o = objs:get(i)
        if instanceof(o, "IsoGenerator") then add(job, "generator", x, y, z)
        elseif instanceof(o, "IsoStove") then add(job, "stove", x, y, z)
        elseif instanceof(o, "IsoCompost") then add(job, "compost", x, y, z)
        elseif instanceof(o, "IsoHutch") then add(job, "hutch", x, y, z)
        else
            local ok, cap = pcall(function() return o:getFluidCapacity() end)
            if ok and cap and cap > 0 and sq:isOutside() then add(job, "collector", x, y, z) end
        end
    end
    local mov = sq:getMovingObjects()
    for i = 0, mov:size() - 1 do
        if instanceof(mov:get(i), "IsoAnimal") then add(job, "animal", x, y, z) end
    end
    local okV, veh = pcall(function() return sq:getVehicleContainer() end)
    if okV and veh then
        local id = tostring(veh:getId())
        if not job.seenVeh[id] then job.seenVeh[id] = true; add(job, "vehicle", x, y, z) end
    end
end

local function addCrops(job)
    local ok = pcall(function()
        local sys = SFarmingSystem and SFarmingSystem.instance
        if not sys then return end
        for i = 1, sys:getLuaObjectCount() do
            local o = sys:getLuaObjectByIndex(i)
            if o and o:isAlive() and math.abs(o.x - job.cx) <= job.r and math.abs(o.y - job.cy) <= job.r then
                add(job, "crop", o.x, o.y, o.z)
            end
        end
    end)
    return ok
end

local function scoreOf(c)
    return math.min(100, (c.generator or 0) * 12 + (c.stove or 0) * 6 + (c.collector or 0) * 10 + (c.compost or 0) * 6
        + (c.hutch or 0) * 8 + math.min(c.crop or 0, 20) * 1.5 + math.min(c.animal or 0, 10) * 2)
end

local function vitalCount(c)
    local n = (c.generator or 0) + (c.stove or 0) + (c.collector or 0) + (c.compost or 0) + (c.hutch or 0)
    if (c.crop or 0) >= 4 then n = n + 1 end
    if (c.animal or 0) >= 2 then n = n + 1 end
    return n
end

local function finishJob(p, job)
    addCrops(job)
    if vitalCount(job.counts) < BH.opt("SiegeBaseMinVital", 3) then return end
    local sx, sy, n = 0, 0, 0
    for _, t in ipairs(job.found) do
        if VITAL[t.kind] or t.kind == "crop" then sx, sy, n = sx + t.x, sy + t.y, n + 1 end
    end
    if n == 0 then return end
    local base = { x = sx / n, y = sy / n, z = 0, r = job.r + 10, counts = job.counts, targets = job.found,
                   score = scoreOf(job.counts), t = BH.now() }
    local data, replaced = sd(p), false
    for i, b in ipairs(data.bases) do
        if BH.dist(b.x, b.y, base.x, base.y) < 40 then data.bases[i] = base; replaced = true end
    end
    if not replaced then
        if #data.bases >= 3 then table.remove(data.bases, 1) end
        data.bases[#data.bases + 1] = base
    end
    BH.Bus.emit("baseDetected", p, base)
end

local function stepJob(p, job)
    local per, total = job.size * job.size, job.size * job.size * 2
    local cell = getCell()
    for _ = 1, 600 do
        if job.idx >= total then return true end
        local z = math.floor(job.idx / per)
        local rem = job.idx % per
        local sq = cell:getGridSquare(job.x0 + rem % job.size, job.y0 + math.floor(rem / job.size), z)
        if sq then classify(job, sq) end
        job.idx = job.idx + 1
    end
    return job.idx >= total
end

-- multiplicador de ameaca usado pelos raids do Blood-Rage
function BH.baseThreat(p)
    local best = 0
    for _, b in ipairs(sd(p).bases) do best = math.max(best, b.score) end
    return 1 + (best / 100) * BH.opt("SiegeRaidScale", 1.0)
end

function BH.nearestBase(x, y, maxd)
    local bestP, bestB, bd = nil, nil, maxd
    for _, p in ipairs(BH.players()) do
        for _, b in ipairs(sd(p).bases) do
            local d = BH.dist(x, y, b.x, b.y)
            if d < bd then bestP, bestB, bd = p, b, d end
        end
    end
    return bestP, bestB
end

-- ===== Orcamento =====
Events.EveryHours.Add(function()
    if isClient() or BH.opt("SiegeMode", 3) == MODE_OFF then return end
    for _, p in ipairs(BH.players()) do
        local lvl = rageLevel(p)
        if lvl >= BH.opt("SiegeMinRage", 2) then
            local d, score = sd(p), 0
            for _, b in ipairs(d.bases) do score = math.max(score, b.score) end
            local k = BH.opt("SiegeIntensity", 1.0)
            local regen = 0.4 * (1 + lvl * 0.4) * (1 + score / 60) * k
            d.budget = math.min(3 + lvl * 1.5 * k, d.budget + regen)
        end
    end
end)

Events.EveryOneMinute.Add(function()
    if isClient() or BH.opt("SiegeMode", 3) == MODE_OFF then return end
    local now = BH.now()
    for _, p in ipairs(BH.players()) do
        local d = sd(p)
        local job = jobs[p]
        if job then
            local ok, done = pcall(stepJob, p, job)
            if not ok or done then
                if ok then pcall(finishJob, p, job) end
                jobs[p] = nil
                d.lastScan = now
            end
        elseif rageLevel(p) >= BH.opt("SiegeMinRage", 2) and now - d.lastScan >= 2 then
            jobs[p] = newJob(p)
        end
    end
end)

-- ===== Acoes =====
local function findAt(sq, class)
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local o = objs:get(i)
        if instanceof(o, class) then return o end
    end
end

-- assinatura dos BHs. Com SiegeBloodTile definido usa o tile animado do mod (sprite "<prefixo><n>"); sem ele cai para
-- tres riscos de mancha vanilla. O desenho do tile e a animacao ficam no pack do mod; o codigo so coloca o sprite.
local function placeBloodTiles(sq, prefix)
    local n = BH.opt("SiegeBloodVariants", 4)
    local horizontal = ZombRand(2) == 0
    local dir = (ZombRand(2) == 0) and 1 or -1
    local placed = {}
    for _, off in ipairs({ -1, 0, 1 }) do
        for j = 1, 3 do
            local x = sq:getX() + (horizontal and dir * j or off)
            local y = sq:getY() + (horizontal and off or dir * j)
            local s = getCell():getGridSquare(x, y, sq:getZ())
            if s and s:hasFloor() then
                local ok = pcall(function()
                    local obj = IsoObject.new(s:getCell(), s, prefix .. ZombRand(n))
                    s:AddTileObject(obj)
                    pcall(function() s:transmitAddObjectToSquare(obj, -1) end)
                end)
                if ok then
                    s:getModData().BHSig = BH.now()
                    placed[#placed + 1] = { x = x, y = y, z = sq:getZ() }
                end
            end
        end
    end
    return placed
end

local function placeBloodSplats(sq)
    local ok = pcall(function()
        local chunk = sq:getChunk()
        local a = ZombRand(360) * math.pi / 180
        local dx, dy = math.cos(a), math.sin(a)
        local px, py = -dy, dx
        local cx, cy, cz = sq:getX() + 0.5, sq:getY() + 0.5, sq:getZ()
        local kind = BH.opt("SiegeBloodType", 3)
        for _, off in ipairs({ -0.4, 0, 0.4 }) do
            for j = 0, 3 do
                chunk:addBloodSplat(cx + dx * (0.4 + 0.3 * j) + px * off, cy + dy * (0.4 + 0.3 * j) + py * off, cz, kind)
            end
        end
    end)
    return ok
end

local function signature(sq)
    if not BH.opt("SiegeSignature", true) then return end
    local prefix = BH.opt("SiegeBloodTile", "-")
    local tiles
    if prefix ~= "-" then
        tiles = placeBloodTiles(sq, prefix)
    elseif placeBloodSplats(sq) then
        tiles = {}
    end
    if tiles then
        sq:getModData().BHSig = BH.now()
        local d = BH.data()
        d.siegeSigns = d.siegeSigns or {}
        if #d.siegeSigns >= 30 then table.remove(d.siegeSigns, 1) end
        d.siegeSigns[#d.siegeSigns + 1] = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), t = BH.now(), tiles = tiles, prefix = prefix }
    end
end

-- os tiles de sangue BH envelhecem e somem (so os nossos sprites)
Events.EveryHours.Add(function()
    if isClient() then return end
    local signs = BH.data().siegeSigns
    if not signs then return end
    local life = BH.opt("SiegeBloodDays", 7) * 24
    for i = #signs, 1, -1 do
        local s = signs[i]
        if BH.now() - s.t > life then
            for _, c in ipairs(s.tiles or {}) do
                local sq = getCell():getGridSquare(c.x, c.y, c.z)
                if sq and s.prefix and s.prefix ~= "-" then
                    local objs = sq:getObjects()
                    for k = objs:size() - 1, 0, -1 do
                        local o = objs:get(k)
                        local ok, name = pcall(function() return o:getSprite():getName() end)
                        if ok and name and string.find(name, "^" .. s.prefix) then
                            pcall(function() sq:transmitRemoveItemFromSquare(o) end)
                            pcall(function() sq:RemoveTileObject(o) end)
                        end
                    end
                end
            end
            table.remove(signs, i)
        end
    end
end)

BH.signature = signature

local function ignite(sq, g)
    if BH.opt("SiegeFireMode", 2) == 3 then
        if pcall(function() g:explode(sq) end) then return true end
    end
    return pcall(function() IsoFireManager.StartFire(getCell(), sq, true, BH.opt("SiegeFireEnergy", 500)) end)
end

local function canDestroy(kind, base, mode)
    if mode == MODE_TOTAL then return true end
    if mode == MODE_LIGHT then return false end
    if BH.opt("SiegeSpareLast", true) and (base.counts[kind] or 0) < 2 then return false end
    return ZombRand(100) < 30
end

local function animalAt(sq)
    for dx = -2, 2 do
        for dy = -2, 2 do
            local s = getCell():getGridSquare(sq:getX() + dx, sq:getY() + dy, sq:getZ())
            if s then
                local mov = s:getMovingObjects()
                for i = 0, mov:size() - 1 do
                    if instanceof(mov:get(i), "IsoAnimal") then return mov:get(i) end
                end
            end
        end
    end
end

local function doAnimal(sq, p, mode)
    local a = animalAt(sq)
    if not a then return nil end
    local d = sd(p)
    local day = math.floor(BH.now() / 24)
    if d.animalDay ~= day then d.animalDay, d.animalKilled = day, 0 end
    if mode == MODE_LIGHT or (mode == MODE_STD and d.animalKilled >= BH.opt("SiegeAnimalCap", 3)) then
        pcall(function() a:changeStress(40) end)
        pcall(function() a:setHealth(a:getHealth() * 0.6) end)
        return "feriu"
    end
    local hutch
    pcall(function() hutch = a:getHutch() end)
    local ok = false
    if hutch then ok = pcall(function() hutch:killAnimal(a) end) end
    if not ok then pcall(function() a:setHealth(0) end) end
    d.animalKilled = d.animalKilled + 1
    return "matou"
end

local function doCrop(sq, mode)
    local o
    pcall(function() o = SFarmingSystem.instance.system:getObjectAt(sq:getX(), sq:getY(), sq:getZ()) end)
    if not o then return nil end
    if mode == MODE_TOTAL or (mode == MODE_STD and (o.health or 100) <= 30) then
        pcall(function() o:destroyThis() end)
        return "destruiu"
    end
    o.health = math.max(0, (o.health or 100) - (mode == MODE_LIGHT and 25 or 60))
    pcall(function() o:saveData() end)
    return "danificou"
end

local function doVehicle(sq, mode)
    local veh
    pcall(function() veh = sq:getVehicleContainer() end)
    if not veh then return nil end
    local n = (mode == MODE_LIGHT and 1) or (mode == MODE_STD and 2) or 4
    local cut = (mode == MODE_LIGHT and 20) or (mode == MODE_STD and 40) or 100
    local hit = 0
    pcall(function()
        for _ = 1, 12 do
            if hit >= n then break end
            local part = veh:getPartByIndex(ZombRand(veh:getPartCount()))
            if part and part:getInventoryItem() and part:getCondition() > 0 then
                part:setCondition(math.max(0, part:getCondition() - cut))
                pcall(function() veh:transmitPartCondition(part) end)
                hit = hit + 1
            end
        end
    end)
    return hit > 0 and "danificou" or nil
end

-- ===== Dano por golpes (mesma mecanica do zumbi: Thump), sem remover objetos do mundo =====
-- Duas mecanicas contra objetos de cenario (como o zumbi): GOLPE (bate e danifica) e APOIO (empurra/pressiona via Thump,
-- que escala com quantos BHs estao no mesmo alvo). No modo misto, sozinho o BH golpeia e em grupo ele se apoia.
local function leaners(zed, tg)
    local n = 0
    for z2, s2 in pairs(BH.state) do
        local s = s2.sab
        if s and s.x == tg.x and s.y == tg.y and s.z == tg.z and z2:isAlive()
            and BH.dist(z2:getX(), z2:getY(), tg.x, tg.y) <= 3 then n = n + 1 end
    end
    return math.max(1, n)
end

local function hitStyle(n)
    local m = BH.opt("SiegeHitStyle", 1)
    if m == 2 then return "strike" end
    if m == 3 then return "lean" end
    return n >= 2 and "lean" or "strike"
end

local function thumpOnce(zed, o, style, n)
    local before, after, destroyed = nil, nil, false
    pcall(function() before = o:getThumpCondition() end)
    if style == "strike" then
        pcall(function() o:Damage(BH.opt("SiegeStrikeDamage", 8)) end)
        pcall(function() after = o:getThumpCondition() end)
        if after == nil or before == nil or after >= before then pcall(function() o:Thump(zed, 1) end) end
    else
        pcall(function() o:Thump(zed, n) end)
        if BH.opt("SiegeThumpTarget", false) then pcall(function() zed:setThumpTarget(o) end) end
    end
    pcall(function() after = o:getThumpCondition() end)
    pcall(function() destroyed = o:isDestroyed() end)
    return destroyed, before, after
end

-- fracao de vida restante abaixo da qual o BH para (a menos que possa destruir)
local function stopFraction(mode) return (mode == MODE_LIGHT and 0.4) or 0.15 end

local function hitThumpable(zed, st, o, mode, onNoEffect)
    local n = leaners(zed, st.sab)
    local destroyed, before, after = thumpOnce(zed, o, hitStyle(n), n)
    if destroyed then return "destruiu" end
    if before == nil or after == nil or after >= before then
        st.sabIdle = (st.sabIdle or 0) + 1
        if st.sabIdle >= 3 then return onNoEffect() end
    else
        st.sabIdle = 0
        if not st.sabDestroy and after <= stopFraction(mode) then return "danificou" end
    end
    return "again"
end

local function doGenerator(zed, st, sq, base, mode)
    local g = findAt(sq, "IsoGenerator")
    if not g then return nil end
    local n = leaners(zed, st.sab)
    local style = hitStyle(n)
    pcall(function() g:Thump(zed, style == "lean" and n or 1) end)
    local hit = (style == "lean") and math.min(16, 4 * n) or 12
    local cond = 0
    pcall(function() cond = g:getCondition() end)
    pcall(function() g:setCondition(math.max(0, cond - hit)) end)
    if st.sabArson then
        -- incendio: leva a condicao ao critico e acende; nada e removido do mundo
        if cond - hit <= 0 then
            if ignite(sq, g) then return "incendiou" end
            return "destruiu"
        end
        return "again"
    end
    local cut = (mode == MODE_LIGHT and 15) or (mode == MODE_STD and 35) or 100
    local limit = st.sabDestroy and 100 or cut
    st.sabDmg = (st.sabDmg or 0) + hit
    if cond - hit <= 0 then return "destruiu" end
    if st.sabDmg >= limit then return "danificou" end
    return "again"
end

local function doStove(zed, st, sq, base, mode)
    local s = findAt(sq, "IsoStove")
    if not s then return nil end
    local broken = false
    pcall(function() broken = s:isBroken() end)
    if broken then return nil end
    return hitThumpable(zed, st, s, mode, function()
        if st.sabDestroy then
            pcall(function() s:setBroken(true) end)
            return "quebrou"
        end
        return nil
    end)
end

local function drain(o)
    local ok = pcall(function() o:getFluidContainer():Empty() end)
    if not ok then pcall(function() o:setWaterAmount(0) end) end
end

local function doCollector(zed, st, sq, base, mode)
    local target
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local ok, cap = pcall(function() return objs:get(i):getFluidCapacity() end)
        if ok and cap and cap > 0 then target = objs:get(i) end
    end
    if not target then return nil end
    return hitThumpable(zed, st, target, mode, function()
        drain(target)
        return "esvaziou"
    end)
end

local function doCompost(zed, st, sq, base, mode)
    local c = findAt(sq, "IsoCompost")
    if not c then return nil end
    return hitThumpable(zed, st, c, mode, function()
        pcall(function() c:setHealth(math.max(1, math.floor(c:getHealth() * 0.4))) end)
        return "danificou"
    end)
end

local function doHutch(zed, st, sq, base, mode, p)
    local h = findAt(sq, "IsoHutch")
    if not h then return nil end
    return hitThumpable(zed, st, h, mode, function()
        local a
        pcall(function() a = h:getAnimal(0) end)
        local d = sd(p)
        if a and (mode == MODE_TOTAL or d.animalKilled < BH.opt("SiegeAnimalCap", 3)) then
            pcall(function() h:killAnimal(a) end)
            d.animalKilled = d.animalKilled + 1
            return "matou"
        end
        return nil
    end)
end

local function perform(zed, st, p, base, tg, mode)
    local sq = getCell():getGridSquare(tg.x, tg.y, tg.z)
    if not sq then return nil end
    local k = tg.kind
    if k == "animal" then return doAnimal(sq, p, mode)
    elseif k == "crop" then return doCrop(sq, mode)
    elseif k == "vehicle" then return doVehicle(sq, mode)
    elseif k == "generator" then return doGenerator(zed, st, sq, base, mode)
    elseif k == "stove" then return doStove(zed, st, sq, base, mode)
    elseif k == "collector" then return doCollector(zed, st, sq, base, mode)
    elseif k == "compost" then return doCompost(zed, st, sq, base, mode)
    elseif k == "hutch" then return doHutch(zed, st, sq, base, mode, p)
    end
    return nil
end

-- ===== Dano em area (variantes maiores): alcance = 1 + tamanho; tamanho 1 acerta o alvo e mais 1 tile =====
local function sizeOf(zed, st)
    if (st.size or 0) > 0 then return st.size end
    local ok, name = pcall(function() return zed:getOutfitName() end)
    if ok and name and BH.SIZE_OF_OUTFIT and BH.SIZE_OF_OUTFIT[name] then return BH.SIZE_OF_OUTFIT[name] end
    if BH.opt("SiegeSizeFromTier", true) then
        local den = (st.den and BH.data().dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
        if den then return math.max(0, math.min(4, den.tier - 2)) end
    end
    return 0
end

function BH.rollSize(level)
    local size = 0
    for s = 1, 4 do
        if level >= 2 + s * 2 and ZombRand(100) < 25 then size = s end
    end
    return size
end

local function splashTile(zed, sq, style, n, factor, smode, areaMode)
    local objs = sq:getObjects()
    for i = 0, objs:size() - 1 do
        local o = objs:get(i)
        local gen = instanceof(o, "IsoGenerator")
        local vital = gen or instanceof(o, "IsoCompost") or instanceof(o, "IsoHutch") or instanceof(o, "IsoStove")
        local scenery = instanceof(o, "IsoThumpable") or instanceof(o, "IsoDoor") or instanceof(o, "IsoWindow")
        if vital or (areaMode == 3 and scenery) then
            if gen then
                local hit = ((style == "lean") and math.min(16, 4 * n) or 12) * factor
                pcall(function() o:setCondition(math.max(smode == MODE_TOTAL and 0 or 1, o:getCondition() - hit)) end)
            else
                local c
                pcall(function() c = o:getThumpCondition() end)
                if smode == MODE_TOTAL or c == nil or c > 0.15 then
                    if style == "strike" then
                        pcall(function() o:Damage(BH.opt("SiegeStrikeDamage", 8) * factor) end)
                    else
                        pcall(function() o:Thump(zed, n) end)
                    end
                end
            end
        end
    end
end

local function splash(zed, st, tg, smode)
    local areaMode = BH.opt("SiegeAreaMode", 2)
    if areaMode == 1 or smode == MODE_LIGHT then return end
    local reach = 1 + sizeOf(zed, st)
    if reach <= 1 then return end
    local dx, dy = tg.x - zed:getX(), tg.y - zed:getY()
    local sx, sy = 0, 0
    if math.abs(dx) >= math.abs(dy) then sx = (dx >= 0) and 1 or -1 else sy = (dy >= 0) and 1 or -1 end
    local n = leaners(zed, tg)
    local style = hitStyle(n)
    local fall = BH.opt("SiegeAreaFalloff", 60) / 100
    for k = 1, reach - 1 do
        local sq = getCell():getGridSquare(tg.x + sx * k, tg.y + sy * k, tg.z)
        if sq then splashTile(zed, sq, style, n, fall ^ k, smode, areaMode) end
    end
end

local function canHarm(t, base, mode)
    if mode == MODE_TOTAL then return true end
    if t.kind == "hutch" and mode == MODE_LIGHT then return false end
    if t.kind == "stove" then
        if mode == MODE_LIGHT then return false end
        if BH.opt("SiegeSpareLast", true) and (base.counts.stove or 0) < 2 then return false end
    end
    return true
end

local function arsonTarget(base, data, mode, lvl)
    if mode == MODE_LIGHT or mode == MODE_OFF or BH.opt("SiegeFireMode", 2) == 1 then return nil end
    if lvl < BH.opt("SiegeFireMinRage", 6) then return nil end
    local now = BH.now()
    if now < (data.arsonNext or 0) or now < (data.arsonBusy or 0) then return nil end
    if mode ~= MODE_TOTAL and data.budget < COST.generator + 2 then return nil end
    if ZombRand(100) >= BH.opt("SiegeFireChance", 40) then return nil end
    local gens = {}
    for _, t in ipairs(base.targets) do
        if t.kind == "generator" then
            local sq = getCell():getGridSquare(t.x, t.y, t.z)
            if sq and (mode == MODE_TOTAL or sq:isOutside()) then gens[#gens + 1] = t end
        end
    end
    if #gens == 0 then return nil end
    return gens[ZombRand(#gens) + 1]
end

local function pickTarget(base, data, mode)
    local pool, total = {}, 0
    for _, t in ipairs(base.targets) do
        local w = WEIGHT[t.kind] or 0
        if not canHarm(t, base, mode) then w = 0 end
        if t.kind == "generator" and BH.now() < (data.arsonBusy or 0) then w = 0 end
        if mode ~= MODE_TOTAL and COST[t.kind] > data.budget then w = 0 end
        if w > 0 then pool[#pool + 1] = { t = t, w = w }; total = total + w end
    end
    if total <= 0 then return nil end
    local roll = ZombRand(total)
    for _, e in ipairs(pool) do
        roll = roll - e.w
        if roll < 0 then return e.t end
    end
    return pool[1].t
end

local function notice(p, data)
    if BH.now() - data.lastNotice < 0.5 then return end
    data.lastNotice = BH.now()
    sendServerCommand(p, "BH", "alert", { kind = "say", text = "Ouvi algo se quebrando la fora." })
    BH.setFlag(p, "siegeFirst")
end

-- ===== Gancho dos cacadores =====
local function tickHunter(zed, st, mode)
    local smode = BH.opt("SiegeMode", 3)
    if smode == MODE_OFF or mode == "passive" or mode == "growl" then return false end
    local t = zed:getTarget()
    if t and instanceof(t, "IsoPlayer") then return false end
    if BH.now() < (st.sabCd or 0) then return false end
    local p, base = BH.nearestBase(zed:getX(), zed:getY(), BH.opt("SiegeReach", 70))
    if not base then return false end
    local data = sd(p)
    if rageLevel(p) < BH.opt("SiegeMinRage", 2) then return false end
    if smode ~= MODE_TOTAL and data.budget < 1 then return false end
    if not st.sab then
        st.sabArson = false
        st.sab = arsonTarget(base, data, smode, rageLevel(p))
        if st.sab then
            st.sabArson = true
            data.arsonBusy = BH.now() + 1
        else
            st.sab = pickTarget(base, data, smode)
        end
        if st.sab then
            st.sabDestroy = canDestroy(st.sab.kind, base, smode)
            st.sabHits, st.sabIdle, st.sabDmg = 0, 0, 0
        end
    end
    local tg = st.sab
    if not tg then st.sabCd = BH.now() + 0.2; return false end
    if BH.dist(zed:getX(), zed:getY(), tg.x, tg.y) > 2.5 then
        BH.sendTo(zed, tg.x, tg.y, tg.z)
        return true
    end
    st.sabHits = st.sabHits + 1
    local result = perform(zed, st, p, base, tg, smode)
    if result then pcall(splash, zed, st, tg, smode) end
    if result == "again" and st.sabHits < 60 then return true end
    if result == "again" then result = "danificou" end
    if st.sabArson then data.arsonBusy = 0 end
    if BH.opt("SiegeThumpTarget", false) then pcall(function() zed:setThumpTarget(nil) end) end
    st.sab, st.sabArson = nil, false
    st.sabCd = BH.now() + BH.opt("SiegeCooldownHours", 0.15)
    if result then
        if smode ~= MODE_TOTAL then data.budget = math.max(0, data.budget - COST[tg.kind] - (st.sabArson and 2 or 0)) end
        local c = base.counts
        if result == "destruiu" or result == "quebrou" or result == "incendiou" then
            c[tg.kind] = math.max(0, (c[tg.kind] or 1) - 1)
            local tsq = getCell():getGridSquare(tg.x, tg.y, tg.z)
            if tsq then signature(tsq) end
        end
        if result == "incendiou" then
            data.arsonNext = BH.now() + BH.opt("SiegeFireCooldownDays", 3) * 24
            BH.setFlag(p, "siegeFire")
        end
        notice(p, data)
        BH.Bus.emit("siegeAction", p, tg.kind, result)
    end
    return true
end

BH.casteTicks = BH.casteTicks or {}
BH.casteTicks.hunter = tickHunter

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "siegeDebug" then return end
    if not BH.isAdmin(player) or not BH.rateLimit(player, "siegedbg", 2) then return end
    local d = sd(player)
    local lines = { string.format("orcamento %.1f, nivel BR %d, modo %d", d.budget, rageLevel(player), BH.opt("SiegeMode", 3)) }
    for i, b in ipairs(d.bases) do
        local parts = {}
        for k, v in pairs(b.counts) do parts[#parts + 1] = k .. "=" .. v end
        lines[#lines + 1] = string.format("base %d (%.0f,%.0f) pontuacao %.0f [%s]", i, b.x, b.y, b.score, table.concat(parts, ","))
    end
    if #d.bases == 0 then lines[#lines + 1] = "nenhuma base detectada ainda" end
    sendServerCommand(player, "BH", "diag", { lines = lines })
end)

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local signs = BH.data().siegeSigns
    if not signs or #signs == 0 then return end
    for _, p in ipairs(BH.players()) do
        if not BH.hasFlag(p, "siegeSign") then
            for _, s in ipairs(signs) do
                if math.floor(p:getZ()) == s.z and BH.dist(p:getX(), p:getY(), s.x, s.y) <= 5 then
                    BH.setFlag(p, "siegeSign")
                    sendServerCommand(p, "BH", "alert", { kind = "say", text = "Tres riscos de garra no chao. Foram eles." })
                    break
                end
            end
        end
    end
end)
