Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    for _, entry in ipairs(items) do
        local item = instanceof(entry, "InventoryItem") and entry or (entry.items and entry.items[1])
        if item and item:getType() == "BHOrgan" then
            context:addOption("Entregar ao contato militar", nil, function()
                sendClientCommand("BH", "deliverOrgans", {})
            end)
            return
        end
    end
end)
