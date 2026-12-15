# "The beaver's game" and the photos for the dashboard. Sourced by app.R.
#
# Game logic (a simplified, literature-informed game, not a fitted model):
#   P(settle) = P(arrive) x P(build) x P(stay)
#   arrive : exp(-distance / 10 km). Young beavers settle 4.5-5.9 km from home on
#            average (Rosell & Campbell-Palmer 2022); several dispersers over the years
#            and an 8%/yr growing Swiss population (Angst et al. 2023) widen this.
#   build  : slope x width x food. Slope optimum < 3%, possible to 10%, > 10% hinders
#            colonisation and washes dams out, > 15% rare (Rosell & Campbell-Palmer
#            2022); channel gradient is the strongest predictor of Swiss dams (Dennis
#            et al. 2024). 39% of Swiss territories are on 0.5-5 m streams, few on
#            large rivers (Angst et al. 2023). Beavers forage 10-30 m from the bank.
#   stay   : land use. 28% of Swiss territories have conflicts, 63.5% of them caused by
#            dams flooding drained farmland, 19.8% by burrows under roads (Angst et al.
#            2023); higher dams flood more land, so more conflict on farmland/villages.

# ---- Photos (Wikimedia Commons, hot-linked thumbnails, credited) -------------------
commons <- function(path) paste0("https://upload.wikimedia.org/wikipedia/commons/thumb/", path)
PHOTOS <- list(
  beaver_swim = list(src = commons("4/41/Bever_-_Eurasian_beaver_-_Castor_fiber_6.jpg/960px-Bever_-_Eurasian_beaver_-_Castor_fiber_6.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:Bever_-_Eurasian_beaver_-_Castor_fiber_6.jpg",
    author = "Bouke ten Cate", licence = "CC BY 4.0",
    cap = c(en = "Eurasian beaver swimming (Trondheim, Norway)", fr = "Castor d'Europe à la nage (Trondheim, Norvège)",
            de = "Schwimmender Europäischer Biber (Trondheim, Norwegen)", it = "Castoro europeo che nuota (Trondheim, Norvegia)")),
  beaver_shore = list(src = commons("c/c6/Bever_-_Eurasian_beaver_-_Castor_fiber_2.jpg/960px-Bever_-_Eurasian_beaver_-_Castor_fiber_2.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:Bever_-_Eurasian_beaver_-_Castor_fiber_2.jpg",
    author = "Bouke ten Cate", licence = "CC BY 4.0",
    cap = c(en = "Eurasian beaver on the shore", fr = "Castor d'Europe sur la rive",
            de = "Europäischer Biber am Ufer", it = "Castoro europeo sulla riva")),
  beaver_prague = list(src = commons("7/78/Castor_fiber_%28Bobr_evropsk%C3%BD%29%2C_Prague%2C_Rokytka_river.jpg/960px-Castor_fiber_%28Bobr_evropsk%C3%BD%29%2C_Prague%2C_Rokytka_river.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:Castor_fiber_(Bobr_evropsk%C3%BD),_Prague,_Rokytka_river.jpg",
    author = "Skot", licence = "CC BY-SA 4.0",
    cap = c(en = "Beaver in a city stream (Prague)", fr = "Castor dans un ruisseau urbain (Prague)",
            de = "Biber in einem Stadtbach (Prag)", it = "Castoro in un ruscello urbano (Praga)")),
  dam_rubigen = list(src = commons("9/94/Barrage_Castor_Rubigen.png/960px-Barrage_Castor_Rubigen.png"),
    page = "https://commons.wikimedia.org/wiki/File:Barrage_Castor_Rubigen.png",
    author = "Achibombotar", licence = "CC BY-SA 4.0",
    cap = c(en = "Beaver dam on a small stream near Rubigen (BE)", fr = "Barrage de castor sur un ruisseau près de Rubigen (BE)",
            de = "Biberdamm an einem Bach bei Rubigen (BE)", it = "Diga di castoro su un ruscello presso Rubigen (BE)")),
  dam_gluetsch = list(src = commons("1/10/Biberdamm_Gl%C3%BCtschbachtal.png/960px-Biberdamm_Gl%C3%BCtschbachtal.png"),
    page = "https://commons.wikimedia.org/wiki/File:Biberdamm_Gl%C3%BCtschbachtal.png",
    author = "Achibombotar", licence = "CC BY-SA 4.0",
    cap = c(en = "Beaver dam in the Glütschbachtal (BE)", fr = "Barrage de castor dans le Glütschbachtal (BE)",
            de = "Biberdamm im Glütschbachtal (BE)", it = "Diga di castoro nel Glütschbachtal (BE)")),
  dam_moench = list(src = commons("9/9b/Biberdamm2.JPG/960px-Biberdamm2.JPG"),
    page = "https://commons.wikimedia.org/wiki/File:Biberdamm2.JPG",
    author = "Nathalie Séchaud", licence = "CC BY-SA 3.0",
    cap = c(en = "Beaver dam at Mönchaltorf (ZH)", fr = "Barrage de castor à Mönchaltorf (ZH)",
            de = "Biberdamm in Mönchaltorf (ZH)", it = "Diga di castoro a Mönchaltorf (ZH)")),
  dams_aare = list(src = commons("1/1f/Biber_Aare_2.png/960px-Biber_Aare_2.png"),
    page = "https://commons.wikimedia.org/wiki/File:Biber_Aare_2.png",
    author = "Greekswax", licence = "CC0",
    cap = c(en = "Beaver dams on a side stream of the Aare", fr = "Barrages de castor sur un affluent de l'Aar",
            de = "Biberdämme an einem Seitenbach der Aare", it = "Dighe di castoro su un affluente dell'Aar")),
  gnaw = list(src = commons("8/8d/Rheinfelden%2C_Schweiz_-_Biber-Nagespuren_auf_dem_Inseli.jpg/960px-Rheinfelden%2C_Schweiz_-_Biber-Nagespuren_auf_dem_Inseli.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:Rheinfelden,_Schweiz_-_Biber-Nagespuren_auf_dem_Inseli.jpg",
    author = "Latschari", licence = "CC BY-SA 3.0",
    cap = c(en = "A willow gnawed by a beaver (Rheinfelden, AG)", fr = "Saule rongé par un castor (Rheinfelden, AG)",
            de = "Vom Biber benagte Weide (Rheinfelden, AG)", it = "Salice rosicchiato da un castoro (Rheinfelden, AG)")),
  thayngen = list(src = commons("e/e2/Biber_%28Fluss%29-Renaturierung_in_Thayngen_SH_%282026%29.jpg/960px-Biber_%28Fluss%29-Renaturierung_in_Thayngen_SH_%282026%29.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:Biber_(Fluss)-Renaturierung_in_Thayngen_SH_(2026).jpg",
    author = "JoachimKohler-HB", licence = "CC BY-SA 4.0",
    cap = c(en = "A stream restored by beavers (Thayngen, SH)", fr = "Un cours d'eau restauré par les castors (Thayngen, SH)",
            de = "Vom Biber renaturierter Bach (Thayngen, SH)", it = "Un ruscello rinaturalizzato dai castori (Thayngen, SH)")),
  pond = list(src = commons("f/f8/%C3%89tang_Castor_fiber_Ardennes_zoom.jpg/960px-%C3%89tang_Castor_fiber_Ardennes_zoom.jpg"),
    page = "https://commons.wikimedia.org/wiki/File:%C3%89tang_Castor_fiber_Ardennes_zoom.jpg",
    author = "Lamiot", licence = "CC BY-SA 3.0",
    cap = c(en = "A beaver pond in a wetland (Ardennes, France)", fr = "Étang de castor dans une zone humide (Ardennes, France)",
            de = "Biberteich in einem Feuchtgebiet (Ardennen, Frankreich)", it = "Stagno di castoro in una zona umida (Ardenne, Francia)")))

photo_fig <- function(id, lang, class = "photo") {
  p <- PHOTOS[[id]]
  tags$figure(class = class,
    tags$img(src = p$src, alt = p$cap[[lang]], loading = "lazy"),
    tags$figcaption(p$cap[[lang]], " · ", tags$a(href = p$page, target = "_blank", p$author), ", ", p$licence))
}
photo_credits <- function() vapply(PHOTOS, function(p) sprintf(
  "%s. Photo: %s, %s, via <a href='%s' target='_blank'>Wikimedia Commons</a>.", p$cap[["en"]], p$author, p$licence, p$page),
  character(1), USE.NAMES = FALSE)

# ---- Game model ---------------------------------------------------------------------
f_slope <- function(g) if (g <= 3) 1 else if (g <= 10) 1 - 0.7 * (g - 3) / 7 else if (g <= 15) 0.3 - 0.28 * (g - 10) / 5 else 0.02
F_WIDTH <- c(tiny = 0.6, stream = 1, small_river = 0.6, river = 0.15)
F_FOOD  <- c(none = 0.25, few = 0.7, plenty = 1)
F_LAND  <- c(forest = 0.95, meadow = 0.9, farm = 0.7, village = 0.5)

game_factors <- function(slope, width, food, dist, land, dam) {
  stay <- F_LAND[[land]] * if (dam > 1 && land %in% c("farm", "village")) 0.85 else 1
  c(arrive = exp(-dist / 10), slope = f_slope(slope), width = F_WIDTH[[width]],
    food = F_FOOD[[food]], stay = stay)
}

# ---- Game text ----------------------------------------------------------------------
GT <- list(
  en = list(
    tab = "The beaver's game", hero = "The beaver's game",
    audience = "For stakeholders and everyone curious about beavers",
    intro = "You are a young beaver looking for a home. Pick a floodplain, set the scene and build your dam! If your chance of settling down for good is 75% or more, discover what your dam does for nature.",
    step1 = "1 · Pick a floodplain on the map", step2 = "2 · Set the scene", random = "Surprise me",
    site = "%s · potential wetland: %.1f ha with a 1.5 m dam, %.1f ha with a 0.5 m dam",
    slope = "Stream slope (%)", width = "Stream width",
    width_ch = c(tiny = "< 0.5 m (tiny brook)", stream = "0.5–5 m (stream)", small_river = "5–10 m (small river)", river = "> 10 m (river)"),
    food = "Willows and poplars within 30 m (beaver food)", food_ch = c(none = "None", few = "A few", plenty = "Plenty"),
    dist = "Distance to the nearest beaver family (km)", land = "Land use along the stream",
    land_ch = c(forest = "Forest", meadow = "Meadows", farm = "Intensive farmland", village = "Village and roads"),
    dam = "Dam height", dam_ch = c("0.5" = "0.5 m (typical in Switzerland)", "1.5" = "1.5 m (big dam)"),
    build = "Build the dam!", chance = "Chance to settle for good",
    win = c("Welcome home, beaver!", "Dam-tastic! A new family moves in.", "Your dam holds and the valley comes alive!"),
    lose = c("Not quite a home yet…", "The beaver keeps swimming…", "Close, but this stream is tough."),
    threshold = "Benefits are revealed when the chance is at least 75%.",
    factors = "What decided it",
    f = c(arrive = "A beaver finds the place", slope = "Gentle slope", width = "Right stream size", food = "Enough food", stay = "Dam is tolerated"),
    tips = "Beaver tips",
    tip = c(arrive = "Too far away: young beavers usually settle 4–6 km from home. Pick a spot closer to an existing family.",
            slope = "Too steep: beavers prefer slopes below 3%; above 10% their dams wash away.",
            width = "Wrong stream size: most Swiss beaver dams are on streams 0.5–5 m wide.",
            food = "Not enough food: willows and poplars within 30 m of the bank keep beavers at home.",
            stay = "Conflict ahead: in farmland and villages, dams that flood drains or roads are often removed. Leave room for the stream, or choose a lower dam."),
    benefits = "What your dam does here", wetland = "New wetland", water = "Water held back",
    pools = "≈ %s Olympic pools, plus up to 2.4× as much stored in the ground",
    tiny = "With a 0.5 m dam almost nothing floods here: try 1.5 m!",
    bio = "Biodiversity in the beaver reach", nut = "Water quality downstream",
    cool = "Cooler water in summer", cool_v = "−2.3 °C on average (0.3–6 °C)",
    flood = "Flood peaks downstream", flood_v = "up to −30 %",
    points = "Beaver points", badges = "Badges",
    badge = c(dream = "Dream territory", pool = "Olympic pool keeper", green = "Green thumb", clean = "Water cleaner", wizard = "Wetland wizard"),
    again = "Change something and build again!", losers = "Some groups lose: flowing-water insects and fish, pioneer amphibians and riparian trees.", est = "estimated change",
    how = "How the game decides",
    how_txt = "The chance to settle is the product of three steps. <b>Arrive:</b> a young beaver has to find the place: exp(−distance / 10 km), because young beavers usually settle 4.5–6 km from home (Rosell & Campbell-Palmer 2022) and the Swiss population grows by 8% a year (Angst et al. 2023). <b>Build:</b> the stream has to suit a dam. Slope matters most (optimum below 3%, rare above 10%; channel gradient is the strongest predictor of Swiss dams, Dennis et al. 2024), then stream width (39% of Swiss territories are on 0.5–5 m streams, Angst et al. 2023) and woody food within 30 m (beavers forage 10–30 m from the bank). <b>Stay:</b> the dam has to be tolerated: 28% of Swiss territories have conflicts, 63.5% of them because dams flood drained farmland (Angst et al. 2023), and higher dams flood more land. <b>Benefits</b> use the real flooded area of the chosen floodplain from the Biber-Auenmodell, a mean pond depth of half the dam height, this floodplain's estimates from the Stan model, and typical values from the literature for cooling (Fairfax & Westbrook 2024) and flood peaks (Puttock et al. 2017; Brazier et al. 2021). The weights are a simplified game, not a fitted model."),
  fr = list(
    tab = "Le jeu du castor", hero = "Le jeu du castor",
    audience = "Pour les acteurs du terrain et toutes les personnes curieuses du castor",
    intro = "Vous êtes un jeune castor en quête d'un foyer. Choisissez une plaine alluviale, plantez le décor et construisez votre barrage ! Si votre chance de vous installer durablement atteint 75 % ou plus, découvrez ce que votre barrage apporte à la nature.",
    step1 = "1 · Choisissez une plaine alluviale sur la carte", step2 = "2 · Plantez le décor", random = "Surprenez-moi",
    site = "%s · zone humide potentielle : %.1f ha avec un barrage de 1,5 m, %.1f ha avec un barrage de 0,5 m",
    slope = "Pente du cours d'eau (%)", width = "Largeur du cours d'eau",
    width_ch = c(tiny = "< 0,5 m (rigole)", stream = "0,5–5 m (ruisseau)", small_river = "5–10 m (petite rivière)", river = "> 10 m (rivière)"),
    food = "Saules et peupliers à moins de 30 m (nourriture)", food_ch = c(none = "Aucun", few = "Quelques-uns", plenty = "Beaucoup"),
    dist = "Distance à la famille de castors la plus proche (km)", land = "Utilisation du sol le long du cours d'eau",
    land_ch = c(forest = "Forêt", meadow = "Prairies", farm = "Agriculture intensive", village = "Village et routes"),
    dam = "Hauteur du barrage", dam_ch = c("0.5" = "0,5 m (typique en Suisse)", "1.5" = "1,5 m (grand barrage)"),
    build = "Construire le barrage !", chance = "Chance de s'installer durablement",
    win = c("Bienvenue chez toi, castor !", "Barrage réussi ! Une nouvelle famille s'installe.", "Ton barrage tient et la vallée reprend vie !"),
    lose = c("Pas encore tout à fait un foyer…", "Le castor continue de nager…", "Presque, mais ce cours d'eau est difficile."),
    threshold = "Les bénéfices s'affichent dès que la chance atteint 75 %.",
    factors = "Ce qui a compté",
    f = c(arrive = "Un castor trouve l'endroit", slope = "Pente douce", width = "Bonne taille de cours d'eau", food = "Assez de nourriture", stay = "Le barrage est toléré"),
    tips = "Conseils de castor",
    tip = c(arrive = "Trop loin : les jeunes castors s'installent en général à 4–6 km de leur famille. Choisissez un endroit plus proche.",
            slope = "Trop raide : les castors préfèrent une pente inférieure à 3 % ; au-delà de 10 %, leurs barrages sont emportés.",
            width = "Mauvaise taille : la plupart des barrages suisses se trouvent sur des ruisseaux de 0,5–5 m de large.",
            food = "Pas assez de nourriture : des saules et peupliers à moins de 30 m de la rive retiennent les castors.",
            stay = "Conflit en vue : en zone agricole ou bâtie, les barrages qui inondent drainages ou routes sont souvent retirés. Laissez de l'espace au cours d'eau ou choisissez un barrage plus bas."),
    benefits = "Ce que votre barrage apporte ici", wetland = "Nouvelle zone humide", water = "Eau retenue",
    pools = "≈ %s piscines olympiques, et jusqu'à 2,4× plus dans le sol",
    tiny = "Avec un barrage de 0,5 m, presque rien n'est inondé ici : essayez 1,5 m !",
    bio = "Biodiversité dans le tronçon à castor", nut = "Qualité de l'eau en aval",
    cool = "Eau plus fraîche en été", cool_v = "−2,3 °C en moyenne (0,3–6 °C)",
    flood = "Pointes de crue en aval", flood_v = "jusqu'à −30 %",
    points = "Points castor", badges = "Badges",
    badge = c(dream = "Territoire de rêve", pool = "Gardien de piscine olympique", green = "Main verte", clean = "Purificateur d'eau", wizard = "Magicien des zones humides"),
    again = "Changez quelque chose et reconstruisez !", losers = "Certains groupes y perdent : insectes et poissons d'eau courante, amphibiens pionniers et arbres riverains.", est = "variation estimée",
    how = "Comment le jeu décide",
    how_txt = "La chance de s'installer est le produit de trois étapes. <b>Arriver :</b> un jeune castor doit trouver l'endroit : exp(−distance / 10 km), car les jeunes s'installent en général à 4,5–6 km de leur famille (Rosell & Campbell-Palmer 2022) et la population suisse croît de 8 % par an (Angst et al. 2023). <b>Construire :</b> le cours d'eau doit se prêter à un barrage. La pente compte le plus (optimum sous 3 %, rare au-delà de 10 % ; la pente du lit est le meilleur prédicteur des barrages suisses, Dennis et al. 2024), puis la largeur (39 % des territoires suisses sont sur des ruisseaux de 0,5–5 m, Angst et al. 2023) et la nourriture ligneuse à moins de 30 m (les castors se nourrissent à 10–30 m de la rive). <b>Rester :</b> le barrage doit être toléré : 28 % des territoires suisses connaissent des conflits, dont 63,5 % parce que des barrages inondent des terres drainées (Angst et al. 2023), et un barrage plus haut inonde davantage. <b>Les bénéfices</b> utilisent la surface inondée réelle de la plaine choisie (modèle Castor-plaines alluviales), une profondeur moyenne égale à la moitié de la hauteur du barrage, les estimations du modèle Stan pour cette plaine et des valeurs typiques de la littérature pour le refroidissement (Fairfax & Westbrook 2024) et les crues (Puttock et al. 2017 ; Brazier et al. 2021). Les pondérations forment un jeu simplifié, pas un modèle ajusté."),
  de = list(
    tab = "Das Biberspiel", hero = "Das Biberspiel",
    audience = "Für Akteurinnen und Akteure vor Ort und alle, die sich für Biber interessieren",
    intro = "Du bist ein junger Biber auf der Suche nach einem Zuhause. Wähle eine Aue, gestalte die Umgebung und baue deinen Damm! Liegt deine Chance, dich dauerhaft niederzulassen, bei 75 % oder mehr, siehst du, was dein Damm für die Natur leistet.",
    step1 = "1 · Wähle eine Aue auf der Karte", step2 = "2 · Gestalte die Umgebung", random = "Überrasch mich",
    site = "%s · potenzielle Biberaue: %.1f ha mit 1,5-m-Damm, %.1f ha mit 0,5-m-Damm",
    slope = "Gefälle des Bachs (%)", width = "Breite des Gewässers",
    width_ch = c(tiny = "< 0,5 m (Rinnsal)", stream = "0,5–5 m (Bach)", small_river = "5–10 m (kleiner Fluss)", river = "> 10 m (Fluss)"),
    food = "Weiden und Pappeln innerhalb von 30 m (Biberfutter)", food_ch = c(none = "Keine", few = "Einige", plenty = "Viele"),
    dist = "Distanz zur nächsten Biberfamilie (km)", land = "Landnutzung entlang des Bachs",
    land_ch = c(forest = "Wald", meadow = "Wiesen", farm = "Intensive Landwirtschaft", village = "Dorf und Strassen"),
    dam = "Dammhöhe", dam_ch = c("0.5" = "0,5 m (typisch in der Schweiz)", "1.5" = "1,5 m (grosser Damm)"),
    build = "Damm bauen!", chance = "Chance, dauerhaft zu bleiben",
    win = c("Willkommen zu Hause, Biber!", "Dammtastisch! Eine neue Familie zieht ein.", "Dein Damm hält und das Tal erwacht zum Leben!"),
    lose = c("Noch kein richtiges Zuhause…", "Der Biber schwimmt weiter…", "Knapp, aber dieser Bach ist schwierig."),
    threshold = "Die Leistungen erscheinen ab einer Chance von 75 %.",
    factors = "Was den Ausschlag gab",
    f = c(arrive = "Ein Biber findet den Ort", slope = "Sanftes Gefälle", width = "Passende Gewässergrösse", food = "Genug Futter", stay = "Der Damm wird toleriert"),
    tips = "Bibertipps",
    tip = c(arrive = "Zu weit weg: Junge Biber lassen sich meist 4–6 km von zu Hause nieder. Wähle einen Ort näher an einer Familie.",
            slope = "Zu steil: Biber mögen Gefälle unter 3 %; über 10 % werden ihre Dämme weggespült.",
            width = "Falsche Grösse: Die meisten Schweizer Biberdämme stehen an 0,5–5 m breiten Bächen.",
            food = "Zu wenig Futter: Weiden und Pappeln innerhalb von 30 m vom Ufer halten Biber am Ort.",
            stay = "Konflikt in Sicht: In Landwirtschaft und Siedlung werden Dämme, die Drainagen oder Strassen überfluten, oft entfernt. Lass dem Bach Raum oder wähle einen niedrigeren Damm."),
    benefits = "Was dein Damm hier leistet", wetland = "Neues Feuchtgebiet", water = "Zurückgehaltenes Wasser",
    pools = "≈ %s olympische Schwimmbecken, dazu bis zu 2,4× so viel im Boden",
    tiny = "Mit einem 0,5-m-Damm wird hier fast nichts überflutet: Versuche 1,5 m!",
    bio = "Biodiversität in der Revierstrecke", nut = "Wasserqualität unterhalb",
    cool = "Kühleres Wasser im Sommer", cool_v = "−2,3 °C im Mittel (0,3–6 °C)",
    flood = "Hochwasserspitzen unterhalb", flood_v = "bis zu −30 %",
    points = "Biberpunkte", badges = "Abzeichen",
    badge = c(dream = "Traumrevier", pool = "Hüter des Olympiabeckens", green = "Grüner Daumen", clean = "Wasserreiniger", wizard = "Feuchtgebiets-Zauberer"),
    again = "Ändere etwas und baue nochmals!", losers = "Manche Gruppen verlieren: Insekten und Fische der Fliessgewässer, Pionier-Amphibien und Ufergehölze.", est = "geschätzte Veränderung",
    how = "Wie das Spiel entscheidet",
    how_txt = "Die Chance, zu bleiben, ist das Produkt aus drei Schritten. <b>Ankommen:</b> Ein junger Biber muss den Ort finden: exp(−Distanz / 10 km), denn Jungbiber lassen sich meist 4,5–6 km von zu Hause nieder (Rosell & Campbell-Palmer 2022) und die Schweizer Population wächst um 8 % pro Jahr (Angst et al. 2023). <b>Bauen:</b> Der Bach muss sich für einen Damm eignen. Am wichtigsten ist das Gefälle (optimal unter 3 %, selten über 10 %; das Sohlgefälle ist der stärkste Prädiktor für Schweizer Dämme, Dennis et al. 2024), dann die Breite (39 % der Schweizer Reviere liegen an 0,5–5 m breiten Bächen, Angst et al. 2023) und Gehölzfutter innerhalb von 30 m (Biber fressen 10–30 m vom Ufer). <b>Bleiben:</b> Der Damm muss toleriert werden: In 28 % der Schweizer Reviere gibt es Konflikte, 63,5 % davon, weil Dämme drainiertes Kulturland überfluten (Angst et al. 2023), und höhere Dämme überfluten mehr. <b>Die Leistungen</b> beruhen auf der realen Überflutungsfläche der gewählten Aue aus dem Biber-Auenmodell, einer mittleren Teichtiefe von halber Dammhöhe, den Schätzungen des Stan-Modells für diese Aue und typischen Literaturwerten für Abkühlung (Fairfax & Westbrook 2024) und Hochwasserspitzen (Puttock et al. 2017; Brazier et al. 2021). Die Gewichte sind ein vereinfachtes Spiel, kein angepasstes Modell."),
  it = list(
    tab = "Il gioco del castoro", hero = "Il gioco del castoro",
    audience = "Per gli attori del territorio e per chiunque sia curioso dei castori",
    intro = "Sei un giovane castoro in cerca di casa. Scegli una pianura alluvionale, prepara la scena e costruisci la tua diga! Se la tua probabilità di stabilirti per sempre è del 75% o più, scopri che cosa fa la tua diga per la natura.",
    step1 = "1 · Scegli una pianura alluvionale sulla mappa", step2 = "2 · Prepara la scena", random = "Sorprendimi",
    site = "%s · zona umida potenziale: %.1f ha con una diga di 1,5 m, %.1f ha con una diga di 0,5 m",
    slope = "Pendenza del corso d'acqua (%)", width = "Larghezza del corso d'acqua",
    width_ch = c(tiny = "< 0,5 m (rigagnolo)", stream = "0,5–5 m (ruscello)", small_river = "5–10 m (piccolo fiume)", river = "> 10 m (fiume)"),
    food = "Salici e pioppi entro 30 m (cibo del castoro)", food_ch = c(none = "Nessuno", few = "Alcuni", plenty = "Molti"),
    dist = "Distanza dalla famiglia di castori più vicina (km)", land = "Uso del suolo lungo il corso d'acqua",
    land_ch = c(forest = "Bosco", meadow = "Prati", farm = "Agricoltura intensiva", village = "Villaggio e strade"),
    dam = "Altezza della diga", dam_ch = c("0.5" = "0,5 m (tipica in Svizzera)", "1.5" = "1,5 m (grande diga)"),
    build = "Costruisci la diga!", chance = "Probabilità di stabilirsi per sempre",
    win = c("Benvenuto a casa, castoro!", "Diga riuscita! Una nuova famiglia si trasferisce.", "La tua diga regge e la valle si rianima!"),
    lose = c("Non è ancora una casa…", "Il castoro continua a nuotare…", "Ci sei quasi, ma questo corso d'acqua è difficile."),
    threshold = "I benefici compaiono quando la probabilità raggiunge il 75%.",
    factors = "Che cosa ha deciso",
    f = c(arrive = "Un castoro trova il posto", slope = "Pendenza dolce", width = "Corso d'acqua della misura giusta", food = "Cibo sufficiente", stay = "La diga è tollerata"),
    tips = "Consigli da castoro",
    tip = c(arrive = "Troppo lontano: i giovani castori si stabiliscono di solito a 4–6 km da casa. Scegli un posto più vicino a una famiglia.",
            slope = "Troppo ripido: i castori preferiscono pendenze sotto il 3%; oltre il 10% le dighe vengono spazzate via.",
            width = "Misura sbagliata: la maggior parte delle dighe svizzere si trova su ruscelli larghi 0,5–5 m.",
            food = "Cibo insufficiente: salici e pioppi entro 30 m dalla riva trattengono i castori.",
            stay = "Conflitto in vista: in zone agricole e abitate, le dighe che allagano drenaggi o strade vengono spesso rimosse. Lascia spazio al corso d'acqua o scegli una diga più bassa."),
    benefits = "Che cosa fa qui la tua diga", wetland = "Nuova zona umida", water = "Acqua trattenuta",
    pools = "≈ %s piscine olimpiche, più fino a 2,4× tanto nel suolo",
    tiny = "Con una diga di 0,5 m qui non si allaga quasi nulla: prova 1,5 m!",
    bio = "Biodiversità nel tratto del castoro", nut = "Qualità dell'acqua a valle",
    cool = "Acqua più fresca d'estate", cool_v = "−2,3 °C in media (0,3–6 °C)",
    flood = "Picchi di piena a valle", flood_v = "fino a −30 %",
    points = "Punti castoro", badges = "Distintivi",
    badge = c(dream = "Territorio da sogno", pool = "Custode della piscina olimpica", green = "Pollice verde", clean = "Depuratore d'acqua", wizard = "Mago delle zone umide"),
    again = "Cambia qualcosa e ricostruisci!", losers = "Alcuni gruppi perdono: insetti e pesci d'acqua corrente, anfibi pionieri e alberi ripariali.", est = "variazione stimata",
    how = "Come decide il gioco",
    how_txt = "La probabilità di stabilirsi è il prodotto di tre passi. <b>Arrivare:</b> un giovane castoro deve trovare il posto: exp(−distanza / 10 km), perché i giovani si stabiliscono di solito a 4,5–6 km da casa (Rosell & Campbell-Palmer 2022) e la popolazione svizzera cresce dell'8% all'anno (Angst et al. 2023). <b>Costruire:</b> il corso d'acqua deve adattarsi a una diga. Conta soprattutto la pendenza (ottimale sotto il 3%, rara oltre il 10%; la pendenza dell'alveo è il miglior predittore delle dighe svizzere, Dennis et al. 2024), poi la larghezza (il 39% dei territori svizzeri è su ruscelli di 0,5–5 m, Angst et al. 2023) e il cibo legnoso entro 30 m (i castori si nutrono a 10–30 m dalla riva). <b>Restare:</b> la diga deve essere tollerata: il 28% dei territori svizzeri ha conflitti, il 63,5% dei quali perché le dighe allagano terreni drenati (Angst et al. 2023), e una diga più alta allaga di più. <b>I benefici</b> usano l'area allagata reale della pianura scelta (modello golene del castoro), una profondità media pari a metà dell'altezza della diga, le stime del modello Stan per questa pianura e valori tipici della letteratura per il raffreddamento (Fairfax & Westbrook 2024) e le piene (Puttock et al. 2017; Brazier et al. 2021). I pesi sono un gioco semplificato, non un modello stimato."))

# ---- Game JavaScript: second map, build animation, confetti -------------------------
GAME_JS <- "
var gmap, gsites = {}, gsel;
function initGameMap() {
  if (gmap || !window.L || !document.getElementById('gmap')) return;
  gmap = L.map('gmap', {preferCanvas: true}).fitBounds([[45.82, 5.95], [47.81, 10.49]]);
  L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
    {maxZoom: 16, attribution: 'Tiles &copy; Esri'}).addTo(gmap);
  new ResizeObserver(function() { gmap.invalidateSize(); }).observe(document.getElementById('gmap'));
}
function gStyle(on) { return on ? {radius: 11, fillColor: '#e67e22', color: '#7a3d00', weight: 2, fillOpacity: 1}
                                : {radius: 5, fillColor: '#5c8f86', color: '#2d4f49', weight: 0.6, fillOpacity: 0.75}; }
document.addEventListener('DOMContentLoaded', function() {
  Shiny.addCustomMessageHandler('game_sites', function(m) {
    initGameMap();
    for (var i = 0; i < m.site.length; i++) {
      (function(id) {
        gsites[id] = L.circleMarker([m.lat[i], m.lng[i]], gStyle(false)).addTo(gmap)
          .bindTooltip(id).on('click', function() { Shiny.setInputValue('game_pick', id, {priority: 'event'}); });
      })(m.site[i]);
    }
  });
  Shiny.addCustomMessageHandler('game_select', function(m) {
    initGameMap();
    if (gsel && gsites[gsel]) gsites[gsel].setStyle(gStyle(false));
    gsel = m.site;
    if (gsites[gsel]) { gsites[gsel].setStyle(gStyle(true)).bringToFront(); }
    if (m.fly) gmap.flyTo([m.lat, m.lng], 11, {duration: 1.2});
  });
  Shiny.addCustomMessageHandler('confetti', function(n) {
    var colors = ['#1b6b5f', '#e67e22', '#f1c40f', '#2f6fb0', '#2e8b57', '#c0392b'];
    for (var i = 0; i < 90; i++) {
      var c = document.createElement('div');
      c.className = 'confetti';
      c.style.left = (Math.random() * 100) + 'vw';
      c.style.background = colors[i % colors.length];
      c.style.animationDelay = (Math.random() * 0.6) + 's';
      c.style.transform = 'rotate(' + (Math.random() * 360) + 'deg)';
      document.body.appendChild(c);
      setTimeout(function(el) { el.remove(); }.bind(null, c), 3200);
    }
  });
  // a short building animation while R computes the result
  $(document).on('click', '#g_build', function() {
    var o = document.createElement('div');
    o.className = 'build-anim';
    o.innerHTML = '<div class=\"water\"><span class=\"swimmer\">🦫</span><span class=\"logs\">🪵🪵🪵</span></div>';
    document.body.appendChild(o);
    setTimeout(function() { o.remove(); }, 1600);
  });
});
"

GAME_CSS <- "
.game-hero { position: relative; border-radius: 14px; overflow: hidden; min-height: 210px;
             background-size: cover; background-position: center; color: #fff; margin-bottom: 1rem; }
.game-hero .shade { background: linear-gradient(90deg, rgba(10,40,35,.85), rgba(10,40,35,.25)); padding: 1.6rem 1.8rem; min-height: 210px; }
.game-hero h2 { font-weight: 700; margin: 0 0 .3rem; }
.game-hero .aud { opacity: .85; font-size: .9rem; margin-bottom: .6rem; }
.game-hero .credit { position: absolute; right: 10px; bottom: 6px; font-size: .7rem; opacity: .85; }
.game-hero .credit a { color: #fff; }
#gmap { height: 360px; border-radius: 8px; }
.btn-build { font-size: 1.35rem; padding: .7rem 2.2rem; border-radius: 40px; box-shadow: 0 4px 14px rgba(27,107,95,.35); }
.btn-build:hover { transform: translateY(-2px); }
.gauge { width: 150px; height: 150px; border-radius: 50%; display: grid; place-items: center; margin: 0 auto; }
.gauge .inner { width: 116px; height: 116px; border-radius: 50%; background: #fff; display: grid; place-items: center;
                font-size: 2rem; font-weight: 700; }
.result-card { animation: pop .5s ease-out; }
@keyframes pop { from { transform: scale(.92); opacity: 0; } to { transform: scale(1); opacity: 1; } }
.factor-row { display: grid; grid-template-columns: 210px 1fr 48px; gap: 8px; align-items: center; font-size: .9rem; margin: 3px 0; }
.factor-bar { height: 10px; border-radius: 6px; background: #e9ecef; overflow: hidden; }
.factor-bar span { display: block; height: 100%; border-radius: 6px; }
.benefit { border-radius: 12px; padding: .8rem 1rem; background: #f3f8f7; height: 100%; }
.benefit .big { font-size: 1.6rem; font-weight: 700; color: #1b6b5f; }
.benefit .lbl { font-size: .85rem; color: #555; }
.badge-pill { display: inline-block; background: #fff4e5; color: #8a4b00; border: 1px solid #f5c27a; border-radius: 20px;
              padding: .25rem .8rem; margin: .2rem; font-weight: 600; }
.points { font-size: 2.4rem; font-weight: 800; color: #e67e22; }
.mini-effect { display: flex; justify-content: space-between; border-bottom: 1px dashed #dde; padding: 3px 0; }
.confetti { position: fixed; top: -12px; width: 9px; height: 14px; z-index: 3000; animation: fall 2.6s linear forwards; }
@keyframes fall { to { top: 105vh; transform: rotate(720deg); } }
.build-anim { position: fixed; left: 50%; top: 45%; transform: translate(-50%, -50%); z-index: 2500;
              background: rgba(255,255,255,.95); border-radius: 18px; padding: 18px 26px; box-shadow: 0 8px 30px rgba(0,0,0,.25); }
.build-anim .water { width: 320px; height: 60px; border-radius: 12px; background: linear-gradient(#bfe3f2, #6fb7d6);
                     position: relative; overflow: hidden; }
.build-anim .swimmer { position: absolute; font-size: 34px; top: 8px; left: -40px; animation: swim 1.5s ease-in-out forwards; }
.build-anim .logs { position: absolute; right: 12px; top: 14px; font-size: 24px; opacity: 0; animation: logs 1.5s forwards; }
@keyframes swim { to { left: 200px; } }
@keyframes logs { 60% { opacity: 0; } 100% { opacity: 1; } }
figure.photo { margin: 0; }
figure.photo img { width: 100%; height: 190px; object-fit: cover; border-radius: 10px; }
figure.photo figcaption { font-size: .75rem; color: #666; margin-top: 4px; }
figure.photo-side { float: right; width: 330px; margin: 0 0 12px 18px; }
figure.photo-side img { width: 100%; border-radius: 10px; }
figure.photo-side figcaption { font-size: .75rem; color: #666; }
"
