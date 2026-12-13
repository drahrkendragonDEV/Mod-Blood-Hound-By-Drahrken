require "BH/Core/Util"
if not BH.registerModule("hosts", 1, "1.11") then return end

BH.Compat = BH.Compat or { foreign = {} }
function BH.Compat.registerForeignOutfit(prefix)
    BH.Compat.foreign[#BH.Compat.foreign + 1] = prefix
end

-- niveis 1 e 2 sao o infectado comum com DNA BH (sem corpo proprio); 3 e 4 trocam o corpo
BH.HOST_STAGES = {
    { id = "hospede",            level = 1, name = "Hospede Maldito",     outfit = nil,                           bio = 0,   hp = 1.0 },
    { id = "possesso",           level = 2, name = "Possesso Maldito",    outfit = nil,                           bio = 10,  hp = 1.3 },
    { id = "aglutinante",        level = 3, name = "Aglutinante Maldito", outfit = "BH_Host_Aglutinante",         bio = 40,  hp = 2.0 },
    { id = "brutalizador",       level = 4, name = "Brutalizador Maldito", outfit = "BH_Host_Brutalizador",       bio = 120, hp = 5.0 },
    { id = "brutalizador_unico", level = 4, name = "Brutalizador Maldito (variante unica)", outfit = "BH_Host_BrutalizadorUnico", bio = 400, hp = 9.0, unique = true },
}

BH.CASTES.infested = { outfit = "BH_Infested" }
BH.OUTFIT_TO_CASTE["BH_Infested"] = "infested"

local function store()
    local d = BH.data()
    d.hosts = d.hosts or {}
    local s = d.hosts
    s.list = s.list or {}
    s.brute = s.brute or { state = "none" }
    s.remains = s.remains or {}
    s.pending = s.pending or {}
    return s
end

local function keyOf(zed)
    local ok, id = pcall(function() return zed:getPersistentOutfitID() end)
    return ok and id and tostring(id) or nil
end

local function foreignName(name)
    if not name then return false end
    if BH.OUTFIT_TO_CASTE and BH.OUTFIT_TO_CASTE[name] then return true end
    if string.find(name, "^BH_") then return true end
    for _, prefix in ipairs(BH.Compat.foreign) do
        if string.find(name, "^" .. prefix) then return true end
    end
    local extra = BH.opt("HostIgnoreOutfits", "-")
    if extra ~= "-" then
        for prefix in string.gmatch(extra, "[^;]+") do
            if string.find(name, "^" .. prefix) then return true end
        end
    end
    return false
end

-- Lista PROVISORIA: nomes da categoria Outfits do PZwiki, sem espacos. A lista da fonte esta incompleta;
-- use HostStandardExtra para acrescentar roupas vanilla que estiverem faltando.
BH.VANILLA_OUTFITS = {
    "AirCrew",
    "AirportSecurityTarmac",
    "AirportWorkerTarmac",
    "AmbulanceDriver",
    "ArmyCamoDesert",
    "ArmyCamoGreen",
    "ArmyInstructor",
    "ArmyServiceUniform",
    "Bandit",
    "BanditEarly",
    "BanditLate",
    "BankRobber",
    "BankRobberSuit",
    "BaseballFanKY",
    "BaseballPlayerKY",
    "BaseballPlayerRangers",
    "BaseballPlayerZ",
    "Biker",
    "Bob",
    "Bowling",
    "BoxingBlue",
    "BoxingRed",
    "Camper",
    "Chef",
    "Classy",
    "CookGeneric",
    "CookIceCream",
    "CookJays",
    "CookSpiffos",
    "CostumeBeastMom",
    "CostumeBloodFirst",
    "CostumeChunk",
    "CostumeCommandoIan",
    "CostumeCommandoJohn",
    "CostumeGeneral",
    "CostumeGrimeyRick",
    "CostumeMonster",
    "CostumeScarecrow",
    "CostumeSetup",
    "CostumeUppermostFirearm",
    "CostumeVampire",
    "CostumeWildWestClown",
    "CostumeWildWestCowpoke",
    "CostumeWildWestFancy",
    "CostumeWildWestMountainPerson",
    "CostumeWildWestOutlaw",
    "CostumeWitch",
    "CostumeWizard",
    "CowboyStripper",
    "Cultist",
    "Cyclist",
    "Detective",
    "Doctor",
    "DressLong",
    "DressShort",
    "Duke",
    "ExterminatorSuited",
    "Farmer",
    "Fireman",
    "FiremanFullSuit",
    "FiremanStripper",
    "Fisherman",
    "FitnessInstructor",
    "FootballBlack",
    "FootballGold",
    "FootballWhite",
    "Foreman",
    "Fossoil",
    "Gas2Go",
    "Gaudy",
    "Generic01",
    "Generic02",
    "Generic03",
    "Generic04",
    "Generic05",
    "GenericSkirt",
    "Ghillie",
    "GigaMartEmployee",
    "Golfer",
    "Goth",
    "Groom",
    "Groucho",
    "GrouchoTshirt",
    "Grunge",
    "GuitarGuy",
    "HazardSuit",
    "Hobbo",
    "HockeyPsycho",
    "HonorStudent",
    "HospitalPatient",
    "HospitalPatientBathrobe",
    "Hunter",
    "IT",
    "IceHockeyBlack",
    "IceHockeyBlackGoalie",
    "IceHockeyBlue",
    "IceHockeyBlueGoalie",
    "IceHockeyRed",
    "IceHockeyRedGoalie",
    "IceHockeyWhite",
    "IceHockeyWhiteGoalie",
    "Inmate",
    "InmateEscaped",
    "Jockey01",
    "Jockey02",
    "Jockey03",
    "Jockey04",
    "Jockey05",
    "Jockey06",
    "MadScientist",
    "MallSecurity",
    "MayorWestpoint",
    "McCoys",
    "Mechanic",
    "MetalWorker",
    "Mob",
    "MobCasual",
    "Naked",
    "Nurse",
    "OfficeWorker",
    "OfficeWorkerSkirt",
    "Party",
    "Pharmacist",
    "PlonkiesGuy",
    "Police",
    "PoliceRiot",
    "PoliceSWAT",
    "PoliceState",
    "PoliceStripper",
    "Postal",
    "Priest",
    "Punk",
    "Redneck",
    "Resident",
    "Retiree",
    "RevPeterWatts",
    "RiverboatCaptain",
    "Rocker",
    "Sanitation",
    "Santa",
    "SantaGreen",
    "Scarecrow",
    "Security",
    "ShellSuitBlue",
    "ShellSuitPink",
    "ShellSuitTeal",
    "SheriffDeputy",
    "Ski",
    "SportsFan",
    "StreetSports",
    "Stripper",
    "StripperBlack",
    "StripperNaked",
    "Student",
    "Survivalist",
    "Survivalist02",
    "Survivalist02Late",
    "Survivalist03",
    "Survivalist03Mid",
    "Survivalist04",
    "Survivalist04Late",
    "Survivalist04Mid",
    "Survivalist05",
    "Survivalist05Late",
    "SurvivalistLate",
    "SurvivalistMid",
    "Swimmer",
    "Teacher",
    "Thug",
    "ThunderGas",
    "Trader",
    "Trucker",
    "Varsity",
    "Veteran",
    "WaiterClassy",
    "WaiterDiner",
    "WaiterJays",
    "WaiterMarket",
    "WaiterPileOCrepe",
    "WaiterPizzaWhirled",
    "WaiterRestaurant",
    "WaiterStripper",
    "WaiterTachoDelPancho",
}
BH.VANILLA_SET = {}
for _, n in ipairs(BH.VANILLA_OUTFITS) do BH.VANILLA_SET[n] = true end
BH.unknownOutfits = BH.unknownOutfits or {}

local function isStandardName(name)
    if not name or foreignName(name) then return false end
    if not BH.opt("HostStandardOnly", true) then return true end
    if BH.VANILLA_SET[name] then return true end
    local extra = BH.opt("HostStandardExtra", "-")
    if extra ~= "-" then
        for n in string.gmatch(extra, "[^;]+") do
            if n == name then return true end
        end
    end
    BH.unknownOutfits[name] = (BH.unknownOutfits[name] or 0) + 1
    return false
end

local function isStandard(zed)
    local ok, name = pcall(function() return zed:getOutfitName() end)
    return ok and isStandardName(name)
end

local function isForeign(zed)
    local ok, name = pcall(function() return zed:getOutfitName() end)
    return ok and foreignName(name)
end

local function hostOf(zed)
    local k = keyOf(zed)
    return k and store().list[k], k
end

local function countFor(denId)
    local n = 0
    for _, h in pairs(store().list) do
        if h.den == denId then n = n + 1 end
    end
    return n
end

local function capFor(den)
    return BH.opt("HostCapPerDen", 2) * math.max(1, den and den.tier or 1)
end

local function playersNear(x, y, r, fn)
    for _, p in ipairs(BH.players()) do
        if BH.dist(p:getX(), p:getY(), x, y) <= r then fn(p) end
    end
end

local function register(zed, stage, denId)
    local k = keyOf(zed)
    if not k then return nil end
    store().list[k] = { stage = stage, bio = 0, den = denId, since = BH.now(), seen = BH.now() }
    zed:getModData().BHHost = stage
    playersNear(zed:getX(), zed:getY(), 40, function(p) BH.setFlag(p, "hostLevel1") end)
    return k
end

local function evolve(zed, h, k, to)
    local def, prev, s = BH.HOST_STAGES[to], BH.HOST_STAGES[to - 1], store()
    if def.unique then
        local b = s.brute
        if b.state == "alive" then return false end
        local days = BH.opt("HostBruteRespawnDays", 0)
        if b.state == "dead" and (days <= 0 or BH.now() - (b.diedAt or 0) < days * 24) then return false end
    end
    s.list[k] = nil
    if BH.opt("HostVisuals", false) and def.outfit then
        pcall(function() zed:dressInPersistentOutfit(def.outfit) end)
    end
    local nk = keyOf(zed) or k
    h.stage, h.since = to, BH.now()
    s.list[nk] = h
    local ratio = 1 + (def.hp / prev.hp - 1) * BH.opt("HostHealthMult", 1.0)
    pcall(function() zed:setHealth(zed:getHealth() * ratio) end)
    zed:getModData().BHHost = to
    if def.unique then
        s.brute = { state = "alive", key = nk, seen = BH.now(), count = s.brute.count or 0 }
    end
    playersNear(zed:getX(), zed:getY(), 40, function(p) BH.setFlag(p, "hostLevel" .. def.level) end)
    BH.Bus.emit("hostEvolved", zed, to)
    return true
end

local function eatNearbyCorpse(zed)
    local cell, zx, zy, z = getCell(), math.floor(zed:getX()), math.floor(zed:getY()), math.floor(zed:getZ())
    for dx = -1, 1 do
        for dy = -1, 1 do
            local sq = cell:getGridSquare(zx + dx, zy + dy, z)
            local body = sq and sq:getDeadBody()
            if body then
                local ok, isZ = pcall(function() return body:isZombie() end)
                if ok and isZ then
                    pcall(function() sq:removeCorpse(body, true) end)
                    return BH.BIOMASS_VALUE and BH.BIOMASS_VALUE.zombie or 5
                end
            end
        end
    end
    return 0
end

local function feed(zed, h)
    local gain = 0.05
    local den = BH.nearestDen(zed:getX(), zed:getY(), 30)
    if den then gain = gain + 0.05 * den.tier end
    if h.stage >= 2 and ZombRand(100) < 30 then gain = gain + eatNearbyCorpse(zed) end
    return gain
end

-- ===== Via 1: restos de biomassa mista atraem e alimentam zumbis =====
function BH.addRemains(x, y, z, amount)
    local s = store()
    if #s.remains >= BH.opt("HostRemainsCap", 30) then table.remove(s.remains, 1) end
    s.remains[#s.remains + 1] = { x = x, y = y, z = z, t = BH.now(), amt = amount or 1 }
end

local function tryInfectFed(z, r, zlist)
    if hostOf(z) or not isStandard(z) then return end
    local radius, zn, hn = BH.opt("HostRegionRadius", 60), 0, 0
    for i = 0, zlist:size() - 1 do
        local o = zlist:get(i)
        if o:isAlive() and not BH.state[o] and BH.dist(o:getX(), o:getY(), r.x, r.y) <= radius then
            zn = zn + 1
            if hostOf(o) then hn = hn + 1 end
        end
    end
    if hn + 1 > math.floor(zn / BH.opt("HostRatio", 10)) then return end
    local den = BH.nearestDen(r.x, r.y, 150)
    if register(z, 1, den and den.id) then BH.Bus.emit("hostInfected", z, "feeding") end
end

local function processRemains(zlist, now)
    local s = store()
    local life = BH.opt("HostRemainsHours", 24)
    for i = #s.remains, 1, -1 do
        local r = s.remains[i]
        if r.amt <= 0 or now - r.t > life then table.remove(s.remains, i) end
    end
    if #s.remains == 0 then return end
    local need = BH.opt("HostFeedMinutes", 3)
    local lure = math.floor(now * 60) % 5 == 0
    local lured, lureRadius = 0, BH.opt("HostLureRadius", 25)
    for i = 0, zlist:size() - 1 do
        local z = zlist:get(i)
        if z:isAlive() and not BH.state[z] and isStandard(z) then
            for _, r in ipairs(s.remains) do
                local d = BH.dist(z:getX(), z:getY(), r.x, r.y)
                if lure and r.amt > 0 and d > 2 and d <= lureRadius and lured < 15 and not z:getTarget() then
                    BH.sendTo(z, r.x, r.y, r.z)
                    lured = lured + 1
                end
                if r.amt > 0 and d <= 2 then
                    local md = z:getModData()
                    md.BHFeed = (md.BHFeed or 0) + 1
                    r.amt = r.amt - 0.05
                    if md.BHFeed == need then tryInfectFed(z, r, zlist) end
                    break
                end
            end
        end
    end
end

local function reanimateDelayHours()
    local mode = BH.opt("HostReanimate", 1)
    if mode == 1 then
        local zl = SandboxVars and SandboxVars.ZombieLore
        mode = (zl and tonumber(zl.Reanimate)) or 3
    else
        mode = mode - 1
    end
    if mode <= 1 then return 0
    elseif mode == 2 then return ZombRand(31) / 3600
    elseif mode == 3 then return ZombRand(61) / 3600
    elseif mode == 4 then return ZombRand(721) / 60
    elseif mode == 5 then return 48 + ZombRand(1441) / 60
    end
    return 168 + ZombRand(10081) / 60
end

-- ===== Via 2: Infestados matam um zumbi, que reanima ja infectado =====
local function nearestVictim(zed, radius)
    local list, best, bd = getCell():getZombieList(), nil, radius
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z ~= zed and z:isAlive() and not BH.state[z] and not hostOf(z) and isStandard(z) then
            local d = BH.dist(zed:getX(), zed:getY(), z:getX(), z:getY())
            if d < bd then best, bd = z, d end
        end
    end
    return best
end

local function tickInfested(zed, st, mode)
    local t = zed:getTarget()
    if t and instanceof(t, "IsoPlayer") and mode ~= "passive" and mode ~= "growl" then return false end
    local v = st.victim
    if v and (not v:isAlive() or hostOf(v)) then v = nil end
    if not v then v = nearestVictim(zed, 25) end
    st.victim = v
    if not v then return false end
    pcall(function() zed:setTarget(nil) end)
    if BH.dist(zed:getX(), zed:getY(), v:getX(), v:getY()) <= 1.6 then
        local x, y, z = v:getX(), v:getY(), v:getZ()
        pcall(function() v:Kill(nil) end)
        store().pending[#store().pending + 1] = { x = x, y = y, z = z, t = BH.now(), due = BH.now() + reanimateDelayHours(), den = st.den }
        st.victim = nil
    else
        BH.sendTo(zed, v:getX(), v:getY(), v:getZ())
    end
    return true
end

BH.casteTicks = BH.casteTicks or {}
BH.casteTicks.infested = tickInfested

local function processPending(now)
    local s = store()
    for i = #s.pending, 1, -1 do
        local p = s.pending[i]
        local due = p.due or (p.t + 1 / 60)
        if now >= due then
            local cx, cy, cz = math.floor(p.x), math.floor(p.y), math.floor(p.z)
            local loaded = getCell():getGridSquare(cx, cy, cz) ~= nil
            if not loaded then
                if now - due > 48 then table.remove(s.pending, i) end
            else
                local done = false
                for dx = -1, 1 do
                    for dy = -1, 1 do
                        if not done then
                            local sq = getCell():getGridSquare(cx + dx, cy + dy, cz)
                            local body = sq and sq:getDeadBody()
                            if body then
                                local ok, isZ = pcall(function() return body:isZombie() end)
                                local okS, skel = pcall(function() return body:isSkeleton() end)
                                if ok and isZ and not (okS and skel) then
                                    local ok2, z = pcall(function() return body:reanimate() end)
                                    if ok2 and z and register(z, 1, p.den) then BH.Bus.emit("hostInfected", z, "infested") end
                                    done = true
                                end
                            end
                        end
                    end
                end
                table.remove(s.pending, i)
            end
        end
    end
end

function BH.hostNear(x, y, radius)
    local list = getCell():getZombieList()
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z:isAlive() and BH.dist(z:getX(), z:getY(), x, y) <= radius and hostOf(z) then return true end
    end
    return false
end

local function maintainInfested()
    local want = BH.opt("InfestedPerDen", 1)
    if want <= 0 then return end
    local counts = {}
    for z, st in pairs(BH.state) do
        if st.caste == "infested" and z:isAlive() and st.den then counts[st.den] = (counts[st.den] or 0) + 1 end
    end
    for _, den in pairs(BH.data().dens) do
        if den.tier >= BH.opt("InfestedMinTier", 2) and (counts[den.id] or 0) < want then
            local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
            for _, p in ipairs(BH.players()) do
                if BH.dist(p:getX(), p:getY(), den.x, den.y) <= rings.outer + 30 then
                    BH.spawnNear("infested", den.x, den.y, den.z, 6, 20, den.id)
                    break
                end
            end
        end
    end
end

-- ===== Evolucao, semeadura opcional e morte =====
function BH.hostSeedFromCorpse(body, collector)
    if not BH.opt("HostEnabled", true) then return false end
    local ok, isZ = pcall(function() return body:isZombie() end)
    if not (ok and isZ) then return false end
    local okN, name = pcall(function() return body:getOutfitName() end)
    if not (okN and isStandardName(name)) then return false end
    if ZombRand(100) >= BH.opt("HostSeedChance", 0) then return false end
    local st = BH.state[collector]
    local den = st and st.den and BH.data().dens[st.den]
    if den and countFor(den.id) >= capFor(den) then return false end
    local ok2, z = pcall(function() return body:reanimate() end)
    if not (ok2 and z) then return false end
    register(z, 1, den and den.id)
    return true
end

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("HostEnabled", true) then return end
    local s, now = store(), BH.now()
    local list = getCell():getZombieList()
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        local h, k = hostOf(z)
        if h and z:isAlive() then
            h.bio, h.seen = h.bio + feed(z, h), now
            if h.stage >= 5 then
                s.brute.seen, s.brute.key = now, k
            else
                local nextDef = BH.HOST_STAGES[h.stage + 1]
                if h.bio >= nextDef.bio * BH.opt("HostEvolveCost", 1.0) then evolve(z, h, k, h.stage + 1) end
            end
        end
    end
    processRemains(list, now)
    processPending(now)
    local b = s.brute
    if b.state == "alive" and now - (b.seen or now) > BH.opt("HostBruteLostHours", 48) then
        s.brute = { state = "none", count = b.count }
    end
end)

Events.EveryTenMinutes.Add(function()
    if isClient() or not BH.opt("HostEnabled", true) then return end
    maintainInfested()
    local chance = BH.opt("HostSpawnChance", 0)
    if chance <= 0 then return end
    local list = getCell():getZombieList()
    for _, den in pairs(BH.data().dens) do
        if den.tier >= 2 then
            local rings = BH.TIER_RINGS[math.min(den.tier, #BH.TIER_RINGS)]
            local n = countFor(den.id)
            for i = 0, list:size() - 1 do
                if n >= capFor(den) then break end
                local z = list:get(i)
                if z:isAlive() and not BH.state[z] and BH.dist(z:getX(), z:getY(), den.x, den.y) <= rings.mid
                    and not hostOf(z) and isStandard(z) and ZombRand(100) < chance then
                    if register(z, 1, den.id) then n = n + 1 end
                end
            end
        end
    end
end)

Events.OnZombieDead.Add(function(zed)
    if isClient() then return end
    local h, k = hostOf(zed)
    if not h then return end
    local s = store()
    s.list[k] = nil
    if h.stage == 3 then
        local den = BH.nearestDen(zed:getX(), zed:getY(), 150)
        if den then BH.addBiomass(den, BH.opt("HostBurstBiomass", 6)) end
    elseif h.stage >= 4 then
        playersNear(zed:getX(), zed:getY(), 40, function(p) BH.setFlag(p, "brutalizerKilled") end)
        if h.stage >= 5 then
            s.brute = { state = "dead", diedAt = BH.now(), count = (s.brute.count or 0) + 1 }
            BH.Bus.emit("bruteKilled", zed)
        end
    end
    BH.Bus.emit("hostDied", zed, h.stage)
end)

local function unknownSummary()
    local arr = {}
    for n, c in pairs(BH.unknownOutfits) do arr[#arr + 1] = { n = n, c = c } end
    table.sort(arr, function(a, b) return a.c > b.c end)
    local out = {}
    for i = 1, math.min(8, #arr) do out[i] = arr[i].n .. " x" .. arr[i].c end
    return #out > 0 and table.concat(out, ", ") or "nenhuma"
end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "hostsDebug" then return end
    if not BH.isAdmin(player) or not BH.rateLimit(player, "hostdbg", 2) then return end
    local s, per = store(), { 0, 0, 0, 0, 0 }
    for _, h in pairs(s.list) do per[h.stage] = per[h.stage] + 1 end
    local inf = 0
    for z, st in pairs(BH.state) do if st.caste == "infested" and z:isAlive() then inf = inf + 1 end end
    sendServerCommand(player, "BH", "diag", { lines = {
        string.format("hospedes %d, possessos %d, aglutinantes %d, brutalizadores %d, unico %d", per[1], per[2], per[3], per[4], per[5]),
        string.format("infestados vivos %d, restos %d, reanimacoes pendentes %d", inf, #s.remains, #s.pending),
        string.format("brutalizador unico: %s (mortes %d)", s.brute.state, s.brute.count or 0),
        "roupas desconhecidas ignoradas: " .. unknownSummary(),
    } })
end)
