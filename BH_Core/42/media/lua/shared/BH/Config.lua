
BH = BH or {}
BH.VERSION = "0.6"

BH.CASTES = {
    queen     = { outfit = "BH_Queen" },
    pup       = { outfit = "BH_Pup" },
    hunter    = { outfit = "BH_Hunter" },
    collector = { outfit = "BH_Collector" },
    scout     = { outfit = "BH_Scout" },
    decoy     = { outfit = "BH_Decoy" },
    alpha     = { outfit = "BH_BloodHunter" },
}

BH.QUEEN_FORMS = {
    standard = { outfit = "BH_Queen",       maxTier = 2, healthMult = 1.0 },
    medium   = { outfit = "BH_QueenMedium", maxTier = 3, healthMult = 3.0 },
    large    = { outfit = "BH_QueenLarge",  maxTier = 5, healthMult = 8.0 },
    nomad    = { outfit = "BH_QueenNomad",  maxTier = 4, healthMult = 25.0 },
}

BH.OUTFIT_TO_CASTE = {}
for caste, c in pairs(BH.CASTES) do BH.OUTFIT_TO_CASTE[c.outfit] = caste end

-- variantes maiores do cacador (tamanho 1 a 4): o mesmo caste, outfit proprio, mais vida e dano em area
BH.SIZE_OF_OUTFIT = {}
for s = 1, 4 do
    BH.OUTFIT_TO_CASTE["BH_Hunter_L" .. s] = "hunter"
    BH.SIZE_OF_OUTFIT["BH_Hunter_L" .. s] = s
end
function BH.sizedOutfit(caste, size)
    local c = BH.CASTES[caste]
    if c and size and size > 0 and caste == "hunter" then return c.outfit .. "_L" .. size end
    return c and c.outfit
end
for _, f in pairs(BH.QUEEN_FORMS) do BH.OUTFIT_TO_CASTE[f.outfit] = "queen" end

BH.DEN_TYPES = { "incubator", "guardian", "scout", "storage", "vengeful" }
BH.TIER_BIOMASS = { 0, 60, 180, 450, 1000 }
BH.TIER_RINGS = {
    { outer = 45, mid = 25, inner = 10 },
    { outer = 55, mid = 30, inner = 12 },
    { outer = 65, mid = 35, inner = 14 },
    { outer = 75, mid = 40, inner = 16 },
    { outer = 90, mid = 50, inner = 20 },
}
BH.BIOMASS_VALUE = { zombie = 5, animal = 8, player = 40 }
BH.CELL_SIZE = 300

BH.WOLFLIKE = {
    detect = 10, warnChance = 0.4, warnMs = 2000, windupMs = 500,
    recoverMin = 1000, recoverMax = 1700, leash = 30,
    packJoinRadius = 24, fleeRatio = 0.5,
}
BH.PROV = { wary = 20, hostile = 50, active = 80 }
BH.STAGE_RAGE_CAP = { 2, 3, 4, 5, 6, 7, 8, 10, 10 }
BH.SUPPORT_DENS = { "guardian", "scout", "storage", "vengeful" }

function BH.opt(name, default)
    if BH.override and BH.override[name] ~= nil then return BH.override[name] end
    local o = SandboxVars and SandboxVars.BH
    if o and o[name] ~= nil then return o[name] end
    return default
end

function BH.now() return getGameTime():getWorldAgeHours() end

function BH.regionKey(x, y)
    return math.floor(x / BH.CELL_SIZE) .. "," .. math.floor(y / BH.CELL_SIZE)
end

function BH.dist(x1, y1, x2, y2)
    local dx, dy = x1 - x2, y1 - y2
    return math.sqrt(dx * dx + dy * dy)
end

function BH.players()
    local list = {}
    if isServer() or isClient() then
        local arr = getOnlinePlayers()
        for i = 0, arr:size() - 1 do list[#list + 1] = arr:get(i) end
    else
        local p = getPlayer()
        if p then list[1] = p end
    end
    return list
end
