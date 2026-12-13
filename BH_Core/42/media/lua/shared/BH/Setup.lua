
local function setupBodyLocation()
    local group = BodyLocations.getGroup("Human")
    local loc = group:getOrCreateLocation(ItemBodyLocation.get(ResourceLocation.of("BH:Body")))
    group:moveLocationToIndex(loc, group:indexOf(ItemBodyLocation.UNDERWEAR_BOTTOM))
end

Events.OnGameBoot.Add(function()
    local ok, err = pcall(setupBodyLocation)
    if not ok then print("[BH] body location setup failed: " .. tostring(err)) end
end)
