require "BH/JournalData"

table.insert(BH.JOURNAL_CHAPTERS, "camo")
table.insert(BH.JOURNAL_CHAPTERS, "military")

BH.JOURNAL.camo_idea = { chapter = "camo", title = "Enganar o faro", text = {
    [1] = "Um documento fala em enganar o faro deles. A ideia parece ser carregar o cheiro deles em vez do meu.",
    [2] = "A formula mistura plasma de BH, vidro e metal. O autor avisa que o corpo rejeita a mistura antes de aceita-la.",
    [3] = "Rejeicao primeiro, adaptacao depois. Quem sobrevive a primeira fase passa a ser tratado como parte do bando, em parte.",
} }
BH.JOURNAL.camo_prep = { chapter = "camo", title = "Antes da primeira dose", text = {
    [1] = "Antes de qualquer coisa: um lugar fechado e barricado, cama por perto, agua e comida ao alcance.",
    [2] = "A rejeicao derruba a energia e embaralha tudo. Nao vou beber isto perto de mortos nem de uma toca.",
    [3] = "Passou. Ter bebido longe de perigo foi a unica coisa certa que fiz. Da proxima vez, levo remedio para enjoo.",
} }
BH.JOURNAL.camo_effects = { chapter = "camo", title = "O que a mistura faz", text = {
    [1] = "Febre, enjoo, pernas pesadas. Nao morro disso, mas ficar fraco no lugar errado mata.",
    [2] = "Passada a rejeicao, o cheiro humano some aos poucos e os menores deixam de me notar.",
    [3] = "Os maiores ainda desconfiam. Cacadores e guardioes exigem mais de mim.",
} }
BH.JOURNAL.camo_blood = { chapter = "camo", title = "Sangue na roupa", text = {
    [1] = "O sangue deles seca na roupa e faz diferenca: fico menos interessante para quem chega depois da luta.",
    [2] = "Quem viu o ataque nao esquece. Quem chega depois acha que sou um deles.",
    [3] = "Feridas abertas sob esse sangue pioram de um jeito estranho. Algo muda no corpo.",
} }
BH.JOURNAL.camo_mutation = { chapter = "camo", title = "O que fica no corpo", text = {
    [1] = "Meu corpo acusa o sangue deles. Nao e infeccao comum, e nao e a do Knox.",
    [2] = "Comeco a perceber onde estao as tocas: um calor no ar, uma direcao.",
    [3] = "Isso nao volta atras. Quanto mais me escondo entre eles, mais me pareco com eles.",
} }
BH.JOURNAL.officer = { chapter = "military", title = "O oficial", text = {
    [1] = "Um militar frio vasculhou a area onde peguei a pasta. Nao me viu.",
    [2] = "Depois me encontrou. Perguntou demais e falou do Kentucky como quem fala do tempo.",
    [3] = "Ele sabe que fui eu. Deixou passar por diversao. Isso me preocupa mais do que um tiro.",
} }

BH.DOCS.DocCamoFormula2 = { xp = 80, entry = "camo_effects", grade = 2, recipe = "BHCraftAmpouleT2" }
BH.DOCS.DocCamoTopical = { xp = 60, entry = "camo_blood", grade = 2, recipe = "BHCraftTopical" }

BH.JOURNAL.odor = { chapter = "signs", title = "O cheiro dos mortos", text = {
    [1] = "Quando amontoo muitos corpos num mesmo lugar, os bichos parecem sentir de longe. Corpos largados pelo chao nao chamam ninguem.",
    [2] = "Queimar nao resolve. A fumaca e a carne queimada chamam ainda mais gente, e de duas vezes mais longe.",
    [3] = "Um monte queimado vira isca. Se eu souber usa-lo, serve de armadilha; se nao, e um convite a minha porta.",
} }

BH.JOURNAL.camo_first = { chapter = "camo", title = "A primeira exposicao", text = {
    [1] = "A primeira dose nao e um teste. O corpo desliga primeiro e decide depois se continua.",
    [2] = "Passei perto do fim, e a recuperacao foi rapida. O enjoo e o cansaco ficaram por mais de um dia, sem machucar.",
    [3] = "Depois da primeira vez, o corpo aprende a tolerar. As doses de teste, so sangue e tintura, ja nao me derrubam como antes.",
} }

BH.JOURNAL.contract = { chapter = "military", title = "O acordo", text = {
    [1] = "O oficial falou pelo radio. Quer orgaos de BH em troca de remedios, e fala como quem ja decidiu o resultado.",
    [2] = "Recusei. Agora ele nao precisa mais fingir cortesia.",
    [3] = "Entreguei o que pediu. Estamos quites, mas ele sabe onde eu moro.",
} }

BH.JOURNAL.territory = { chapter = "dens", title = "Ser notado", text = {
    [1] = "Algo mudou no ar perto da toca. Fui notado antes de ver qualquer um deles.",
    [2] = "Quanto mais ruido, cheiro e pressa, mais depressa percebem. Agua, abrigo e passos lentos ajudam a passar despercebido.",
    [3] = "Cada toca reage a seu modo: batedores avisam as vizinhas, guardioes mandam cacadores, o armazem recolhe os coletores.",
} }

BH.JOURNAL.army = { chapter = "military", title = "O que o exercito sabia", text = {
    [1] = "Pelas anotacoes do oficial: armas comuns mal incomodavam as criaturas, e cada tentativa custava vidas demais. O esforco parecia em vao.",
    [2] = "Comboios e veiculos comuns nao serviam. Os blindados pesados resistiam por mais tempo, mas ainda assim nao eram o bastante.",
    [3] = "Ate um tanque ficava vulneravel diante da brutalidade de um unico individuo. Foi ai que o exercito parou de combater e passou a estudar.",
} }
BH.JOURNAL.hosts = { chapter = "dens", title = "Os malditos", text = {
    [1] = "Um morto comeu onde a biomassa caiu e voltou diferente por dentro. Ainda parece um morto qualquer: o Hospede Maldito.",
    [2] = "Alguns se agarram a outros corpos e aglutinam carne em bolsas. Cada nivel parece pior que o anterior: o Aglutinante Maldito.",
    [3] = "O Brutalizador Maldito nao corre por fome, corre por excesso de biomassa. Tudo o que vem antes parece trabalhar para ele.",
} }

BH.JOURNAL.siege = { chapter = "dens", title = "Cerco", text = {
    [1] = "Algo se quebrou la fora, e nao foi o vento. Eles nao vieram atras de mim: vieram atras do que me mantem vivo.",
    [2] = "Cada animal morto, cada plantacao pisoteada e cada gerador desligado me custa dias. Eles escolhem o que mais pesa.",
    [3] = "Sei que o cerco aperta junto com o meu sangue. Quanto mais eu me sustento sozinho, mais vale destruir.",
} }

BH.JOURNAL.brands = { chapter = "dens", title = "Assinaturas", text = {
    [1] = "Tres riscos paralelos de sangue no chao, do lado do que foi quebrado. Nao e acidente nem zumbi comum: e assinatura.",
    [2] = "O gerador queimou. Eles nao precisaram derrubar a base inteira, so o coracao dela.",
} }
