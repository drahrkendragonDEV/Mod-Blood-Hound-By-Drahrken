require "ISUI/ISModalRichText"
require "BH/Survivor/CamoStatus"
require "BH/Survivor/Stage"

local USABLE = {
    BHAmpouleT1 = { label = "Beber ampola de teste", w = 1 },
    BHAmpouleT2 = { label = "Beber ampola", w = 1 },
    BHTopicalFlask = { label = "Derramar no corpo", w = 0.5 },
    BHBloodPlasma = { label = "Provar plasma (dose de teste)", w = 0.5, test = true },
    BHTincture = { label = "Provar tintura (dose de teste)", w = 0.5, test = true },
}

local function safety(p)
    local issues = {}
    local sq = p:getCurrentSquare()
    if not sq or not sq:isInARoom() then issues[#issues + 1] = "Voce esta ao ar livre." end
    local list = getCell():getZombieList()
    local n = 0
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z:isAlive() and math.abs(z:getX() - p:getX()) < 15 and math.abs(z:getY() - p:getY()) < 15 then n = n + 1 end
    end
    if n > 0 then issues[#issues + 1] = n .. " mortos por perto." end
    return issues
end

local STAGE_TEXT = {
    "OVERDOSE LEVE: enjoo ate 85%, efeito mais longo, resistencia cai e a mutacao sobe.",
    "OVERDOSE GRAVE: enjoo ate 88%, exaustao total e efeito muito longo. Sem antidoto e arriscado.",
    "OVERDOSE CRITICA: a intoxicacao passa de 90% e voce pode MORRER. So um antidoto interrompe.",
}

local function send(itemType, stage, first)
    sendClientCommand("BH", "useCamoItem", { type = itemType, force = stage, first = first })
end

local function modal(text, onYes)
    local w, h = 440, 230
    local m = ISModalRichText:new(getCore():getScreenWidth() / 2 - w / 2, getCore():getScreenHeight() / 2 - h / 2, w, h,
        text, true, nil, function(_, button)
            if button.internal == "YES" then onYes() end
        end)
    m:initialise()
    m:addToUIManager()
end

local function confirm(p, itemType)
    local info = USABLE[itemType]
    local s = BH_CamoState
    local first = s ~= nil and s.firstDone == false and not info.test
    local over = first and 0 or ((s and (s.used + info.w - s.tol)) or 0)
    local stage = BH.camoStage(over)
    local text = "A mistura derruba o corpo por horas."
    if s then text = text .. string.format(" <LINE> Doses hoje: %.1f de %d.", s.used, s.tol) end
    if first then
        text = text .. " <LINE> <LINE> PRIMEIRA EXPOSICAO: voce vai ficar a beira da morte por cerca de uma hora, se recuperar rapido e carregar enjoo e fadiga por cerca de 28 horas, sem dano. Fique em local seguro, trancado e sem ninguem por perto."
    end
    if stage > 0 then text = text .. " <LINE> <LINE> " .. STAGE_TEXT[stage] end
    if BH.opt and BH.opt("GuideLevel", 1) < 3 then
        local issues = safety(p)
        if #issues > 0 then text = text .. " <LINE> <LINE> Problemas: " .. table.concat(issues, " ") end
        text = text .. " <LINE> <LINE> Prefira um lugar fechado, barricado, com cama e agua por perto."
    end
    modal(text, function()
        if stage >= 3 then
            modal("Tem certeza? Esta dose pode matar o personagem.", function() send(itemType, stage) end)
        else
            send(itemType, stage, first)
        end
    end)
end

Events.OnFillInventoryObjectContextMenu.Add(function(playerNum, context, items)
    local p = getSpecificPlayer(playerNum)
    for _, entry in ipairs(items) do
        local item = instanceof(entry, "InventoryItem") and entry or (entry.items and entry.items[1])
        if item and USABLE[item:getType()] then
            local t = item:getType()
            context:addOption(USABLE[t].label, nil, function() confirm(p, t) end)
            context:addOption("Ver estado da camuflagem", nil, function() BH_CamoStatusUI.toggle() end)
        end
    end
end)
