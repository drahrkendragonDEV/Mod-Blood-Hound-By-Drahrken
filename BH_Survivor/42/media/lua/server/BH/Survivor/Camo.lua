require "BH/Core/Util"
require "BH/Survivor/Stage"
if not BH.registerModule("survivor", 1, "1.11") then return end

local PARTS = { Torso_Upper = 3, Torso_Lower = 2, Head = 2, Hand_L = 1, Hand_R = 1, UpperArm_L = 1, UpperArm_R = 1 }
local SICK_CAP = 70
local STAGE_CAP = { [0] = 70, 85, 88, 95 }

function BH.camo(p)
    local pd = BH.pdata(p)
    pd.camo = pd.camo or { phase = "none", untilT = 0, coverUntil = 0, mut = 0, parts = {}, quality = 1, cover = 0 }
    local c = pd.camo
    c.doses = c.doses or {}
    c.res = c.res or 0
    c.lastDose = c.lastDose or 0
    c.overF = c.overF or 0
    c.stage = c.stage or 0
    c.firstDone = c.firstDone or false
    return c
end

function BH.camoLevel(p)
    local ok, lvl = pcall(function() return p:getPerkLevel(Perks.BH_BloodCamo) end)
    return ok and lvl or 0
end

function BH.camoResistance(p)
    local c = BH.camo(p)
    return math.min(100, 10 * BH.camoLevel(p) + c.res * 0.1)
end

function BH.camoMutCap(p)
    return math.min(100, 10 * (BH.camoLevel(p) + 1))
end

local function addMutation(p, c, amount)
    local cap = BH.camoMutCap(p)
    c.mut = math.max(c.mut, math.min(cap, c.mut + amount))
end

function BH.bloodCover(p)
    local ok0, vis = pcall(function() return p:getHumanVisual() end)
    if not ok0 or not vis then return 0 end
    local sum, wsum = 0, 0
    for name, w in pairs(PARTS) do
        local ok, v = pcall(function() return vis:getBlood(BloodBodyPartType.FromString(name)) end)
        if ok and v then sum = sum + v * w end
        wsum = wsum + w
    end
    return sum / wsum
end

local PERCENT = { FOOD_SICKNESS = true, POISON = true }

local function statMax(which)
    local ok, m = pcall(function() return CharacterStat[which]:getMaximumValue() end)
    if ok and m and m > 0 then return m end
    return PERCENT[which] and 100 or 1
end

local function getStat(p, which)
    local ok, v = pcall(function() return p:getStats():get(CharacterStat[which]) end)
    if not ok or not v then return 0 end
    local m = statMax(which)
    return PERCENT[which] and (v / m * 100) or (v / m)
end

local function setStat(p, which, value)
    local m = statMax(which)
    local raw = PERCENT[which] and (value / 100 * m) or (value * m)
    pcall(function() p:getStats():set(CharacterStat[which], raw) end)
end

local function raiseStat(p, which, target)
    if getStat(p, which) < target then setStat(p, which, target) end
end

local function getHealth(p)
    local h = 100
    pcall(function() h = p:getBodyDamage():getOverallBodyHealth() end)
    return h
end

-- a saude geral e derivada das 17 partes do corpo; ajusta todas ate a geral chegar ao alvo
local function setHealth(p, target, mode)
    pcall(function()
        local bd = p:getBodyDamage()
        local parts, orig = {}, {}
        for i = 0, 16 do
            parts[i] = bd:getBodyPart(BodyPartType.FromIndex(i))
            orig[i] = parts[i]:getHealth()
        end
        local lo, hi = 0, 100
        for _ = 1, 10 do
            local mid = (lo + hi) / 2
            for i = 0, 16 do
                local v = (mode == "cap") and math.min(orig[i], mid) or math.max(orig[i], mid)
                parts[i]:SetHealth(v)
            end
            bd:calculateOverallHealth()
            if bd:getOverallBodyHealth() > target then hi = mid else lo = mid end
        end
    end)
end

local function say(p, text)
    sendServerCommand(p, "BH", "alert", { kind = "say", text = text })
end

