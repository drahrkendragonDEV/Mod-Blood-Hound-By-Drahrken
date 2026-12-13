require "BH/Military/Dossier"
require "BH/Chronicle/Dialogue"

local ACTIONS = {
    { id = "watch",    cost = 1, score = function(d) return 20 end },
    { id = "signal",   cost = 1, score = function(d) return d.doc * 0.6 + d.skill * 0.3 end },
    { id = "recon",    cost = 2, score = function(d) return d.base * 0.8 + d.group * 0.4 end },
    { id = "offer",    cost = 2, score = function(d) return d.skill * 0.7 + d.kills * 0.4 end },
    { id = "blockade", cost = 3, score = function(d) return d.kills * 0.7 + d.base * 0.5 end },
    { id = "raid",     cost = 4, score = function(d) return d.base * 1.0 + d.group * 0.4 end },
    { id = "seize",    cost = 4, score = function(d) return d.doc * 0.5 + d.skill * 0.5 end },
}
local HOSTILE = { blockade = true, raid = true, seize = true }

local MSG = {
    signal = {
        "Interferencia no radio. Uma voz seca conta: dois, tres, quatro. Depois silencio.",
        "Alguem pichou um X vermelho na parede mais proxima. A tinta ainda esta fresca.",
    },
    recon = {
        "Passos que nao sao de mortos. Algo se moveu entre as arvores e sumiu.",
        "Um brilho de lente numa janela distante.",
    },
    blockade = {
        "Cones e arame bloqueiam a estrada ao norte. Alguem quer que eu fique aqui.",
        "A rota conhecida esta fechada por um veiculo militar abandonado de proposito.",
    },
    raid = {
        "A voz do radio muda de tom: e uma ordem, nao um aviso. Eles estao a caminho.",
    },
    seize = {
        "Uma voz calma lista meus itens um a um. Eles sabem o que carrego.",
    },
}

local function radio(p, text)
    sendServerCommand(p, "BH", "alert", { kind = "radio", text = text })
end
local function pick(list) return list[ZombRand(#list) + 1] end

BH.NPC = BH.NPC or {}
function BH.NPC.spawnSquad(p, kind)
    local list = MSG[kind]
    if list then radio(p, pick(list)) end
end

local EFFECTS = {
    watch  = function(p, n) n.watchUntil = math.max(n.watchUntil or 0, BH.now() + 6) end,
    signal = function(p, n) n.watchUntil = math.max(n.watchUntil or 0, BH.now() + 3) end,
    recon  = function(p, n) n.watchUntil = math.max(n.watchUntil or 0, BH.now() + 12) end,
    offer  = function(p, n)
        if BH.opt("OfficerOfferEnabled", true) and n.accepted == nil and not BH.Dialogue.isActive(p) then
            BH.Dialogue.start(p, "offer1")
        end
    end,
}

BH.Bus.on("dialogueEnded", function(p, id, result, info)
    if id ~= "offer1" then return end
    local n = BH.nemesis(p)
    if result == "accepted" then
        n.accepted = true
        n.contractDone = false
        n.contractUntil = BH.now() + BH.opt("OfficerContractHours", 72)
        n.contractNeed = BH.opt("OfficerContractOrgans", 5)
        pcall(function()
            local inv = p:getInventory()
            inv:AddItem("BH.BHAntidote")
            inv:AddItem("BH.BHAntidote")
        end)
        local d = BH.dossier(p)
        d.doc = math.max(0, d.doc - 10)
        BH.setFlag(p, "offerAccepted")
    elseif result == "refused" then
        n.accepted = false
        BH.learn(p, "group", 10)
        BH.setFlag(p, "offerRefused")
    end
end)

Events.OnClientCommand.Add(function(module, command, player, args)
    args = args or {}
    if module ~= "BH" or command ~= "deliverOrgans" then return end
    if not BH.rateLimit(player, "deliver", 2) then return end
    local n = BH.nemesis(player)
    if not n.accepted or n.contractDone or BH.now() > (n.contractUntil or 0) then return end
    local inv = player:getInventory()
    local taken = {}
    for _ = 1, n.contractNeed or 5 do
        local it = inv:FindAndReturn("BHOrgan")
        if not it then break end
        inv:Remove(it)
        taken[#taken + 1] = it
    end
    if #taken < (n.contractNeed or 5) then
        for _, it in ipairs(taken) do inv:AddItem(it) end
        radio(player, "Isso nao basta. Preciso de " .. (n.contractNeed or 5) .. " orgaos.")
        return
    end
    n.contractDone = true
    local d = BH.dossier(player)
    d.doc, d.skill = math.max(0, d.doc - 15), math.max(0, d.skill - 10)
    radio(player, "Recebido. Estamos quites, por enquanto.")
    BH.setFlag(player, "contractDone")
end)

Events.EveryHours.Add(function()
    if isClient() then return end
    local now = BH.now()
    for _, p in ipairs(BH.players()) do
        local n = BH.nemesis(p)
        n.budget = math.min(n.budget + BH.opt("OfficerBudgetPerHour", 0.25), 8)

        if n.accepted and not n.contractDone and n.contractUntil and now > n.contractUntil then
            n.accepted = false
            BH.learn(p, "group", 15)
            radio(p, "O prazo venceu. Voce escolheu.")
        end

        local protected = n.accepted and n.contractUntil and now < n.contractUntil
        local d = BH.dossier(p)
        local best, bs = nil, 0
        for _, a in ipairs(ACTIONS) do
            local s = a.score(d) * (0.8 + ZombRand(40) / 100)
            if not (protected and HOSTILE[a.id]) and a.cost <= n.budget and s > bs and (n.cool[a.id] or 0) <= now then
                best, bs = a, s
            end
        end
        if best and bs >= 25 then
            n.budget = n.budget - best.cost
            n.cool[best.id] = now + 24
            local fx = EFFECTS[best.id]
            if fx then fx(p, n) end
            BH.Bus.emit("officerAction", p, best.id)
            BH.NPC.spawnSquad(p, best.id)
        end
    end
end)
