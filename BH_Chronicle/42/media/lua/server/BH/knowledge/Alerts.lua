
require "BH/knowledge/Vision"

function BH.markDen(den, status)
    BH.data().markers[den.id] = { x = den.x, y = den.y, type = den.type, tier = den.tier, status = status or "active" }
end

function BH.ruinDen(id)
    local m = BH.data().markers[id]
    if m then m.status = "ruined" end
end

function BH.syncMarkers(player)
    local targets = player and { player } or BH.players()
    for _, p in ipairs(targets) do
        local radius, detail = BH.visionFor(p)
        local out = {}
        if radius > 0 then
            for id, m in pairs(BH.data().markers) do
                if BH.dist(p:getX(), p:getY(), m.x, m.y) <= radius then
                    local e = { status = m.status }
                    if detail == 0 then
                        e.x, e.y, e.kind = math.floor(m.x / 100) * 100 + 50, math.floor(m.y / 100) * 100 + 50, "area"
                    else
                        e.x, e.y, e.kind = m.x, m.y, m.type
                        if detail >= 2 then e.tier = m.tier end
                    end
                    out[id] = e
                end
            end
        end
        sendServerCommand(p, "BH", "markers", { list = out })
    end
end

function BH.alert(kind, text, x, y)
    sendServerCommand("BH", "alert", { kind = kind, text = text, x = x, y = y })
end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module == "BH" and command == "requestMarkers" then BH.syncMarkers(player) end
end)

Events.EveryHours.Add(function()
    if isClient() then return end
    local minStage = BH.opt("MarkerStage", 5)
    for _, c in pairs(BH.data().campaigns) do
        if c.stage >= minStage then
            for _, den in pairs(BH.data().dens) do
                if den.campaign == c.id and not BH.data().markers[den.id] then BH.markDen(den, "active") end
            end
        end
    end
end)

Events.EveryTenMinutes.Add(function()
    if not isClient() then BH.syncMarkers() end
end)
