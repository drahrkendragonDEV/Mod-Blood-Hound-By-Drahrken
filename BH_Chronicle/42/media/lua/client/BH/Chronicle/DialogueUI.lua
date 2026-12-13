require "ISUI/ISCollapsableWindow"
require "ISUI/ISButton"
require "ISUI/ISRichTextPanel"
require "BH/Chronicle/DialogueData"

BH_DialogueUI = ISCollapsableWindow:derive("BH_DialogueUI")

function BH_DialogueUI:createChildren()
    ISCollapsableWindow.createChildren(self)
    local th = self:titleBarHeight()
    self.text = ISRichTextPanel:new(150, th + 10, self.width - 300, 120)
    self.text:initialise()
    self:addChild(self.text)
    self.buttons = {}
    self.speaker = "Oficial"
end

function BH_DialogueUI:render()
    ISCollapsableWindow.render(self)
    local th = self:titleBarHeight()
    self:drawRect(10, th + 10, 120, 140, 0.8, 0.1, 0.1, 0.1)
    self:drawRect(self.width - 130, th + 10, 120, 140, 0.8, 0.1, 0.1, 0.1)
    self:drawTextCentre(self.speaker, 70, th + 155, 1, 1, 1, 1, UIFont.Small)
    self:drawTextCentre(getPlayer():getDescriptor():getForename(), self.width - 70, th + 155, 1, 1, 1, 1, UIFont.Small)
end

function BH_DialogueUI:showNode(dialogueId, nodeId)
    local d = BH.DIALOGUES[dialogueId]
    local node = d and d.nodes[nodeId]
    if not node then return end
    self.speaker = d.speaker or "?"
    self.text.text = " <TEXT> " .. node.text
    self.text:paginate()
    for _, b in ipairs(self.buttons) do self:removeChild(b) end
    self.buttons = {}
    local y = self:titleBarHeight() + 170
    local function add(label, fn)
        local b = ISButton:new(150, y, self.width - 300, 24, label, self, fn)
        b:initialise()
        self:addChild(b)
        self.buttons[#self.buttons + 1] = b
        y = y + 28
    end
    for i, ch in ipairs(node.choices or {}) do
        add(ch.text, function() sendClientCommand("BH", "dialogChoice", { choice = i }) end)
    end
    if node.finish then add("Continuar", function() self:close() end) end
end

local ui
Events.OnServerCommand.Add(function(module, command, args)
    args = args or {}
    if module ~= "BH" then return end
    if command == "dialogue" then
        if not ui or not ui:isVisible() then
            ui = BH_DialogueUI:new(getCore():getScreenWidth() / 2 - 300, 120, 600, 400)
            ui:initialise()
            ui:addToUIManager()
        end
        ui:showNode(args.id, args.node)
    elseif command == "dialogueClose" then
        if ui then ui:close() end
    end
end)
