
require "ISUI/ISCollapsableWindow"
require "ISUI/ISScrollingListBox"
require "ISUI/ISRichTextPanel"

BH_JournalUI = ISCollapsableWindow:derive("BH_JournalUI")
BH_Client = BH_Client or { markers = {}, journal = {}, drawn = {} }

function BH_JournalUI:createChildren()
    ISCollapsableWindow.createChildren(self)
    local th = self:titleBarHeight()
    self.list = ISScrollingListBox:new(10, th + 10, 180, self.height - th - 20)
    self.list:initialise()
    self.list.doDrawItem = BH_JournalUI.drawItem
    self.list.onmousedown = function(_, item) self:showEntry(item) end
    self:addChild(self.list)

    self.text = ISRichTextPanel:new(200, th + 10, self.width - 210, self.height - th - 20)
    self.text:initialise()
    self.text.autosetheight = false
    self.text.clip = true
    self.text:addScrollBars()
    self:addChild(self.text)
    self:refresh()
end

function BH_JournalUI.drawItem(list, y, item, alt)
    list:drawText(item.text, 10, y + 4, 1, 1, 1, 1, UIFont.Small)
    return y + list.itemheight
end

function BH_JournalUI:refresh()
    self.list:clear()
    for _, ch in ipairs(BH.JOURNAL_CHAPTERS) do
        for id, def in pairs(BH.JOURNAL) do
            local g = BH_Client.journal[id] or 0
            if def.chapter == ch and g > 0 then self.list:addItem(def.title, { id = id, grade = g }) end
        end
    end
end

function BH_JournalUI:showEntry(item)
    local d = item
    if type(item) ~= "table" or not item.id then d = item and item.item end
    if not d then return end
    local def = BH.JOURNAL[d.id]
    local grade = BH_Client.journal[d.id] or 0
    local txt = " <H1> " .. def.title .. " <LINE> <TEXT> "
    for g = 1, grade do txt = txt .. ((BH.journalText and BH.journalText(getPlayer(), d.id, g)) or def.text[g] or "") .. " <LINE> <LINE> " end
    if grade < 3 then txt = txt .. " ??? " end
    self.text.text = txt
    self.text:paginate()
end

function BH_JournalUI.open()
    if BH_JournalUI.instance then
        BH_JournalUI.instance:setVisible(true)
        BH_JournalUI.instance:refresh()
        return
    end
    local w = BH_JournalUI:new(200, 120, 640, 420)
    w:initialise()
    w:addToUIManager()
    w:setTitle("Diario")
    BH_JournalUI.instance = w
end
