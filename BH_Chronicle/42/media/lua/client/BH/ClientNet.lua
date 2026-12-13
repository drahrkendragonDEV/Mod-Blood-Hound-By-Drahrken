
BH_Client = BH_Client or { markers = {}, journal = {}, drawn = {} }

Events.OnGameBoot.Add(function()
    pcall(function()
        local defs = MapSymbolDefinitions.getInstance()
        defs:addTexture("BH_Area", "media/ui/BH_area.png", "Locations")
        defs:addTexture("BH_Den",  "media/ui/BH_den.png",  "Locations")
        defs:addTexture("BH_Ruin", "media/ui/BH_ruin.png", "Locations")
    end)
end)

function BH_Client.applyToMap(mapUI)
    local ok, api = pcall(function() return mapUI.mapAPI:getSymbolsAPIv2() end)
    if not ok or not api then return end
    for id, m in pairs(BH_Client.markers) do
        if BH_Client.drawn[id] ~= m.status .. (m.kind or "") then
            local tex = (m.status == "ruined") and "BH_Ruin" or ((m.kind == "area") and "BH_Area" or "BH_Den")
            pcall(function()
                local s = api:addTexture(tex, m.x, m.y)
                s:setRGBA(0.8, 0.1, 0.1, 1.0)
                s:setAnchor(0.5, 0.5)
                s:setScale(1.0)
            end)
            BH_Client.drawn[id] = m.status .. (m.kind or "")
        end
    end
end

Events.OnServerCommand.Add(function(module, command, args)
    args = args or {}
    if module ~= "BH" then return end
    local p = getPlayer()
    if command == "markers" then
        BH_Client.markers, BH_Client.drawn = args.list or {}, {}
        if ISWorldMap and ISWorldMap.instance then BH_Client.applyToMap(ISWorldMap.instance) end
    elseif command == "alert" then
        if p then
            if args.kind == "say" then pcall(function() p:Say(args.text) end)
            else pcall(function() p:setHaloNote(args.text) end) end
        end
    elseif command == "journalUpdate" then
        BH_Client.journal[args.id] = args.grade
        if p then pcall(function() p:setHaloNote("Diario atualizado") end) end
        if BH_JournalUI and BH_JournalUI.instance then BH_JournalUI.instance:refresh() end
    elseif command == "journalFull" then
        BH_Client.journal = args.entries or {}
    end
end)

Events.OnGameStart.Add(function()
    sendClientCommand("BH", "requestMarkers", {})
    sendClientCommand("BH", "requestJournal", {})
    if ISWorldMap and ISWorldMap.createChildren and not BH_Client.hooked then
        local orig = ISWorldMap.createChildren
        ISWorldMap.createChildren = function(self, ...)
            orig(self, ...)
            BH_Client.drawn = {}
            BH_Client.applyToMap(self)
        end
        BH_Client.hooked = true
    end
end)