local function envelope(c)
    local span = math.max(0.01, c.untilT - c.startT)
    local t = math.min(1, math.max(0, (BH.now() - c.startT) / span))
    if t < 0.25 then return t / 0.25 end
    if t > 0.75 then return math.max(0, (1 - t) / 0.25) end
    return 1
end

function BH.applyRejection(p, c)
    local lethal = (c.stage or 0) >= 3
    local health = 100
    pcall(function() health = p:getBodyDamage():getOverallBodyHealth() end)
    if not lethal and (getStat(p, "POISON") > 5 or health < 40) then
        say(p, "Meu corpo nao aguenta isso agora.")
        return false
    end
    local e = lethal and 1 or envelope(c)
    raiseStat(p, "FOOD_SICKNESS", (c.peak or 30) * e)
    raiseStat(p, "FATIGUE", (c.fat or 0.7) * e)
    return true
end

function BH.camoTolerance(p)
    local base = BH.opt("CamoBaseDoses", 2)
    local per = BH.opt("CamoDosesPerLevel", 2)
    return math.min(BH.opt("CamoMaxDoses", 12), base + per * BH.camoLevel(p))
end

function BH.camoDosesToday(p)
    local c = BH.camo(p)
    local now, sum = BH.now(), 0
    for i = #c.doses, 1, -1 do
        if now - c.doses[i].t > 24 then table.remove(c.doses, i) else sum = sum + c.doses[i].w end
    end
    return sum
end

