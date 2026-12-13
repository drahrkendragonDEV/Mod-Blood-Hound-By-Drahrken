BH = BH or {}
BH.API_VERSION = 1
BH.modules = BH.modules or {}
BH.Registry = BH.Registry or { castes = {}, denTypes = {}, journal = {}, docs = {} }
BH.CASTES = BH.CASTES or {}
BH.OUTFIT_TO_CASTE = BH.OUTFIT_TO_CASTE or {}
BH.JOURNAL = BH.JOURNAL or {}
BH.DOCS = BH.DOCS or {}
BH.errors = BH.errors or {}
BH.override = BH.override or {}

function BH.log(...)
    if BH.opt and BH.opt("DebugLog", false) then print("[BH]", ...) end
end

function BH.registerModule(id, apiMin, version)
    if apiMin > BH.API_VERSION then
        print("[BH] modulo " .. id .. " exige API " .. apiMin .. ", atual " .. BH.API_VERSION)
        return false
    end
    BH.modules[id] = version or "0"
    return true
end
function BH.has(id) return BH.modules[id] ~= nil end

local handlers = {}
local errCount = {}
BH.Bus = {}

function BH.Bus.on(event, fn, priority)
    handlers[event] = handlers[event] or {}
    table.insert(handlers[event], { fn = fn, p = priority or 0 })
    table.sort(handlers[event], function(a, b) return a.p > b.p end)
    return fn
end

function BH.Bus.off(event, fn)
    local list = handlers[event]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i].fn == fn then table.remove(list, i) end
    end
end

function BH.Bus.once(event, fn, priority)
    local wrapper
    wrapper = function(...)
        BH.Bus.off(event, wrapper)
        return fn(...)
    end
    return BH.Bus.on(event, wrapper, priority)
end

function BH.Bus.emit(event, ...)
    local list = handlers[event]
    if not list then return end
    local copy = {}
    for i, h in ipairs(list) do copy[i] = h end
    for _, h in ipairs(copy) do
        local ok, err = pcall(h.fn, ...)
        if not ok then
            local key = event .. ": " .. tostring(err)
            errCount[key] = (errCount[key] or 0) + 1
            if errCount[key] <= 3 then print("[BH] erro em '" .. event .. "': " .. tostring(err)) end
            BH.errors[#BH.errors + 1] = key .. " (x" .. errCount[key] .. ")"
            if #BH.errors > 20 then table.remove(BH.errors, 1) end
        end
    end
end

function BH.register(kind, id, def)
    BH.Registry[kind][id] = def
    if kind == "castes" then
        BH.CASTES[id] = def
        if def.outfit then BH.OUTFIT_TO_CASTE[def.outfit] = id end
    elseif kind == "journal" then BH.JOURNAL[id] = def
    elseif kind == "docs" then BH.DOCS[id] = def end
end
