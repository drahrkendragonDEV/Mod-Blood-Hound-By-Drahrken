
require "BH/knowledge/Journal"

function BH.antiLevel(p)
    local ok, lvl = pcall(function() return p:getPerkLevel(Perks.BH_AntiBlood) end)
    return ok and lvl or 0
end

function BH.visionFor(player)
    if BH.briefed and not BH.briefed(player) then return 0, 0 end
    local pd = BH.playerData(player)
    local ab = BH.antiLevel(player)
    local radius = 60 + pd.level * 90 + ab * 20
    local detail = 0
    if pd.level >= 3 or ab >= 3 then detail = 1 end
    if pd.level >= 6 or ab >= 6 then detail = 2 end
    if BH.senseBoost then
        local r2, d2 = BH.senseBoost(player)
        if r2 and r2 > radius then radius = r2 end
        if d2 and d2 > detail then detail = d2 end
    end
    return radius, detail
end

local lines = {
    [0] = { "Tem algo errado com o cheiro daqui.", "Esse silencio nao e natural." },
    [3] = { "Sinto que estou sendo observado pela terra.", "Da para sentir de onde vem o sangue." },
    [6] = { "Eles me chamam. Eu sei onde estao.", "O ar aqui pesa como carne podre." },
}

local function pickLine(level)
    local key = 0
    for k in pairs(lines) do if level >= k and k >= key then key = k end end
    local pool = lines[key]
    return pool[ZombRand(#pool) + 1]
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    local now = BH.now()
    for _, p in ipairs(BH.players()) do
        if not BH.briefed or BH.briefed(p) then
            local md = p:getModData()
            md.BHSeen = md.BHSeen or {}
            md.BHSayCd = md.BHSayCd or 0
            if now >= md.BHSayCd then
                local radius = BH.visionFor(p)
                local lvl = BH.playerData(p).level
                for id, m in pairs(BH.data().markers) do
                    if not md.BHSeen[id] and BH.dist(p:getX(), p:getY(), m.x, m.y) <= radius then
                        md.BHSeen[id] = true
                        md.BHSayCd = now + 2
                        sendServerCommand(p, "BH", "alert", { kind = "say", text = pickLine(lvl) })
                        break
                    end
                end
            end
        end
    end
end)
