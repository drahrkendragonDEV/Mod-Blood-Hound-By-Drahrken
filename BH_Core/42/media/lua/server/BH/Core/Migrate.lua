require "BH/Core/Util"

BH.Migrations = BH.Migrations or {}
local done = false

function BH.migration(moduleId, toVersion, fn)
    table.insert(BH.Migrations, { m = moduleId, v = toVersion, fn = fn })
end

local function run()
    if done then return end
    done = true
    table.sort(BH.Migrations, function(a, b)
        if a.m ~= b.m then return a.m < b.m end
        return a.v < b.v
    end)
    for _, mg in ipairs(BH.Migrations) do
        local d = BH.moduleData(mg.m)
        if (d.schema or 1) < mg.v then
            local ok, err = pcall(mg.fn, d)
            if ok then
                d.schema = mg.v
                BH.log("migrado", mg.m, mg.v)
            else
                print("[BH] falha na migracao de " .. mg.m .. " para v" .. mg.v .. ": " .. tostring(err))
            end
        end
    end
end

Events.OnInitGlobalModData.Add(function() if not isClient() then run() end end)

-- World v2: remove o registro de odor antigo (por cadaver) e garante o novo
BH.migration("World", 2, function(d)
    d.odor = nil
    d.odorCand = d.odorCand or {}
end)
