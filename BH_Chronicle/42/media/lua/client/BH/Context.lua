
BH_Client = BH_Client or { markers = {}, journal = {}, drawn = {} }

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    for _, entry in ipairs(items) do
        local item = instanceof(entry, "InventoryItem") and entry or (entry.items and entry.items[1])
        if item then
            local t = item:getType()
            if t == "BHJournal" then
                context:addOption("Abrir diario", nil, function() BH_JournalUI.open() end)
            elseif BH.DOCS and BH.DOCS[t] then
                context:addOption("Ler documento", nil, function() sendClientCommand("BH", "readDoc", { type = t }) end)
            elseif t == "BHBaitTrap" then
                context:addOption("Colocar armadilha", nil, function() sendClientCommand("BH", "placeTrap", { quality = 1 }) end)
            elseif t == "BHAntidote" then
                context:addOption("Usar antidoto", nil, function() sendClientCommand("BH", "useAntidote", {}) end)
            end
        end
    end
end)
