require "BH/Survivor/Camo"

function BH.senseBoost(p)
    local c = BH.camo(p)
    if c.mut < 8 then return 0, 0 end
    local detail = 0
    if c.mut >= 25 then detail = 1 end
    if c.mut >= 60 then detail = 2 end
    return 40 + c.mut * 3, detail
end

local function compass(dx, dy)
    local a = math.deg(math.atan2(dy, dx))
    local names = { "Leste", "Sul", "Oeste", "Norte" }
    local idx = math.floor(((a + 45) % 360) / 90) + 1
    return names[idx]
end

Events.EveryTenMinutes.Add(function()
    if isClient() then return end
    local now = BH.now()
    for _, p in ipairs(BH.players()) do
        local c = BH.camo(p)
        if c.mut >= 8 then
            BH.setFlag(p, "mutSensed")
            local md = p:getModData()
            if now >= (md.BHSenseCd or 0) then
                local radius = 40 + c.mut * 3
                local den = BH.nearestDen(p:getX(), p:getY(), radius)
                if den then
                    md.BHSenseCd = now + 6
                    local dir = compass(den.x - p:getX(), den.y - p:getY())
                    sendServerCommand(p, "BH", "alert", { kind = "say", text = "Um calor vem do " .. dir .. "." })
                end
            end
            if c.mut >= 15 and now >= (md.BHSenseOdorCd or 0) then
                local best, bd = nil, 40 + c.mut * 3
                for _, cl in ipairs(BH.odorClusters or {}) do
                    local d = BH.dist(p:getX(), p:getY(), cl.x, cl.y)
                    if d < bd then best, bd = cl, d end
                end
                if best then
                    md.BHSenseOdorCd = now + 6
                    local dir = compass(best.x - p:getX(), best.y - p:getY())
                    local what = (best.burnedW > 0) and "carne queimada" or "carne podre"
                    sendServerCommand(p, "BH", "alert", { kind = "say", text = "Cheiro de " .. what .. " do " .. dir .. "." })
                end
            end
        end
    end
end)
