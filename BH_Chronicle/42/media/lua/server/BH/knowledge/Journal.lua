
require "BH/core/Data"

local function jdata(p)
    local m = p:getModData()
    m.BHJournal = m.BHJournal or { entries = {} }
    return m.BHJournal
end

function BH.unlockEntry(player, id, grade)
    local def = BH.JOURNAL[id]
    if not def then return false end
    local j = jdata(player)
    local cur = j.entries[id] or 0
    if grade <= cur then return false end
    j.entries[id] = grade
    pcall(function() player:transmitModData() end)
    sendServerCommand(player, "BH", "journalUpdate", { id = id, grade = grade })
    return true
end

function BH.journalGrade(player, id) return jdata(player).entries[id] or 0 end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module == "BH" and command == "requestJournal" then
        sendServerCommand(player, "BH", "journalFull", { entries = jdata(player).entries })
    end
end)
