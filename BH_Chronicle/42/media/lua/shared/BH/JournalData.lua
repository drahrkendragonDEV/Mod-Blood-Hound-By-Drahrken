
BH = BH or {}

-- Textos de exemplo (escreva os seus). Cada entrada tem ate 3 graus de revelacao.
BH.JOURNAL = {
    hunter_basic = { chapter = "creatures", title = "Cacadores", text = {
        [1] = "Algo corre em bando perto dos mortos. Nao e um zumbi.",
        [2] = "Atacam em grupo e avisam antes. Recuam quando perdem muitos.",
        [3] = "Defendem o territorio da toca. A provocacao sobe a cada golpe.",
    } },
    den_types = { chapter = "dens", title = "Tipos de toca", text = {
        [1] = "Ha marcas de lugares onde eles se reunem.",
        [2] = "As tocas parecem ter funcoes diferentes.",
        [3] = "Incubadora, guardioes, batedores, armazem e vingativos formam uma rede.",
    } },
    rage_intro = { chapter = "rage", title = "Sede de sangue", text = {
        [1] = "O cheiro de sangue ja nao me incomoda como antes.",
        [2] = "Quanto mais mato, mais eles me notam.",
        [3] = "O Blood-Rage da poder, mas marca o cacador para a colonia.",
    } },
    bait_trap = { chapter = "recipes", title = "Armadilha de isca", text = {
        [1] = "Ha anotacoes sobre usar restos como chamariz.",
        [2] = "Orgao de BH e uma substancia toxica parecem ser a base.",
        [3] = "Com receita e Anti-Sanguineo suficiente, a isca mata sem combate.",
    } },
    queens = { chapter = "queens", title = "Rainhas", text = {
        [1] = "Algo grande fica parado no fundo das tocas.",
        [2] = "Ha rainhas de tamanhos diferentes, e crescem com a toca.",
        [3] = "Uma rainha migra para fundar outra rede. Impedi-la custa caro.",
    } },
    blood_hunter = { chapter = "queens", title = "O Alfa", text = {
        [1] = "Rumores de uma criatura que nunca morre de vez.",
        [2] = "Ele volta quando uma rainha se sacrifica.",
        [3] = "Interromper o ritual adia o retorno. Destruir a rede o impede.",
    } },
    guide_map = { chapter = "guide", title = "Marcadores do mapa", text = {
        [1] = "O mapa mostra areas suspeitas.",
        [2] = "Quanto mais Blood-Rage ou Anti-Sanguineo, mais detalhe eu vejo.",
        [3] = "Ruinas ficam marcadas depois de destruidas.",
    } },
}

BH.JOURNAL_CHAPTERS = { "creatures", "dens", "rage", "anti", "recipes", "queens", "signs", "guide" }

-- Documentos: tipo do item -> efeito ao ler (leitura unica por jogador)
BH.DOCS = {
    DocMilitaryGuide = { briefing = true },
    DocLabNotes   = { xp = 40, entry = "den_types", grade = 3 },
    DocFieldReport = { xp = 30, entry = "hunter_basic", grade = 3 },
    DocTrapManual = { xp = 60, entry = "bait_trap", grade = 3, recipe = "BHCraftBaitTrap", rage = 5 },
    DocQueenDossier = { xp = 50, entry = "queens", grade = 3 },
}


BH.JOURNAL.toxin = { chapter = "signs", title = "Toxina", text = {
    [1] = "A pele arde onde eles tocam. Nao e a mesma doenca dos mortos.",
    [2] = "A toxina se acumula e enfraquece. Passa com o tempo.",
    [3] = "Um antidoto feito de orgao de BH reduz a toxina. Nao e a infeccao Knox.",
} }
BH.JOURNAL.scent = { chapter = "signs", title = "Cheiro de sangue", text = {
    [1] = "Eles parecem me achar mais rapido depois de uma luta.",
    [2] = "Chuva e tempo limpam o cheiro. Matar mais o reforca.",
    [3] = "O cheiro amplia o raio em que sou notado e aumenta a marca.",
} }
BH.JOURNAL.carrion = { chapter = "dens", title = "Carnica", text = {
    [1] = "Ouvi um ruido surdo vindo de uma toca, como um chamado.",
    [2] = "Tocas bem alimentadas atraem os mortos de longe.",
    [3] = "O ruido de carnica e subproduto do excesso de biomassa.",
} }
BH.JOURNAL.decoy = { chapter = "creatures", title = "Iscas", text = {
    [1] = "Uma criatura correu, em vez de atacar. Estava me levando a algum lugar.",
    [2] = "Iscas atraem o cacador para perto da toca.",
    [3] = "Nao seguir a isca ate o anel interno evita a emboscada.",
} }
BH.DOCS.DocAntidoteNotes = { xp = 40, entry = "toxin", grade = 3, recipe = "BHCraftAntidote" }
BH.DOCS.DocScentNotes = { xp = 25, entry = "scent", grade = 3 }
