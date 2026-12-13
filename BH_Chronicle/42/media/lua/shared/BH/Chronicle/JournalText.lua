require "BH/Core/Util"
require "BH/JournalData"
if not BH.registerModule("chronicle", 1, "1.11") then return end

BH.JournalText = BH.JournalText or {}
function BH.addJournalTextProvider(fn) table.insert(BH.JournalText, fn) end

function BH.journalText(p, id, grade)
    local e = BH.JOURNAL[id]
    if not e then return "" end
    for _, provider in ipairs(BH.JournalText) do
        local ok, text = pcall(provider, p, id, grade, e)
        if ok and text then return text end
    end
    return (e.text and e.text[grade]) or ""
end
