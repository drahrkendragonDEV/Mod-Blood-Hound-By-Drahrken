require "BH/Core/Util"

-- Infeccao letal do hospedeiro: so atinge quem NAO tem nivel de mutacao (habilidade) nem camuflagem.
local STAGE_AT = { 0, 0.33, 0.66, 1.0 }

local function inf(p)
    local pd = BH.pdata(p)
    pd.hinf = pd.hinf or { stage = 0, since = 0, seen = {} }
    return pd.hinf
end

function BH.hostInfectionImmune(p)
    if BH.camoLevel(p) > 0 then return true end
    local c = BH.camo(p)
    if (c.mut or 0) > 0 or (c.phase or "none") ~= "none" or (c.cover or 0) > 0 or (c.coverUntil or 0) > BH.now() then
        return true
    end
    return false
end

local function say(p, text)
    sendServerCommand(p, "BH", "alert", { kind = "say", text = text })
end

local function freshBite(p, h)
    local ok, parts = pcall(function() return p:getBodyDamage():getBodyParts() end)
    if not ok or not parts then return false end
    local fresh = false
    for i = 0, parts:size() - 1 do
        local b = false
        pcall(function() b = parts:get(i):bitten() end)
        local key = tostring(i)
        if b and not h.seen[key] then fresh = true end
        h.seen[key] = b or nil
    end
    return fresh
end

function BH.hostInfectionCure(p)
    local h = inf(p)
    if h.stage >= 1 and h.stage <= 3 then
        h.stage = 0
        say(p, "O antidoto cortou o que me consumia por dentro.")
        BH.Bus.emit("hostInfectionCured", p)
    end
end

Events.EveryOneMinute.Add(function()
    if isClient() or not BH.opt("HostInfectionEnabled", true) then return end
    for _, p in ipairs(BH.players()) do
        local h = inf(p)
        if freshBite(p, h) and BH.hostNear and BH.hostNear(p:getX(), p:getY(), 4) then
            BH.setFlag(p, "hostBitten")
            if BH.hostInfectionImmune(p) then
                say(p, "Algo estranho no meu sangue barrou o que veio na mordida.")
                BH.Bus.emit("hostInfectionResisted", p)
            elseif h.stage == 0 and ZombRand(100) < BH.opt("HostInfectionChance", 60) then
                h.stage, h.since = 1, BH.now()
                say(p, "A mordida queima diferente. Isso nao e o que eu conheco.")
                BH.Bus.emit("hostInfectionStarted", p)
            end
        end
    end
end)

Events.EveryTenMinutes.Add(function()
    if isClient() or not BH.opt("HostInfectionEnabled", true) then return end
    local total = BH.opt("HostInfectionHours", 36)
    for _, p in ipairs(BH.players()) do
        local h = inf(p)
        if h.stage >= 1 and h.stage <= 3 then
            local frac = (BH.now() - h.since) / total
            local nextStage = h.stage + 1
            if frac >= STAGE_AT[nextStage] then
                h.stage = nextStage
                if h.stage == 2 then
                    if BH.statRaise then BH.statRaise(p, "FOOD_SICKNESS", 30) end
                    say(p, "A febre veio. Algo se mexe na ferida.")
                elseif h.stage == 3 then
                    if BH.statRaise then BH.statRaise(p, "FOOD_SICKNESS", 60) end
                    if BH.healthCap then BH.healthCap(p, 60) end
                    say(p, "Nao estou conseguindo parar de tremer.")
                else
                    if BH.healthCap then BH.healthCap(p, 0) end
                    BH.Bus.emit("hostInfectionFatal", p)
                end
            end
        end
    end
end)
