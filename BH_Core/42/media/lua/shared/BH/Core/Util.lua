require "BH/Core/Api"
require "BH/Config"

function BH.pdata(p)
    local md = p:getModData()
    md.BH2 = md.BH2 or { flags = {}, schema = 1 }
    md.BH2.flags = md.BH2.flags or {}
    return md.BH2
end

function BH.setFlag(p, k)
    local pd = BH.pdata(p)
    if pd.flags[k] then return end
    pd.flags[k] = true
    BH.Bus.emit("flagSet", p, k)
end

function BH.hasFlag(p, k) return BH.pdata(p).flags[k] == true end

function BH.moduleData(id)
    local d = ModData.getOrCreate("BH_" .. id)
    d.schema = d.schema or 1
    return d
end

function BH.call(name, ...)
    local f = BH[name]
    if f then return f(...) end
end

local rl = {}
function BH.rateLimit(player, key, seconds)
    if not getTimestampMs then return true end
    local id = "sp"
    pcall(function() id = player:getUsername() or "sp" end)
    local k = id .. ":" .. key
    local t = getTimestampMs()
    if rl[k] and t - rl[k] < seconds * 1000 then return false end
    rl[k] = t
    return true
end

function BH.validArgs(args, schema)
    if type(args) ~= "table" then return false end
    for field, kind in pairs(schema or {}) do
        local v = args[field]
        if v ~= nil and type(v) ~= kind then return false end
    end
    return true
end

function BH.isAdmin(player)
    if isMultiplayer and not isMultiplayer() then return true end
    local ok, res = pcall(function()
        for _, lvl in ipairs({ "admin", "moderator", "overseer", "gm" }) do
            if player:isAccessLevel(lvl) then return true end
        end
        return false
    end)
    if ok and res then return true end
    local ok2, lvl = pcall(function() return player:getAccessLevel() end)
    return ok2 and lvl ~= nil and string.lower(tostring(lvl)) ~= "none"
end

-- dependencias opcionais: sem o mod Cronica, desbloqueios viram no-op
BH.unlockEntry = BH.unlockEntry or function() end
