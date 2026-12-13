
require "BH/knowledge/AntiBlood"

local OUTFITS = { "ArmyCamoGreen", "ArmyCamoDesert" }

local function scopeKey(p)
    local s = BH.opt("OnboardScope", 2)
    if s == 3 then return "server" end
    if s == 2 then return BH.groupKey(p) end
    return "pl:" .. (p:getUsername() or "sp")
end

local function ob(p)
    local d = BH.data()
    d.onboard = d.onboard or {}
    local k = scopeKey(p)
    d.onboard[k] = d.onboard[k] or { spawned = false, briefed = false, spawnedAt = 0 }
    return d.onboard[k], k
end

function BH.briefed(p) return ob(p).briefed == true end

local function findSpot(p)
    for _ = 1, 40 do
        local a = ZombRand(360) * math.pi / 180
        local dist = 30 + ZombRand(60)
        local x, y = math.floor(p:getX() + math.cos(a) * dist), math.floor(p:getY() + math.sin(a) * dist)
        local sq = getCell():getGridSquare(x, y, 0)
        if sq and sq:isOutside() and sq:isFree(false) then return x, y end
    end
end

local function spawnCourier(p)
    local x, y = findSpot(p)
    if not x then return false end
    local ok, zed = pcall(function() return VirtualZombieManager.instance:createRealZombieNow(x + 0.5, y + 0.5, 0) end)
    if not ok or not zed then return false end
    pcall(function() zed:dressInPersistentOutfit(OUTFITS[ZombRand(#OUTFITS) + 1]) end)
    local o, k = ob(p)
    zed:getModData().BHCourier = k
    pcall(function() zed:getInventory():AddItem("BH.DocMilitaryGuide") end)
    pcall(function() zed:getInventory():AddItem("BH.BHTincture") end)
    o.spawned, o.spawnedAt = true, BH.now()
    return true
end

local function dropFallback(p)
    local o = ob(p)
    local sq = getCell():getGridSquare(math.floor(p:getX()) + 3, math.floor(p:getY()) + 3, 0)
    if sq then
        pcall(function() sq:AddWorldInventoryItem("BH.DocMilitaryGuide", 0.5, 0.5, 0) end)
        o.fallbackDone = true
    end
end

function BH.readMilitaryGuide(player)
    local o = ob(player)
    o.briefed = true
    if BH.setFlag then BH.setFlag(player, "briefed") end
end

local function applyBriefing(p)
    local pm = p:getModData()
    if pm.BHApplied then return end
    pm.BHApplied = true
    pcall(function() p:learnRecipe("BHCraftJournal") end)
    pcall(function() p:learnRecipe("BHCraftAmpouleT1") end)
    BH.unlockEntry(p, "hunter_basic", 1)
    BH.unlockEntry(p, "den_types", 1)
    BH.unlockEntry(p, "rage_intro", 1)
    BH.unlockEntry(p, "bait_trap", 1)
    BH.unlockEntry(p, "guide_map", 1)
    sendServerCommand(p, "BH", "alert", { kind = "say", text = "Isto explica o que vi la fora." })
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    for _, p in ipairs(BH.players()) do
        local o = ob(p)
        if o.briefed then
            applyBriefing(p)
        elseif not o.spawned then
            spawnCourier(p)
        elseif not o.fallbackDone and (BH.now() - o.spawnedAt) / 24 >= BH.opt("OnboardFallbackDays", 3) then
            dropFallback(p)
        end
    end
end)

Events.OnZombieDead.Add(function(zed)
    if isClient() then return end
    if not zed:getModData().BHCourier then return end
    for _, pl in ipairs(BH.players()) do
        if BH.dist(pl:getX(), pl:getY(), zed:getX(), zed:getY()) < 80 and BH.sceneMarkCorpse then
            BH.sceneMarkCorpse(pl, zed:getX(), zed:getY(), zed:getZ())
        end
    end
    local inv = zed:getInventory()
    local has = false
    pcall(function() has = inv:containsType("DocMilitaryGuide") end)
    if not has then pcall(function() inv:AddItem("BH.DocMilitaryGuide") end) end
end)
