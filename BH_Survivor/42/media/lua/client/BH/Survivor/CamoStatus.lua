require "ISUI/ISPanel"

BH_CamoState = BH_CamoState or nil

BH_CamoStatusUI = ISPanel:derive("BH_CamoStatusUI")

function BH_CamoStatusUI:prerender()
    local s = BH_CamoState
    self:setVisible(self.forceShow == true or (s ~= nil and s.phase ~= "none"))
    ISPanel.prerender(self)
end

function BH_CamoStatusUI:render()
    local s = BH_CamoState
    if not s then return end
    local f = UIFont.Small
    local y = 6
    local function line(text, r, g, b)
        self:drawText(text, 8, y, r or 1, g or 1, b or 1, 1, f)
        y = y + 16
    end
    line("Camuflagem Sanguinea (nivel " .. s.level .. ")")
    local ratio = s.tol > 0 and s.used / s.tol or 0
    local r, g, b = 1, 1, 1
    if ratio >= 1 then r, g, b = 1, 0.3, 0.3 elseif ratio >= 0.75 then r, g, b = 1, 0.8, 0.3 end
    line(string.format("Doses hoje: %.1f / %d", s.used, s.tol), r, g, b)
    line("Resistencia: " .. s.resist .. "%")
    line("Mutacao: " .. s.mut .. " (limite " .. s.mutCap .. ")")
    line("Sangue no corpo: " .. (s.cover or 0) .. "%")
    line("Indiferenca: coletor " .. (s.indC or 0) .. "% / cacador " .. (s.indH or 0) .. "%")
    local label = ({ none = "inativa", reject = "rejeicao", adapt = "camuflado", first = "primeira exposicao" })[s.phase] or s.phase
    line("Estado: " .. label)
    if s.phase ~= "none" then line(string.format("Tempo restante: %d min", math.floor(s.remain * 60))) end
    if s.phase == "reject" and s.peak > 0 then line("Pico de enjoo: " .. s.peak .. "%") end
    if s.stage and s.stage > 0 and s.phase == "reject" then
        local names = { "OVERDOSE LEVE", "OVERDOSE GRAVE", "OVERDOSE CRITICA" }
        line(names[s.stage], 1, 0.2, 0.2)
    end
end

function BH_CamoStatusUI.ensure()
    if BH_CamoStatusUI.instance then return BH_CamoStatusUI.instance end
    local ui = BH_CamoStatusUI:new(20, 200, 250, 180)
    ui.backgroundColor = { r = 0, g = 0, b = 0, a = 0.55 }
    ui:initialise()
    ui:addToUIManager()
    ui.forceShow = false
    BH_CamoStatusUI.instance = ui
    return ui
end

function BH_CamoStatusUI.toggle()
    local ui = BH_CamoStatusUI.ensure()
    ui.forceShow = not ui.forceShow
    sendClientCommand("BH", "camoStatusReq", {})
end

Events.OnServerCommand.Add(function(module, command, args)
    args = args or {}
    if module == "BH" and command == "camoStatus" then
        BH_CamoState = args
        BH_CamoStatusUI.ensure()
    end
end)

Events.OnGameStart.Add(function()
    BH_CamoStatusUI.ensure()
    sendClientCommand("BH", "camoStatusReq", {})
end)
