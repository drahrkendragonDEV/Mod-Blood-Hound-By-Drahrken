require "BH/Chronicle/DialogueData"

BH.Dialogue = BH.Dialogue or {}
local active = setmetatable({}, { __mode = "k" })

function BH.Dialogue.start(p, id)
    local d = BH.DIALOGUES[id]
    if not d or active[p] then return false end
    active[p] = { id = id, node = d.start, denied = 0, tags = {} }
    sendServerCommand(p, "BH", "dialogue", { id = id, node = d.start })
    return true
end

function BH.Dialogue.isActive(p, id)
    local a = active[p]
    return a ~= nil and (id == nil or a.id == id)
end

function BH.Dialogue.abort(p)
    local a = active[p]
    if not a then return end
    active[p] = nil
    sendServerCommand(p, "BH", "dialogueClose", { id = a.id })
    BH.Bus.emit("dialogueEnded", p, a.id, "aborted", { denied = a.denied, tags = a.tags })
end

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "dialogChoice" then return end
    if not BH.rateLimit(player, "dialog", 0.3) then return end
    local a = active[player]
    if not a then return end
    local node = BH.DIALOGUES[a.id].nodes[a.node]
    local ch = node and node.choices and node.choices[tonumber(args.choice)]
    if not ch then return end
    if ch.deny then a.denied = a.denied + 1 end
    if ch.tag then a.tags[#a.tags + 1] = ch.tag end
    a.node = ch.next
    local nxt = BH.DIALOGUES[a.id].nodes[a.node]
    sendServerCommand(player, "BH", "dialogue", { id = a.id, node = a.node })
    if nxt and nxt.finish then
        active[player] = nil
        BH.Bus.emit("dialogueEnded", player, a.id, nxt.result or "done", { denied = a.denied, tags = a.tags })
    end
end)
