
require "BH/campaign/Campaign"

BH.nomadZed = nil

local function nomadState()
    local d = BH.data()
    d.nomad = d.nomad or { lastAt = -99999, active = nil }
    return d.nomad
end

function BH.startNomad(regionKey, ox, oy, source, campaignId)
    local n = nomadState()
    if n.active then return false end
    local ang = ZombRand(360) * math.pi / 180
    local dist = 500 + ZombRand(800)
    n.active = {
        phase = "migrating", source = source, campaign = campaignId,
        x = ox, y = oy, tx = ox + math.cos(ang) * dist, ty = oy + math.sin(ang) * dist,
        born = BH.now(),
    }
    n.lastAt = BH.now()
    if BH.alert then BH.alert("nomad", "Algo enorme deixou a regiao, rastejando para longe.", ox, oy) end
    print("[BH] Nomade iniciada (" .. tostring(source) .. ")")
    return true
end

local function materialize(a)
    if BH.nomadZed and BH.nomadZed:isAlive() then return end
    local z = BH.spawn("queen", a.x, a.y, 0, nil, { form = "nomad", mobile = true })
    if not z then return end
    pcall(function() z:setCanWalk(true) end)
    BH.state[z].nomad = true
    BH.nomadZed = z
end

local function found(a)
    local x, y = math.floor(a.tx), math.floor(a.ty)
    local c, den = BH.seedCampaign(x, y, { origin = "nomad" })
    den.tier = 4
    den.biomass = BH.TIER_BIOMASS[4]
    den.aggressive = true
    den.prov = 50
    BH.buildSupport(c, den)
    if a.source == "campaign" and BH.onNomadCompleted then BH.onNomadCompleted(den) end
    if a.campaign and BH.data().campaigns[a.campaign] then BH.data().campaigns[a.campaign].stage = 9 end
    if BH.nomadZed and BH.nomadZed:isAlive() then
        BH.state[BH.nomadZed].consumed = true
        pcall(function() BH.nomadZed:removeFromWorld(); BH.nomadZed:removeFromSquare() end)
    end
    BH.nomadZed = nil
    nomadState().active = nil
end

function BH.onNomadDeath(zed)
    local n = nomadState()
    local a = n.active
    BH.nomadZed = nil
    if not a then return end
    for _ = 1, 6 do BH.spawnNear("hunter", zed:getX(), zed:getY(), 0, 4, 12, nil) end
    if a.campaign and BH.data().campaigns[a.campaign] then BH.data().campaigns[a.campaign].stage = 9 end
    n.active = nil
    if BH.alert then BH.alert("nomad", "A grande migrante caiu. O ar cheira a sangue.", zed:getX(), zed:getY()) end
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local a = nomadState().active
    if not a then return end

    if BH.nomadZed and BH.nomadZed:isAlive() then
        a.x, a.y = BH.nomadZed:getX(), BH.nomadZed:getY()
    end

    if a.phase == "migrating" then
        local d = BH.dist(a.x, a.y, a.tx, a.ty)
        if d < 8 then
            a.phase, a.foundAt = "founding", BH.now() + 1
        else
            local step = math.min(3, d)
            a.x = a.x + (a.tx - a.x) / d * step
            a.y = a.y + (a.ty - a.y) / d * step
            if BH.nomadZed and BH.nomadZed:isAlive() then
                BH.sendTo(BH.nomadZed, a.tx, a.ty, 0)
            end
        end
        for _, p in ipairs(BH.players()) do
            if BH.dist(p:getX(), p:getY(), a.x, a.y) < 80 then materialize(a) break end
        end
    elseif a.phase == "founding" and BH.now() >= a.foundAt then
        found(a)
    end
end)
