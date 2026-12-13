
require "BH/dens/Dens"

function BH.provState(den)
    local p = den.prov or 0
    local d = BH.data()
    local camp = den.campaign and d.campaigns[den.campaign]
    local shift = camp and (camp.stage - 1) * 2 or 0
    if p >= BH.PROV.active - shift then return "active" end
    if p >= BH.PROV.hostile - shift then return "hostile" end
    if p >= BH.PROV.wary - shift then return "wary" end
    return "dormant"
end

function BH.addProvocation(den, amount, attacker)
    if not den then return end
    local mult = 1
    if attacker and instanceof(attacker, "IsoPlayer") then
        mult = 1 + BH.playerData(attacker).level * 0.1
    end
    if attacker and instanceof(attacker, "IsoPlayer") then den.lastAttackerName = attacker:getUsername() or "sp" end
    den.prov = math.min(100, (den.prov or 0) + amount * mult)
    den.provAt = BH.now()
end

Events.OnHitZombie.Add(function(zed, attacker, part, weapon)
    if isClient() then return end
    local st = BH.state[zed]
    if not st then return end
    local den = (st.den and BH.data().dens[st.den]) or BH.nearestDen(zed:getX(), zed:getY(), 150)
    BH.addProvocation(den, 6, attacker)
    st.provoked = true
    for z, s in pairs(BH.state) do
        if z ~= zed and z:isAlive()
           and BH.dist(z:getX(), z:getY(), zed:getX(), zed:getY()) <= BH.WOLFLIKE.packJoinRadius then
            s.provoked = true
        end
    end
end)

Events.EveryTenMinutes.Add(function()
    if isClient() then return end
    for _, den in pairs(BH.data().dens) do
        if (den.prov or 0) > 0 and BH.now() - (den.provAt or 0) > 6 then
            den.prov = math.max(0, den.prov - 1)
        end
        local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
        for _, p in ipairs(BH.players()) do
            if BH.dist(p:getX(), p:getY(), den.x, den.y) <= rings.inner then
                BH.addProvocation(den, 0.3, p)
            end
        end
    end
end)
