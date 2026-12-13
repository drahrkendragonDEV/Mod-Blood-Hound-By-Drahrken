require "BH/Chronicle/JournalText"
require "BH/Chronicle/DialogueData"
require "BH/Chronicle/Dialogue"

local LINES_SEARCH = {
    "Estava aqui. Eu vi cair. Onde foi parar?",
    "Alguem passou por aqui.",
    "O malote nao some assim.",
}
local DOC_TYPE = "DocMilitaryGuide"

local function sc(p)
    local pd = BH.pdata(p)
    pd.scene = pd.scene or { state = "idle" }
    return pd.scene
end

function BH.sceneMarkCorpse(p, x, y, z)
    local s = sc(p)
    if s.state == "idle" then s.state, s.corpse = "corpse", { x = x, y = y, z = z } end
end

local function say(z, p, text)
    local ok = pcall(function() z:Say(text) end)
    if not ok then sendServerCommand(p, "BH", "alert", { kind = "npc", text = text }) end
end

local function despawn(s)
    if s.soldierRef then
        pcall(function() s.soldierRef:removeFromWorld(); s.soldierRef:removeFromSquare() end)
    end
    s.soldierRef = nil
end

local function spawnOfficer(s)
    local c = s.corpse
    local ok, z = pcall(function()
        return VirtualZombieManager.instance:createRealZombieNow(c.x + 2, c.y + 1, c.z)
    end)
    if not ok or not z then return nil end
    pcall(function() z:dressInPersistentOutfit("ArmyCamoGreen") end)
    z:getModData().BHSoldier = true
    return z
end

local function officerShoot(officer)
    local list = getCell():getZombieList()
    local best, bd = nil, 14
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z ~= officer and z:isAlive() and not z:getModData().BHSoldier then
            local ok, name = pcall(function() return z:getOutfitName() end)
            if not (ok and name and BH.OUTFIT_TO_CASTE[name]) then
                local d = BH.dist(officer:getX(), officer:getY(), z:getX(), z:getY())
                if d < bd then best, bd = z, d end
            end
        end
    end
    if not best then return end
    pcall(function() best:Kill(nil) end)
    pcall(function() getWorldSoundManager():addSound(nil, officer:getX(), officer:getY(), officer:getZ(), 60, 60) end)
end

local function wander(officer, s)
    local md = officer:getModData()
    md.wTick = (md.wTick or 0) - 1
    if md.wTick > 0 then return end
    md.wTick = 20
    local a = ZombRand(360) * math.pi / 180
    local r = 8 + ZombRand(32)
    pcall(function() officer:pathToLocation(math.floor(s.corpse.x + math.cos(a) * r), math.floor(s.corpse.y + math.sin(a) * r), math.floor(s.corpse.z)) end)
    if ZombRand(100) < 40 then officerShoot(officer) end
end

Events.EveryOneMinute.Add(function()
    if isClient() then return end
    for _, p in ipairs(BH.players()) do
        local s = sc(p)
        if s.state == "idle" and p:getInventory():containsType(DOC_TYPE) and not (BH.briefed and BH.briefed(p)) then
            s.state, s.corpse = "taken", { x = p:getX(), y = p:getY(), z = p:getZ() }
        elseif s.state == "corpse" and p:getInventory():containsType(DOC_TYPE) then
            s.state = "taken"
        elseif s.state == "taken" then
            local d = BH.dist(p:getX(), p:getY(), s.corpse.x, s.corpse.y)
            if d >= BH.opt("SceneDistance", 30) then
                s.soldierRef = spawnOfficer(s)
                if s.soldierRef then
                    say(s.soldierRef, p, LINES_SEARCH[ZombRand(#LINES_SEARCH) + 1])
                    s.state, s.untilT = "searching", BH.now() + BH.opt("OfficerWanderHours", 0.4)
                end
            end
        elseif s.state == "searching" and s.soldierRef then
            local near = BH.dist(p:getX(), p:getY(), s.soldierRef:getX(), s.soldierRef:getY()) < 8
            if near then
                s.state = "dialogue"
                pcall(function() s.soldierRef:setTarget(nil) end)
                BH.Dialogue.start(p, "officer1")
            elseif BH.now() >= s.untilT then
                despawn(s)
                s.state = "done"
                BH.Bus.emit("sceneEnded", p, false)
            end
        elseif s.state == "dialogue" and s.soldierRef then
            if BH.dist(p:getX(), p:getY(), s.soldierRef:getX(), s.soldierRef:getY()) > 12 then
                BH.Dialogue.abort(p)
            end
        end
    end
end)

Events.OnZombieUpdate.Add(function(zed)
    if isClient() or not zed:getModData().BHSoldier then return end
    pcall(function() zed:setTarget(nil) end)
    for _, p in ipairs(BH.players()) do
        local s = sc(p)
        if s.soldierRef == zed and s.state == "searching" then wander(zed, s) end
    end
end)

Events.OnHitZombie.Add(function(zed, attacker)
    if isClient() or not zed:getModData().BHSoldier then return end
    if attacker and instanceof(attacker, "IsoPlayer") then BH.Bus.emit("officerAttacked", attacker) end
end)

BH.Bus.on("dialogueEnded", function(p, id, result, info)
    if id ~= "officer1" then return end
    local s = sc(p)
    despawn(s)
    s.state = "done"
    if result == "aborted" then
        BH.Bus.emit("sceneEnded", p, false)
    else
        s.officerKnows = true
        BH.setFlag(p, "officerKnows")
        BH.Bus.emit("sceneEnded", p, true, info.denied)
    end
end)