local function registerDose(c, w, over)
    local now = BH.now()
    c.doses[#c.doses + 1] = { t = now, w = w }
    if over > 0 then
        c.res = math.max(0, c.res - 10 * math.min(over, 3))
    else
        local gain = 4 * BH.opt("CamoResistGain", 1.0)
        if c.lastDose > 0 and now - c.lastDose <= 36 then gain = gain * 1.5 end
        c.res = math.min(100, c.res + gain * w)
    end
    c.lastDose = now
end

function BH.camoStatus(p)
    local c = BH.camo(p)
    local now, remain = BH.now(), 0
    if c.phase == "reject" then remain = math.max(0, c.untilT - now)
    elseif c.phase == "adapt" then remain = math.max(0, c.coverUntil - now) end
    return {
        used = BH.camoDosesToday(p), tol = BH.camoTolerance(p), resist = math.floor(BH.camoResistance(p)),
        mut = math.floor(c.mut), mutCap = BH.camoMutCap(p), phase = c.phase, mode = c.mode, remain = remain,
        cover = math.floor((c.cover or 0) * 100),
        indC = math.floor(BH.camoIndifference(p, "collector") * 100),
        indH = math.floor(BH.camoIndifference(p, "hunter") * 100),
        level = BH.camoLevel(p), peak = math.floor(c.peak or 0), stage = c.stage or 0, firstDone = c.firstDone,
    }
end

function BH.sendCamoStatus(p)
    sendServerCommand(p, "BH", "camoStatus", BH.camoStatus(p))
end

function BH.startFirstExposure(p, mode, quality)
    local c = BH.camo(p)
    registerDose(c, mode == "topical" and 0.5 or 1, 0)
    local now = BH.now()
    c.mode, c.phase, c.quality, c.stage, c.overF = mode, "first", quality or 1, 0, 0
    c.startT = now
    c.nearUntil = now + BH.opt("CamoNearDeathHours", 1.0)
    c.recUntil = c.nearUntil + BH.opt("CamoRecoverHours", 1.0)
    c.untilT = now + BH.opt("CamoFirstHours", 28)
    c.peak, c.fat = 88, 1.0
    c.healed = false
    BH.Bus.emit("camoStart", p, mode)
    BH.setFlag(p, "camoFirstExposure")
    say(p, "Tudo escurece. Estou apagando.")
    BH.sendCamoStatus(p)
end

local function tickFirst(p, c, now)
    local h = getHealth(p)
    if now < c.nearUntil then
        raiseStat(p, "FOOD_SICKNESS", 88)
        raiseStat(p, "FATIGUE", 1.0)
        if h > 15 then setHealth(p, 12, "cap") elseif h < 8 then setHealth(p, 8, "floor") end
    elseif now < c.recUntil then
        local t = (now - c.nearUntil) / math.max(0.01, c.recUntil - c.nearUntil)
        local target = 12 + 58 * t
        if h < target then setHealth(p, target, "floor") end
        raiseStat(p, "FOOD_SICKNESS", 88 - 33 * t)
        raiseStat(p, "FATIGUE", 1.0 - 0.5 * t)
    else
        if not c.healed then
            setHealth(p, 85, "floor")
            c.healed = true
        end
        local t = math.min(1, math.max(0, (now - c.recUntil) / math.max(0.01, c.untilT - c.recUntil)))
        raiseStat(p, "FOOD_SICKNESS", 55 * (1 - t))
        raiseStat(p, "FATIGUE", 0.5 * (1 - t))
        if h < 8 then setHealth(p, 8, "floor") end
    end
    return now >= c.untilT
end

function BH.takeTestDose(p, def, over)
    local c = BH.camo(p)
    over = over or 0
    local stage = math.min(1, BH.camoStage(over))
    local r = BH.camoResistance(p) / 100
    c.peak = math.min(70, def.peak + 15 * over) * (1 - 0.9 * r)
    c.fat = 0.4
    registerDose(c, def.w, over)
    c.mode, c.phase, c.quality, c.overF, c.stage = "test", "reject", 0, over, stage
    c.startT = BH.now()
    c.untilT = c.startT + def.hours
    addMutation(p, c, 1 * BH.opt("CamoMutationRate", 1.0))
    BH.Bus.emit("camoStart", p, "test")
    BH.sendCamoStatus(p)
end

function BH.drinkAmpoule(p, quality, over)
    local c = BH.camo(p)
    if not c.firstDone then return BH.startFirstExposure(p, "ampoule", quality) end
    over = over or 0
    local q = quality or 1
    local stage = BH.camoStage(over)
    local r = BH.camoResistance(p) / 100
    local base = math.min(SICK_CAP, 50 + 7 * q)
    local peak
    if stage == 0 then peak = base * (1 - 0.9 * r)
    elseif stage >= 3 then peak = STAGE_CAP[3]
    else peak = (base + 15 * over) * (1 - 0.5 * r) end
    c.peak = math.min(STAGE_CAP[stage], math.max(stage == 0 and 0 or 40, peak))
    c.fat = ({ [0] = 0.7 * (1 - 0.9 * r), 0.9, 1.0, 1.0 })[stage]
    local hours = math.max(4, 12 - q)
    if stage == 0 then hours = hours * (1 - 0.5 * r)
    elseif stage == 1 then hours = hours * 1.5 * (1 - 0.3 * r)
    elseif stage == 2 then hours = hours * 2 * (1 - 0.3 * r)
    else hours = BH.opt("CamoLethalHours", 3) end
    registerDose(c, 1, over)
    c.mode, c.phase, c.quality, c.overF, c.stage = "ampoule", "reject", q, over, stage
    c.startT = BH.now()
    c.untilT = c.startT + math.max(2, hours)
    BH.Bus.emit("camoStart", p, "ampoule")
    BH.sendCamoStatus(p)
end

function BH.pourOnBody(p, quality, over)
    local c = BH.camo(p)
    if not c.firstDone then return BH.startFirstExposure(p, "topical", quality) end
    over = over or 0
    local q = quality or 1
    local stage = math.min(2, BH.camoStage(over))
    local r = BH.camoResistance(p) / 100
    c.peak = math.min(60, (30 + 15 * over) * (1 - 0.8 * r))
    c.fat = 0.8 * (1 - 0.8 * r) + 0.1 * stage
    registerDose(c, 0.5, over)
    c.mode, c.phase, c.quality, c.overF, c.stage = "topical", "reject", q, over, stage
    c.startT = BH.now()
    c.untilT = c.startT + math.max(1, 2 * (1 - 0.5 * r))
    c.coverUntil = c.startT + 36 * q / 2
    BH.Bus.emit("camoStart", p, "topical")
    BH.sendCamoStatus(p)
end

function BH.camoAntidote(p)
    if BH.hostInfectionCure then BH.hostInfectionCure(p) end
    local c = BH.camo(p)
    if c.phase == "reject" and c.stage >= 2 then
        c.stage = 1
        c.peak = math.min(c.peak or 60, 60)
        c.untilT = math.min(c.untilT, BH.now() + 0.5)
        if getStat(p, "FOOD_SICKNESS") > 60 then setStat(p, "FOOD_SICKNESS", 60) end
        say(p, "O antidoto aliviou o pior.")
        BH.sendCamoStatus(p)
    end
end

function BH.weatherWash(p)
    local w = 1
    pcall(function()
        if getClimateManager():getRainIntensity() > 0.1 and p:isOutside() then w = w + 3 end
    end)
    pcall(function()
        if p:getBodyDamage():getWetness() > 50 then w = w + 1 end
    end)
    return w / 60
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local rate = BH.opt("CamoMutationRate", 1.0)
    for _, p in ipairs(BH.players()) do
        local c = BH.camo(p)
        local now = BH.now()
        if c.lastDose > 0 and now - c.lastDose > 48 and c.res > 0 then c.res = math.max(0, c.res - 0.5 / 60) end
        if c.phase ~= "none" and math.floor(now * 60) % 5 == 0 then BH.sendCamoStatus(p) end
        if c.phase == "first" then
            if tickFirst(p, c, now) then
                c.phase, c.firstDone = "adapt", true
                c.coverUntil = now + 72
                addMutation(p, c, 8 * rate)
                pcall(function() p:getXp():AddXP(Perks.BH_BloodCamo, 80) end)
                BH.setFlag(p, "camoFirstDone")
                say(p, "Passou. Os dedos ainda tremem, mas estou vivo.")
                BH.sendCamoStatus(p)
            end
        elseif c.phase == "reject" then
            local okR = BH.applyRejection(p, c)
            if c.stage >= 3 and math.floor(now * 60) % 10 == 0 then say(p, "Estou morrendo. Preciso do antidoto.") end
            if okR == false then
                c.phase = "none"
            elseif now >= c.untilT then
                c.phase = (c.mode == "test") and "none" or "adapt"
                if c.mode == "ampoule" then
                    c.coverUntil = now + 72
                    addMutation(p, c, (4 + BH.camoLevel(p)) * rate)
                    if c.stage == 1 or c.stage == 2 then
                        c.mut = math.min(100, c.mut + c.stage * (2 + BH.camoLevel(p) / 2) * rate)
                    end
                end
                say(p, "Os efeitos passaram.")
                BH.sendCamoStatus(p)
            end
        elseif c.phase == "adapt" then
            c.coverUntil = c.coverUntil - BH.weatherWash(p)
            if now >= c.coverUntil then c.phase = "none" end
        end

        c.cover = BH.bloodCover(p)
        local total = 0
        local bd = p:getBodyDamage()
        for name in pairs(PARTS) do
            local ok, bleeding = pcall(function() return bd:isBodyPartBleeding(BodyPartType.FromString(name)) end)
            if ok and bleeding and c.cover > 0.3 then
                c.parts[name] = math.min(100, (c.parts[name] or 0) + 0.2 * c.cover)
            end
            total = total + (c.parts[name] or 0)
        end
        addMutation(p, c, total * 0.0005 * rate)
    end
end)

BH.Bus.on("bhKilled", function(p, zed, caste)
    local c = BH.camo(p)
    if c.phase == "adapt" and c.mode then c.coverUntil = c.coverUntil - 6 end
end)

function BH.camoIndifference(p, caste)
    local c = BH.camo(p)
    local lvl = BH.camoLevel(p)
    local need = ({ pup = 1, collector = 2, scout = 3, decoy = 3, hunter = 5 })[caste]
    if not need or lvl < need then return 0 end
    local fab = (c.phase == "adapt") and (0.3 + lvl * 0.07 + c.mut / 400) or 0
    local bloody = math.min(0.8, (c.cover or 0) * 0.9)
    return math.min(0.95, math.max(fab, bloody))
end

if Events.LevelPerk then
    Events.LevelPerk.Add(function(player, perk, level, levelUp)
        if perk == Perks.BH_BloodCamo and levelUp then BH.Bus.emit("camoLevelUp", player, level) end
    end)
end

-- ajudantes expostos para outros modulos do Survivor
BH.statRaise = raiseStat
BH.healthCap = function(p, target) setHealth(p, target, "cap") end
