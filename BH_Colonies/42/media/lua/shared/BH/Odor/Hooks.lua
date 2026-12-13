require "BH/Core/Util"

local function notify(character)
    if isServer() then return end
    if isClient() then
        sendClientCommand("BH", "corpseHandled", {})
    elseif BH.corpseHandled and character then
        BH.corpseHandled(character)
    end
end

local function wrap(name)
    local cls = _G[name]
    if cls and cls.perform and not cls.bhWrapped then
        local orig = cls.perform
        cls.perform = function(self, ...)
            pcall(notify, self.character)
            return orig(self, ...)
        end
        cls.bhWrapped = true
    end
end

Events.OnGameStart.Add(function()
    wrap("ISGrabCorpseAction")
    wrap("ISDropCorpseAction")
end)
