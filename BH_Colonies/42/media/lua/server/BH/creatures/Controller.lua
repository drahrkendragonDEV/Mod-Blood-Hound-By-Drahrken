
require "BH/dens/Provocation"

local prevIdentity = setmetatable({}, { __mode = "k" })

local function casteOf(zed)
    local ok, name = pcall(function() return zed:getOutfitName() end)
    if ok and name then return BH.OUTFIT_TO_CASTE[name] end
    return nil
end

local function denFor(zed, st)
    return (st.den and BH.data().dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
end

local function nearestCorpse(zed, radius)
    local cx, cy, cz = math.floor(zed:getX()), math.floor(zed:getY()), math.floor(zed:getZ())
    for dx = -radius, radius do
        for dy = -radius, radius do
            local sq = getCell():getGridSquare(cx + dx, cy + dy, cz)
            if sq then
                local body = sq:getDeadBody()
                if body then return sq, body end
            end
        end
    end
end

local function tickCollector(zed, st)
    local den = denFor(zed, st)
    if not den then return end
    if st.load > 0 then
        local a = BH.alpha and BH.alpha()
        if a and a.state == "sacrificing" and a.sacrifice and a.sacrifice.phase == "collecting" then
            if BH.depositToNomad(st.load) then st.load, st.loadKind = 0, nil return end
        end
        if BH.dist(zed:getX(), zed:getY(), den.x, den.y) < 3 then
            BH.addBiomass(den, st.load)
            st.load, st.loadKind = 0, nil
        else
            BH.sendTo(zed, den.x, den.y, den.z)
        end
        return
    end
    local sq, body = nearestCorpse(zed, 12)
    if not sq then return end
    if BH.dist(zed:getX(), zed:getY(), sq:getX(), sq:getY()) < 2 then
        local kind = "zombie"
        local ok, isPlayer = pcall(function() return body:isPlayer() end)
        if ok and isPlayer then kind = "player" end
        st.load, st.loadKind = BH.BIOMASS_VALUE[kind], kind
        pcall(function() sq:removeCorpse(body, true) end)
    else
        BH.sendTo(zed, sq:getX(), sq:getY(), sq:getZ())
    end
end

local function tickScout(zed, st)
    local t = zed:getTarget()
    if t and instanceof(t, "IsoPlayer") then
        local pd = BH.playerData(t)
        pd.mark = math.min(100, pd.mark + 0.02)
        if BH.unlockEntry then BH.unlockEntry(t, "hunter_basic", 1) end
    end
end

local function tickAlpha(zed, st)
    local best, lvl = nil, -1
    for _, p in ipairs(BH.players()) do
        local l = BH.playerData(p).level
        if l > lvl then best, lvl = p, l end
    end
    if best then BH.sendTo(zed, best:getX() + ZombRand(-8, 8), best:getY() + ZombRand(-8, 8), best:getZ()) end
end

local function applyProvState(zed, st)
    local den = denFor(zed, st)
    if not den then return "hunt" end
    if den.aggressive and (den.prov or 0) < 50 then den.prov = 50 end
    local s = BH.provState(den)
    st.provState = s
    if s == "dormant" or (s == "wary" and not st.provoked) then
        pcall(function() zed:setTarget(nil) end)
        return "passive"
    end
    if s == "wary" then
        pcall(function() zed:setTarget(nil) end)
        return "growl"
    end
    if s == "hostile" then return "wolf" end
    return "hunt"
end

local function tickWolf(zed, st)
    local W = BH.WOLFLIKE
    local t = zed:getTarget()
    if not (t and instanceof(t, "IsoPlayer")) then return end
    local detect = W.detect * (BH.envDetect and BH.envDetect() or 1) * (1 + (BH.scentOf and BH.scentOf(t) or 0) / 100)
    if BH.camoIndifference then detect = detect * (1 - BH.camoIndifference(t, st.caste)) end
    pcall(function()
        if t:isSneaking() then detect = detect * 0.6 elseif t:isRunning() then detect = detect * 1.25 end
    end)
    st.origin = st.origin or { x = zed:getX(), y = zed:getY() }
    local d = BH.dist(zed:getX(), zed:getY(), t:getX(), t:getY())
    if d > detect then pcall(function() zed:setTarget(nil) end) end
    if BH.dist(zed:getX(), zed:getY(), st.origin.x, st.origin.y) > W.leash then
        pcall(function() zed:setTarget(nil) end)
        local den = denFor(zed, st)
        if den then BH.sendTo(zed, den.x, den.y, den.z) end
        st.origin = nil
    end
end

local function tickZombie(zed)
    local caste = casteOf(zed)
    if not caste then return end
    local st = BH.state[zed]
    if not st then st = { caste = caste, load = 0 }; BH.state[zed] = st end
    local id = zed:getPersistentOutfitID()
    if prevIdentity[zed] and prevIdentity[zed] ~= id then
        BH.state[zed] = { caste = caste, load = 0 }
        st = BH.state[zed]
    end
    prevIdentity[zed] = id

    local md = zed:getModData()
    if (md.bhTick or 0) > 0 then md.bhTick = md.bhTick - 1 return end
    md.bhTick = 30

    if caste == "queen" and BH.slamTick then BH.slamTick(zed, st) end
    if caste == "alpha" then tickAlpha(zed, st) return end
    if st.nomad or st.alphaSacrifice then return end
    if caste == "queen" then return end

    local mode = applyProvState(zed, st)
    local hook = BH.casteTicks and BH.casteTicks[caste]
    if hook and hook(zed, st, mode) then return end
    if mode == "wolf" then tickWolf(zed, st) end
    if mode == "passive" or mode == "growl" then return end
    if caste == "collector" then tickCollector(zed, st)
    elseif caste == "scout" then tickScout(zed, st) end
end

Events.OnZombieUpdate.Add(function(zed)
    if isClient() then return end
    tickZombie(zed)
end)

Events.OnZombieCreate.Add(function(zed)
    if isClient() then return end
    if not zed:isPersistentOutfitInit() then
        pcall(function()
            local vis = zed:getHumanVisual()
            if vis then vis:setOutfit(nil) end
            zed:dressInPersistentOutfitID(zed:getPersistentOutfitID())
        end)
    end
end)

Events.OnZombieDead.Add(function(zed)
    if isClient() then return end
    local caste = casteOf(zed)
    if not caste then return end
    local st = BH.state[zed] or { caste = caste, load = 0 }
    BH.state[zed] = nil

    if st.consumed then return end
    if st.alphaSacrifice then
        if BH.onSacrificialNomadDeath then BH.onSacrificialNomadDeath() end
        return
    end
    if st.nomad then
        if BH.onNomadDeath then BH.onNomadDeath(zed) end
        return
    end
    if caste == "alpha" then
        if BH.onAlphaDeath then BH.onAlphaDeath(zed) end
        if BH.Bus then BH.Bus.emit("alphaDied", zed) end
    end

    local den = denFor(zed, st)
    if den and den.pop[caste] and den.pop[caste] > 0 then den.pop[caste] = den.pop[caste] - 1 end
    if caste == "queen" and den then
        den.queenAlive = false
        local kq = zed:getAttackedBy()
        if BH.Bus then BH.Bus.emit("queenKilled", den, (kq and instanceof(kq, "IsoPlayer")) and kq or nil) end
        BH.destroyDen(den.id)
    end

    if caste ~= "queen" and caste ~= "alpha" and ZombRand(100) < 25 then
        pcall(function() zed:getInventory():AddItem("BH.BHOrgan") end)
    end

    local killer = zed:getAttackedBy()
    if killer and instanceof(killer, "IsoPlayer") and BH.onBHKilledByPlayer then
        BH.call("onBHKilledByPlayer", killer, zed, caste, st)
    end
end)
