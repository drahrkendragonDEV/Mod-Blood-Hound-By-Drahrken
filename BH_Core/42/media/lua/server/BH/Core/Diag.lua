require "BH/Core/Util"

local function lines_for(player)
    local lines = { "API " .. BH.API_VERSION }
    for id, v in pairs(BH.modules) do lines[#lines + 1] = id .. " v" .. v end
    for _, e in ipairs(BH.errors) do lines[#lines + 1] = "ERRO " .. e end
    for _, p in ipairs(BH.players()) do
        local name = p:getUsername() or "sp"
        if BH.camoStatus then
            local s = BH.camoStatus(p)
            lines[#lines + 1] = string.format("%s camo n%d doses %.1f/%d resist %d%% mut %d/%d fase %s estagio %d",
                name, s.level, s.used, s.tol, s.resist, s.mut, s.mutCap, s.phase, s.stage)
        end
        if BH.dossier then
            local d = BH.dossier(p)
            lines[#lines + 1] = string.format("%s dossie doc %d skill %d kills %d base %d grupo %d",
                name, d.doc, d.skill, d.kills, d.base, d.group)
        end
        if BH.nemesis then
            local n = BH.nemesis(p)
            lines[#lines + 1] = string.format("%s oficial orcamento %.2f hostil %s", name, n.budget, tostring(n.hostile))
        end
    end
    lines[#lines + 1] = "pilhas de odor: " .. #(BH.odorClusters or {})
    return lines
end

Events.OnClientCommand.Add(function(module, command, player)
    if module ~= "BH" or (command ~= "diag" and command ~= "bhState") then return end
    if not BH.isAdmin(player) then return end
    if not BH.rateLimit(player, "diag", 2) then return end
    sendServerCommand(player, "BH", "diag", { lines = lines_for(player) })
end)
