require "BH/Core/Util"

BH.DIALOGUES = BH.DIALOGUES or {}

BH.DIALOGUES.officer1 = { speaker = "Oficial", start = "o1", nodes = {
    o1 = { text = "Parado. Esta area esta interditada. O que faz aqui?", choices = {
        { text = "Estou so de passagem.", next = "o2", deny = true },
        { text = "Procuro comida. Nao quero problemas.", next = "o2" },
        { text = "(Ficar em silencio)", next = "o2" },
    } },
    o2 = { text = "Passagem. Interessante. Viu alguem carregando uma pasta?", choices = {
        { text = "Nao vi nada.", next = "o3", deny = true },
        { text = "So mortos, por todo lado.", next = "o3" },
    } },
    o3 = { text = "Sabe o que e o Kentucky hoje? Um cercado onde ninguem vem nos buscar.", choices = {
        { text = "Eu so quero sobreviver.", next = "o4" },
        { text = "Entao me deixe ir.", next = "o4" },
    } },
    o4 = { text = "Pode ir. Hoje me divirto vendo voce tentar.", finish = true, result = "done" },
} }

BH.DIALOGUES.offer1 = { speaker = "Radio", start = "f1", nodes = {
    f1 = { text = "Sei que voce esta ai. Sei o que carrega e o que ja matou. Podemos conversar?", choices = {
        { text = "Estou ouvindo.", next = "f2" },
        { text = "Nao falo com voce.", next = "r1", tag = "refuse" },
    } },
    f2 = { text = "Cada especime que voce trouxer vale mais vivo que morto, mas orgaos servem. Cinco, em tres dias. Tome isto como entrada.", choices = {
        { text = "Fechado.", next = "a1", tag = "accept" },
        { text = "Procure outro.", next = "r1", tag = "refuse" },
    } },
    a1 = { text = "Bom. Cuide do que e meu.", finish = true, result = "accepted" },
    r1 = { text = "Entao seguimos como estamos.", finish = true, result = "refused" },
} }
