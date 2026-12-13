require "BH/Core/Util"
Events.OnServerCommand.Add(function(module, command, args)
    args = args or {}
    if module == "BH" and command == "diag" then
        for _, l in ipairs(args.lines) do print("[BH diag] " .. l) end
    end
end)
