
require "BH/dens/Ecology"

local function casteOf(zed)
    local ok, name = pcall(function() return zed:getOutfitName() end)
    return ok and name and BH.OUTFIT_TO_CASTE[name] or nil
end

local function maturePup(zed, st)
    local d = BH.data()
    local den = (st.den and d.dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
    if not den then return end
    local want = BH.wantedPop(den)
    local best, bestGap = "hunter", -999
    for _, c in ipairs({ "hunter", "collector", "scout", "decoy" }) do
        local gap = (want[c] or 0) - (den.pop[c] or 0)
        if gap > bestGap then best, bestGap = c, gap end
    end
    pcall(function() zed:dressInPersistentOutfit(BH.CASTES[best].outfit) end)
    st.caste = best
    st.born = BH.now()
    den.pop.pup = math.max(0, den.pop.pup - 1)
    den.pop[best] = (den.pop[best] or 0) + 1
end

local function tickDecoy(zed, st)
    local t = zed:getTarget()
    if not (t and instanceof(t, "IsoPlayer")) then return end
    local den = (st.den and BH.data().dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
    if not den then return end
    BH.sendTo(zed, den.x + ZombRand(-6, 6), den.y + ZombRand(-6, 6), den.z)
    pcall(function() getWorldSoundManager():addSound(nil, zed:getX(), zed:getY(), zed:getZ(), 18, 18) end)
    local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
    if BH.dist(t:getX(), t:getY(), den.x, den.y) < rings.mid then
        BH.addProvocation(den, 3, t)
        if BH.unlockEntry then BH.unlockEntry(t, "decoy", 1) end
    end
end

Events.OnZombieUpdate.Add(function(zed)
    if isClient() then return end
    local st = BH.state[zed]
    if not st then return end
    local md = zed:getModData()
    if (md.bhTick2 or 0) > 0 then md.bhTick2 = md.bhTick2 - 1 return end
    md.bhTick2 = 12

    st.born = st.born or BH.now()
    if st.caste == "pup" and BH.now() - st.born >= BH.opt("PupMatureHours", 48) then
        maturePup(zed, st)
    elseif st.caste == "decoy" and (st.provState == "hostile" or st.provState == "active") then
        tickDecoy(zed, st)
    end

    local t = zed:getTarget()
    if t and instanceof(t, "IsoPlayer") and BH.toxinContact and BH.dist(zed:getX(), zed:getY(), t:getX(), t:getY()) < 1.4 then
        BH.call("toxinContact", t, st)
    end
end)
