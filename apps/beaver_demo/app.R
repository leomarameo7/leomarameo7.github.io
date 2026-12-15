# Beaver's effects in Switzerland: a demonstration dashboard (shinylive).
# Floodplains: real (Biber-Auenmodell, Dennis et al. 2023). Responses: SYNTHETIC,
# simulated from published effect sizes and fitted with a Bayesian model in Stan.
#
# Speed (https://posit.co/blog/4-tips-to-make-your-shiny-dashboard-faster):
# - all posterior summaries, colours and outlines are pre-computed in data.rds;
# - data are read once at app level and shared, nothing heavy runs per session;
# - popups are built with vectorised sprintf(); the map is drawn once and only its
#   markers change;
# - text pages and the coefficient plot are cached with bindCache();
# - the map uses Leaflet's JavaScript library directly (from a CDN) instead of the R
#   leaflet package, whose spatial dependencies (sf, terra, raster, sp, s2: ~52 MB)
#   made the first load in the browser very slow. Only shiny and bslib load.
library(shiny)
library(bslib)

LEAFLET_JS <- "
var bmap, sites, outlines, legend;
function initMap() {
  if (bmap || !window.L || !document.getElementById('map')) return;
  bmap = L.map('map', {preferCanvas: true}).fitBounds([[45.82, 5.95], [47.81, 10.49]]);
  L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Light_Gray_Base/MapServer/tile/{z}/{y}/{x}',
    {maxZoom: 16, attribution: 'Tiles &copy; Esri &mdash; Esri, DeLorme, NAVTEQ'}).addTo(bmap);
  sites = L.layerGroup().addTo(bmap);
  outlines = L.layerGroup();
  // outlines only when zoomed in: thousands of polygons are not useful at national scale
  bmap.on('zoomend', function() {
    if (bmap.getZoom() >= 11) outlines.addTo(bmap); else outlines.remove();
  });
  new ResizeObserver(function() { bmap.invalidateSize(); }).observe(document.getElementById('map'));
  Shiny.setInputValue('map_ready', true);
}
document.addEventListener('DOMContentLoaded', function() {
Shiny.addCustomMessageHandler('map_outlines', function(rings) {
  initMap();
  rings.forEach(function(r) {
    L.polygon(r, {color: '#2f6fb0', weight: 1, fillOpacity: 0.35}).addTo(outlines);
  });
});
Shiny.addCustomMessageHandler('map_sites', function(m) {
  initMap();
  sites.clearLayers();
  for (var i = 0; i < m.lat.length; i++) {
    L.circleMarker([m.lat[i], m.lng[i]], {radius: m.radius[i], fillColor: m.fill[i],
      fillOpacity: 0.9, color: '#333', weight: 0.6}).bindPopup(m.popup[i]).addTo(sites);
  }
  if (legend) legend.remove();
  legend = L.control({position: 'bottomright'});
  legend.onAdd = function() {
    var d = L.DomUtil.create('div', 'map-legend'), h = '<b>' + m.title + '</b>';
    for (var j = 0; j < m.stops.color.length; j++)
      h += '<div><i style=\"background:' + m.stops.color[j] + '\"></i>' + m.stops.value[j] + '</div>';
    d.innerHTML = h;
    return d;
  };
  legend.addTo(bmap);
});
// start the map once Shiny is connected (it may already be)
if (Shiny.shinyapp && Shiny.shinyapp.isConnected()) initMap();
else $(document).on('shiny:connected', initMap);
});
"

D <- readRDS("data.rds")  # loaded once at app level, shared by all sessions
`%||%` <- function(a, b) if (is.null(a)) b else a
# app-level cache for bindCache(), shared by all sessions (shinylive sets no default)
shinyOptions(cache = cachem::cache_mem(max_size = 50 * 1024^2))
source("game.R")  # photos, "The beaver's game" text and logic
# floodplains for the game (one row each), built once at app level
SITES <- D$effects$plants[, c("site", "lat", "lon", "area15_ha", "area05_ha")]

VARS <- data.frame(
  key   = c("plants", "trees", "dragonflies", "invertebrates", "ept", "fish", "rheofish",
            "amphibians", "pioneers", "waterbirds", "bats", "nitrate", "phosphate", "doc"),
  icon  = c("seedling", "tree", "bug", "worm", "mosquito", "fish", "fish-fins",
            "frog", "frog", "dove", "bat",  # "bat": custom SVG below
            "flask", "vial", "droplet"),
  group = c(rep("bio", 11), rep("nut", 3)))
ICON <- setNames(VARS$icon, VARS$key)

# Font Awesome's free set has no bat, so bats get a hand-drawn SVG silhouette. It is
# filled with currentColor, so like the other icons it follows the text colour.
BAT_SVG <- '<svg class="bat-icon" viewBox="0 6 100 37" aria-hidden="true"><path d="M50 20 L46 10 L44 18 C38 16 30 10 18 8 C10 7 4 10 0 16 C6 16 10 19 12 24 C16 21 21 22 24 27 C28 24 33 25 36 30 C40 28 44 30 46 36 L50 42 L54 36 C56 30 60 28 64 30 C67 25 72 24 76 27 C79 22 84 21 88 24 C90 19 94 16 100 16 C96 10 90 7 82 8 C70 10 62 16 56 18 L54 10 Z"/></svg>'
var_icon <- function(k) if (k == "bats") HTML(BAT_SVG) else icon(ICON[[k]])
LANGS <- c("English" = "en", "Français" = "fr", "Deutsch" = "de", "Italiano" = "it")

# ---- Translations -------------------------------------------------------------
LAB <- list(
  en = c(plants = "Aquatic plants", trees = "Riparian trees", ept = "Mayflies, stoneflies & caddisflies", rheofish = "Flow-loving fish (trout, grayling)", pioneers = "Pioneer amphibians (e.g. yellow-bellied toad)", dragonflies = "Dragonflies", invertebrates = "Aquatic invertebrates",
         fish = "Fish & crayfish", amphibians = "Amphibians", waterbirds = "Waterbirds",
         bats = "Bat activity", nitrate = "Nitrate", phosphate = "Phosphate", doc = "Dissolved organic carbon"),
  fr = c(plants = "Plantes aquatiques", trees = "Arbres riverains", ept = "Éphémères, plécoptères et trichoptères", rheofish = "Poissons d'eau courante (truite, ombre)", pioneers = "Amphibiens pionniers (p. ex. sonneur à ventre jaune)", dragonflies = "Libellules", invertebrates = "Invertébrés aquatiques",
         fish = "Poissons et écrevisses", amphibians = "Amphibiens", waterbirds = "Oiseaux d'eau",
         bats = "Activité des chauves-souris", nitrate = "Nitrate", phosphate = "Phosphate",
         doc = "Carbone organique dissous"),
  de = c(plants = "Wasserpflanzen", trees = "Ufergehölze", ept = "Eintags-, Stein- und Köcherfliegen", rheofish = "Strömungsliebende Fische (Forelle, Äsche)", pioneers = "Pionier-Amphibien (z. B. Gelbbauchunke)", dragonflies = "Libellen", invertebrates = "Wasserwirbellose",
         fish = "Fische und Krebse", amphibians = "Amphibien", waterbirds = "Wasservögel",
         bats = "Fledermausaktivität", nitrate = "Nitrat", phosphate = "Phosphat",
         doc = "Gelöster organischer Kohlenstoff"),
  it = c(plants = "Piante acquatiche", trees = "Alberi ripariali", ept = "Efemerotteri, plecotteri e tricotteri", rheofish = "Pesci d'acqua corrente (trota, temolo)", pioneers = "Anfibi pionieri (es. ululone dal ventre giallo)", dragonflies = "Libellule", invertebrates = "Invertebrati acquatici",
         fish = "Pesci e gamberi", amphibians = "Anfibi", waterbirds = "Uccelli acquatici",
         bats = "Attività dei pipistrelli", nitrate = "Nitrato", phosphate = "Fosfato",
         doc = "Carbonio organico disciolto"))

MEASURE <- list(
  en = c(bio = "species per 100 m reach", bats = "bat passes per night", trees = "live trees per 100 m reach", nut = "concentration in the stream"),
  fr = c(bio = "espèces par tronçon de 100 m", bats = "passages de chauves-souris par nuit", trees = "arbres vivants par tronçon de 100 m", nut = "concentration dans le cours d'eau"),
  de = c(bio = "Arten pro 100-m-Abschnitt", bats = "Fledermausdurchflüge pro Nacht", trees = "lebende Bäume pro 100-m-Abschnitt", nut = "Konzentration im Bach"),
  it = c(bio = "specie per tratto di 100 m", bats = "passaggi di pipistrelli per notte", trees = "alberi vivi per tratto di 100 m", nut = "concentrazione nel corso d'acqua"))

TX <- list(
  en = list(
    title = "Beaver's effects in Switzerland", tab_map = "Map", tab_model = "Model", tab_refs = "References",
    language = "Language", choose = "What changes with beavers?",
    biodiversity = "Biodiversity", nutrients = "Nutrients",
    warning = "The values on this map are derived from effect sizes reported in published scientific studies.", warn_link = "Click here to check the references.",
    vb_median = "Median change across floodplains", vb_up = "Floodplains with a likely increase",
    vb_down = "Floodplains with a likely decrease", vb_prob = "probability ≥ 95%", unclear = "floodplains without a clear effect",
    of = "of", legend = "% change<br>beaver vs control",
    map_help = "Each circle is a floodplain where beavers could build dams; its size shows the potential beaver wetland and its colour the estimated change in the beaver reach compared with a control reach. Zoom in to see the modelled flooded area (blue outlines).",
    popup_fp = "Site", popup_area15 = "Potential wetland (1.5 m dams)", popup_area05 = "Flooded at 0.5 m dams",
    popup_change = "Estimated change", popup_ci = "90% interval", popup_p = "Probability of an increase",
    source = "Source code", synthetic = "synthetic data"),
  fr = list(
    title = "Beaver's effects in Switzerland", tab_map = "Carte", tab_model = "Modèle", tab_refs = "Références",
    language = "Langue", choose = "Qu'est-ce qui change avec le castor ?",
    biodiversity = "Biodiversité", nutrients = "Nutriments",
    warning = "Les valeurs de cette carte sont dérivées d'effets rapportés dans des études scientifiques publiées.", warn_link = "Cliquez ici pour consulter les références.",
    vb_median = "Variation médiane", vb_up = "Plaines avec hausse probable",
    vb_down = "Plaines avec baisse probable", vb_prob = "probabilité ≥ 95 %", unclear = "plaines sans effet net",
    of = "sur", legend = "% de variation<br>castor vs témoin",
    map_help = "Chaque cercle est une plaine alluviale où le castor pourrait construire des barrages ; sa taille indique la zone humide potentielle et sa couleur la variation estimée dans le tronçon à castor par rapport à un tronçon témoin. Zoomez pour voir la surface inondée modélisée (contours bleus).",
    popup_fp = "Site", popup_area15 = "Zone humide potentielle (barrages de 1,5 m)", popup_area05 = "Inondé avec des barrages de 0,5 m",
    popup_change = "Variation estimée", popup_ci = "Intervalle à 90 %", popup_p = "Probabilité d'une hausse",
    source = "Code source", synthetic = "données synthétiques"),
  de = list(
    title = "Beaver's effects in Switzerland", tab_map = "Karte", tab_model = "Modell", tab_refs = "Literatur",
    language = "Sprache", choose = "Was verändert sich mit dem Biber?",
    biodiversity = "Biodiversität", nutrients = "Nährstoffe",
    warning = "Die Werte auf dieser Karte beruhen auf Effektstärken aus publizierten wissenschaftlichen Studien.", warn_link = "Hier klicken, um die Literatur zu prüfen.",
    vb_median = "Mittlere Veränderung (Median)", vb_up = "Auen mit wahrscheinlicher Zunahme",
    vb_down = "Auen mit wahrscheinlicher Abnahme", vb_prob = "Wahrscheinlichkeit ≥ 95 %", unclear = "Auen ohne klaren Effekt",
    of = "von", legend = "% Veränderung<br>Biber vs Kontrolle",
    map_help = "Jeder Kreis ist eine Aue, in der Biber Dämme bauen könnten; die Grösse zeigt die potenzielle Biberaue, die Farbe die geschätzte Veränderung in der Revierstrecke gegenüber einer Kontrollstrecke. Hineinzoomen zeigt die modellierte Überflutungsfläche (blaue Umrisse).",
    popup_fp = "Standort", popup_area15 = "Potenzielle Biberaue (1,5-m-Dämme)", popup_area05 = "Überflutet bei 0,5-m-Dämmen",
    popup_change = "Geschätzte Veränderung", popup_ci = "90-%-Intervall", popup_p = "Wahrscheinlichkeit einer Zunahme",
    source = "Quellcode", synthetic = "synthetische Daten"),
  it = list(
    title = "Beaver's effects in Switzerland", tab_map = "Mappa", tab_model = "Modello", tab_refs = "Bibliografia",
    language = "Lingua", choose = "Che cosa cambia con il castoro?",
    biodiversity = "Biodiversità", nutrients = "Nutrienti",
    warning = "I valori di questa mappa derivano da effetti riportati in studi scientifici pubblicati.", warn_link = "Clicca qui per consultare la bibliografia.",
    vb_median = "Variazione mediana", vb_up = "Pianure con aumento probabile",
    vb_down = "Pianure con diminuzione probabile", vb_prob = "probabilità ≥ 95%", unclear = "pianure senza un effetto chiaro",
    of = "su", legend = "% di variazione<br>castoro vs controllo",
    map_help = "Ogni cerchio è una pianura alluvionale dove il castoro potrebbe costruire dighe; la dimensione indica la zona umida potenziale e il colore la variazione stimata nel tratto con il castoro rispetto a un tratto di controllo. Ingrandisci per vedere l'area allagata modellata (contorni blu).",
    popup_fp = "Sito", popup_area15 = "Zona umida potenziale (dighe di 1,5 m)", popup_area05 = "Allagata con dighe di 0,5 m",
    popup_change = "Variazione stimata", popup_ci = "Intervallo al 90%", popup_p = "Probabilità di un aumento",
    source = "Codice sorgente", synthetic = "dati sintetici"))

# ---- Model tab text (with MathJax) ------------------------------------------------
EQ <- "
$$\\log \\mu_{ij} = \\alpha + f(\\mathbf{s}_j) + u_j + B_{ij}\\,\\delta_j,\\qquad
\\delta_j = \\beta_0 + \\beta_A A_j + \\beta_S S_j + \\beta_E E_j + \\varepsilon_j$$
$$y_{ij} \\sim \\mathrm{NegBinomial}(\\mu_{ij}, \\phi)\\ \\text{(@COUNTS@)},\\qquad
y_{ij} \\sim \\mathrm{LogNormal}(\\log \\mu_{ij}, \\sigma)\\ \\text{(@CONCS@)}$$
$$u_j \\sim \\mathrm{Normal}(0, \\tau),\\quad \\varepsilon_j \\sim \\mathrm{Normal}(0, \\sigma_\\delta),\\qquad f \\sim \\mathrm{GP}\\!\\left(0,\\ \\sigma_f^2 \\exp\\!\\left(-\\tfrac{\\lVert \\mathbf{s}-\\mathbf{s}'\\rVert^2}{2\\ell^2}\\right)\\right),\\qquad
\\Delta_j = 100\\,\\left(e^{\\delta_j} - 1\\right)\\%$$"

EQ_LAB <- list(en = c("counts", "concentrations"), fr = c("comptages", "concentrations"),
               de = c("Zählungen", "Konzentrationen"), it = c("conteggi", "concentrazioni"))
eq_for <- function(lang) sub("@CONCS@", EQ_LAB[[lang]][2], sub("@COUNTS@", EQ_LAB[[lang]][1], EQ, fixed = TRUE), fixed = TRUE)

PRIORS <- "
$$\\alpha \\sim \\mathrm{Normal}(\\log y_0,\\ 1),\\quad \\beta_0 \\sim \\mathrm{Normal}(m_{\\text{lit}},\\ s_{\\text{lit}}),\\quad
\\beta_A, \\beta_S, \\beta_E \\sim \\mathrm{Normal}(0,\\ 0.25)$$
$$\\tau \\sim \\mathrm{Exp}(3),\\quad \\sigma_\\delta \\sim \\mathrm{Exp}(2),\\quad \\sigma_f \\sim \\mathrm{Exp}(3),\\quad \\ell \\sim \\mathrm{InvGamma}(4,\\ 2),\\quad
1/\\sqrt{\\phi} \\sim \\mathrm{Normal}^{+}(0,\\ 0.5),\\quad \\sigma \\sim \\mathrm{Exp}(2)$$"

MODEL_TXT <- list(
  en = list(
    h_what = "What is real, what is simulated",
    what = "The 250 floodplains are a random sample of the Biber-Auenmodell (Dennis et al. 2023, 2024): reaches where beavers are likely to build dams, and the area their ponds would flood behind 0.5 m and 1.5 m dams. All responses are synthetic. For each variable I simulated a control reach and a beaver reach per floodplain, using effect sizes from the literature (table below), then fitted the model to these simulated data. The map therefore shows what such an analysis could look like, not real results.",
    h_win = "Winners and losers", win = "Beavers do not raise biodiversity everywhere, or for every group. A dam turns flowing water into still water, opens the canopy and floods the banks. Still-water species gain (aquatic plants, dragonflies, amphibians, waterbirds), but flowing-water specialists lose: mayflies, stoneflies and caddisflies (−72% richness in a meta-analysis, Hoffman et al. 2026) and flow-loving fish such as trout and grayling, whose movement dams can block and whose spawning gravel silts up (Kemp et al. 2012). Pioneer amphibians of bare, temporary pools are rarer in beaver ponds (Dalbeck et al. 2020), and riparian trees are felled or drowned (Stringer & Gaywood 2016). Effects also differ between sites: in the model, \\(\\varepsilon_j\\) gives each floodplain its own beaver effect (spread \\(\\sigma_\\delta\\)), so on the map some floodplains show no clear effect, or the opposite one. Each reach is surveyed twice, which separates survey noise from real differences between sites. The species pool of a whole stream usually still grows, because beaver reaches add new habitats next to the flowing ones (Tinner 2024; Willby et al. 2018).",
    h_model = "Model", model = "For reach \\(i\\) (control \\(B_{ij}=0\\) or beaver \\(B_{ij}=1\\)) in floodplain \\(j\\):",
    terms = "\\(A_j\\): size of the potential beaver wetland (log area at 1.5 m dams); \\(S_j\\): share of it already flooded by 0.5 m dams (how readily the floodplain wets); \\(E_j\\): elongation of the wetland (narrow strip vs compact basin). All three are standardised and come from the floodplain model. \\(f\\) is a spatial Gaussian process over the floodplain coordinates \\(\\mathbf{s}_j\\), approximated with 100 Hilbert-space basis functions (Riutort-Mayol et al. 2023); \\(u_j\\) is a floodplain effect shared by the two reaches. \\(\\Delta_j\\) is the beaver effect shown on the map.",
    h_priors = "Priors", priors = "\\(y_0\\) is a typical value in a control reach. The prior on the average beaver effect \\(\\beta_0\\) is centred on the literature value \\(m_{\\text{lit}}\\) (table). The three modifiers start neutral, centred on zero.",
    h_table = "Expected relationships and their sources", col_var = "Response", col_prior = "Prior for β₀ (×)",
    col_mod = "Expected modifiers", col_src = "Main sources",
    h_fit = "Parameter recovery for the selected variable",
    fit = "Posterior 90% intervals (black), prior 90% intervals (grey) and the value used to simulate the data (red ×). β_A, β_S and β_E show how the beaver effect changes with wetland size, ease of flooding and elongation.",
    h_soft = "Software", soft = "The model is written in Stan and fitted with rstan (4 chains × 1000 draws after warm-up). The dashboard runs R in your browser with shinylive.",
    diag = "Sampler diagnostics", col_div = "Divergences", col_rhat = "max R̂", col_ess = "min ESS"),
  fr = list(
    h_what = "Ce qui est réel, ce qui est simulé",
    what = "Les 250 plaines alluviales sont un échantillon aléatoire du modèle Castor-plaines alluviales (Dennis et al. 2023, 2024) : des tronçons où le castor construirait probablement des barrages, et la surface que ses étangs inonderaient derrière des barrages de 0,5 m et 1,5 m. Toutes les réponses sont synthétiques. Pour chaque variable, j'ai simulé un tronçon témoin et un tronçon à castor par plaine, avec des effets tirés de la littérature (tableau ci-dessous), puis ajusté le modèle à ces données simulées. La carte montre donc à quoi pourrait ressembler une telle analyse, pas des résultats réels.",
    h_win = "Gagnants et perdants", win = "Le castor n'augmente pas la biodiversité partout, ni pour tous les groupes. Un barrage transforme l'eau courante en eau calme, ouvre la canopée et inonde les berges. Les espèces d'eau calme y gagnent (plantes aquatiques, libellules, amphibiens, oiseaux d'eau), mais les spécialistes des eaux courantes y perdent : éphémères, plécoptères et trichoptères (−72 % de richesse dans une méta-analyse, Hoffman et al. 2026) et poissons d'eau courante comme la truite et l'ombre, dont les barrages peuvent bloquer les déplacements et colmater les frayères (Kemp et al. 2012). Les amphibiens pionniers des mares nues et temporaires sont plus rares dans les étangs de castor (Dalbeck et al. 2020), et les arbres riverains sont abattus ou noyés (Stringer & Gaywood 2016). Les effets varient aussi d'un site à l'autre : dans le modèle, \\(\\varepsilon_j\\) donne à chaque plaine son propre effet du castor (dispersion \\(\\sigma_\\delta\\)) ; sur la carte, certaines plaines n'ont donc pas d'effet net, voire l'effet inverse. Chaque tronçon est relevé deux fois, ce qui sépare le bruit de relevé des vraies différences entre sites. Le pool d'espèces d'un cours d'eau entier augmente en général quand même, car les tronçons à castor ajoutent de nouveaux habitats à côté des tronçons courants (Tinner 2024 ; Willby et al. 2018).",
    h_model = "Modèle", model = "Pour le tronçon \\(i\\) (témoin \\(B_{ij}=0\\) ou castor \\(B_{ij}=1\\)) de la plaine \\(j\\) :",
    terms = "\\(A_j\\) : taille de la zone humide potentielle (log de la surface avec des barrages de 1,5 m) ; \\(S_j\\) : part déjà inondée avec des barrages de 0,5 m (facilité d'inondation) ; \\(E_j\\) : allongement de la zone humide (bande étroite ou bassin compact). Les trois sont standardisés et proviennent du modèle de plaines alluviales. \\(f\\) est un processus gaussien spatial sur les coordonnées \\(\\mathbf{s}_j\\), approché par 100 fonctions de base (Riutort-Mayol et al. 2023) ; \\(u_j\\) est un effet de plaine commun aux deux tronçons. \\(\\Delta_j\\) est l'effet du castor affiché sur la carte.",
    h_priors = "Lois a priori", priors = "\\(y_0\\) est une valeur typique dans un tronçon témoin. La loi a priori de l'effet moyen du castor \\(\\beta_0\\) est centrée sur la valeur de la littérature \\(m_{\\text{lit}}\\) (tableau). Les trois modificateurs partent neutres, centrés sur zéro.",
    h_table = "Relations attendues et sources", col_var = "Réponse", col_prior = "A priori pour β₀ (×)",
    col_mod = "Modificateurs attendus", col_src = "Sources principales",
    h_fit = "Récupération des paramètres pour la variable choisie",
    fit = "Intervalles a posteriori à 90 % (noir), intervalles a priori à 90 % (gris) et valeur utilisée pour simuler les données (× rouge). β_A, β_S et β_E indiquent comment l'effet du castor varie avec la taille de la zone humide, la facilité d'inondation et l'allongement.",
    h_soft = "Logiciels", soft = "Le modèle est écrit en Stan et ajusté avec rstan (4 chaînes × 1000 tirages après la phase de chauffe). Le tableau de bord exécute R dans votre navigateur avec shinylive.",
    diag = "Diagnostics de l'échantillonneur", col_div = "Divergences", col_rhat = "R̂ max", col_ess = "ESS min"),
  de = list(
    h_what = "Was ist real, was ist simuliert",
    what = "Die 250 Auen sind eine Zufallsstichprobe aus dem Biber-Auenmodell (Dennis et al. 2023, 2024): Abschnitte, an denen Biber wahrscheinlich Dämme bauen, und die Fläche, die ihre Teiche hinter 0,5 m und 1,5 m hohen Dämmen überfluten würden. Alle Antwortgrössen sind synthetisch. Für jede Variable habe ich pro Aue eine Kontroll- und eine Revierstrecke simuliert, mit Effektstärken aus der Literatur (Tabelle unten), und das Modell an diese simulierten Daten angepasst. Die Karte zeigt also, wie eine solche Analyse aussehen könnte, nicht reale Ergebnisse.",
    h_win = "Gewinner und Verlierer", win = "Biber erhöhen die Biodiversität nicht überall und nicht für jede Gruppe. Ein Damm macht aus fliessendem Wasser stehendes, lichtet das Kronendach und überflutet die Ufer. Arten stehender Gewässer gewinnen (Wasserpflanzen, Libellen, Amphibien, Wasservögel), Fliessgewässer-Spezialisten verlieren: Eintags-, Stein- und Köcherfliegen (−72 % Artenzahl in einer Meta-Analyse, Hoffman et al. 2026) und strömungsliebende Fische wie Forelle und Äsche, deren Wanderung Dämme blockieren und deren Laichkies verschlammen kann (Kemp et al. 2012). Pionier-Amphibien kahler, temporärer Tümpel sind in Biberteichen seltener (Dalbeck et al. 2020), und Ufergehölze werden gefällt oder ertränkt (Stringer & Gaywood 2016). Die Effekte unterscheiden sich auch zwischen Standorten: Im Modell gibt \\(\\varepsilon_j\\) jeder Aue ihren eigenen Bibereffekt (Streuung \\(\\sigma_\\delta\\)); auf der Karte zeigen manche Auen daher keinen klaren oder sogar den umgekehrten Effekt. Jede Strecke wird zweimal aufgenommen, was Aufnahmerauschen von echten Unterschieden zwischen Standorten trennt. Der Artenpool eines ganzen Bachs wächst meist trotzdem, weil Revierstrecken neue Lebensräume neben den fliessenden schaffen (Tinner 2024; Willby et al. 2018).",
    h_model = "Modell", model = "Für Strecke \\(i\\) (Kontrolle \\(B_{ij}=0\\) oder Revier \\(B_{ij}=1\\)) in Aue \\(j\\):",
    terms = "\\(A_j\\): Grösse der potenziellen Biberaue (log Fläche bei 1,5-m-Dämmen); \\(S_j\\): Anteil, der schon bei 0,5-m-Dämmen überflutet ist (wie leicht die Aue vernässt); \\(E_j\\): Langgestrecktheit der Aue (schmales Band oder kompaktes Becken). Alle drei sind standardisiert und stammen aus dem Auenmodell. \\(f\\) ist ein räumlicher Gauss-Prozess über die Koordinaten \\(\\mathbf{s}_j\\), angenähert mit 100 Basisfunktionen (Riutort-Mayol et al. 2023); \\(u_j\\) ist ein Aueneffekt, den beide Strecken teilen. \\(\\Delta_j\\) ist der Bibereffekt auf der Karte.",
    h_priors = "Priors", priors = "\\(y_0\\) ist ein typischer Wert in einer Kontrollstrecke. Der Prior für den mittleren Bibereffekt \\(\\beta_0\\) ist auf den Literaturwert \\(m_{\\text{lit}}\\) zentriert (Tabelle). Die drei Modifikatoren starten neutral, zentriert auf null.",
    h_table = "Erwartete Zusammenhänge und Quellen", col_var = "Antwortgrösse", col_prior = "Prior für β₀ (×)",
    col_mod = "Erwartete Modifikatoren", col_src = "Hauptquellen",
    h_fit = "Parameterschätzung für die gewählte Variable",
    fit = "90-%-Posterior-Intervalle (schwarz), 90-%-Prior-Intervalle (grau) und der für die Simulation verwendete Wert (rotes ×). β_A, β_S und β_E zeigen, wie sich der Bibereffekt mit Auengrösse, Vernässbarkeit und Langgestrecktheit ändert.",
    h_soft = "Software", soft = "Das Modell ist in Stan geschrieben und mit rstan angepasst (4 Ketten × 1000 Ziehungen nach dem Warm-up). Das Dashboard führt R mit shinylive in Ihrem Browser aus.",
    diag = "Sampler-Diagnostik", col_div = "Divergenzen", col_rhat = "max R̂", col_ess = "min ESS"),
  it = list(
    h_what = "Che cosa è reale, che cosa è simulato",
    what = "Le 250 pianure alluvionali sono un campione casuale del modello golene del castoro (Dennis et al. 2023, 2024): tratti dove il castoro costruirebbe probabilmente dighe, e l'area che i suoi stagni allagherebbero dietro dighe di 0,5 m e 1,5 m. Tutte le risposte sono sintetiche. Per ogni variabile ho simulato un tratto di controllo e un tratto con il castoro per pianura, con effetti tratti dalla letteratura (tabella sotto), poi ho adattato il modello a questi dati simulati. La mappa mostra quindi come potrebbe apparire un'analisi del genere, non risultati reali.",
    h_win = "Vincitori e perdenti", win = "Il castoro non aumenta la biodiversità ovunque, né per ogni gruppo. Una diga trasforma l'acqua corrente in acqua ferma, apre la chioma e allaga le rive. Le specie d'acqua ferma ne traggono vantaggio (piante acquatiche, libellule, anfibi, uccelli acquatici), ma gli specialisti delle acque correnti perdono: efemerotteri, plecotteri e tricotteri (−72% di ricchezza in una meta-analisi, Hoffman et al. 2026) e pesci d'acqua corrente come trota e temolo, i cui spostamenti le dighe possono bloccare e la cui ghiaia di frega può colmatarsi (Kemp et al. 2012). Gli anfibi pionieri delle pozze nude e temporanee sono più rari negli stagni di castoro (Dalbeck et al. 2020) e gli alberi ripariali vengono abbattuti o annegati (Stringer & Gaywood 2016). Gli effetti cambiano anche da un sito all'altro: nel modello, \\(\\varepsilon_j\\) dà a ogni pianura il proprio effetto del castoro (dispersione \\(\\sigma_\\delta\\)), quindi sulla mappa alcune pianure non mostrano un effetto chiaro, o mostrano quello opposto. Ogni tratto è rilevato due volte, il che separa il rumore di rilevamento dalle vere differenze tra siti. Il pool di specie di un intero corso d'acqua di solito cresce comunque, perché i tratti con il castoro aggiungono nuovi habitat accanto a quelli correnti (Tinner 2024; Willby et al. 2018).",
    h_model = "Modello", model = "Per il tratto \\(i\\) (controllo \\(B_{ij}=0\\) o castoro \\(B_{ij}=1\\)) nella pianura \\(j\\):",
    terms = "\\(A_j\\): dimensione della zona umida potenziale (log dell'area con dighe di 1,5 m); \\(S_j\\): quota già allagata con dighe di 0,5 m (facilità di allagamento); \\(E_j\\): allungamento della zona umida (striscia stretta o bacino compatto). Tutti e tre sono standardizzati e provengono dal modello delle golene. \\(f\\) è un processo gaussiano spaziale sulle coordinate \\(\\mathbf{s}_j\\), approssimato con 100 funzioni di base (Riutort-Mayol et al. 2023); \\(u_j\\) è un effetto della pianura comune ai due tratti. \\(\\Delta_j\\) è l'effetto del castoro mostrato sulla mappa.",
    h_priors = "Prior", priors = "\\(y_0\\) è un valore tipico in un tratto di controllo. Il prior dell'effetto medio del castoro \\(\\beta_0\\) è centrato sul valore della letteratura \\(m_{\\text{lit}}\\) (tabella). I tre modificatori partono neutri, centrati sullo zero.",
    h_table = "Relazioni attese e fonti", col_var = "Risposta", col_prior = "Prior per β₀ (×)",
    col_mod = "Modificatori attesi", col_src = "Fonti principali",
    h_fit = "Recupero dei parametri per la variabile scelta",
    fit = "Intervalli a posteriori al 90% (nero), intervalli a priori al 90% (grigio) e valore usato per simulare i dati (× rossa). β_A, β_S e β_E mostrano come l'effetto del castoro cambia con la dimensione della zona umida, la facilità di allagamento e l'allungamento.",
    h_soft = "Software", soft = "Il modello è scritto in Stan e adattato con rstan (4 catene × 1000 estrazioni dopo il riscaldamento). La dashboard esegue R nel tuo browser con shinylive.",
    diag = "Diagnostica del campionatore", col_div = "Divergenze", col_rhat = "R̂ max", col_ess = "ESS min"))

# Expected relationships (simulation truth = literature) and sources, per response.
# mods: sign of beta_A, beta_S, beta_E used in the simulation (+, -, 0)
HYP <- data.frame(
  key = VARS$key,
  factor = c("3.1", "0.7", "2.3", "1.1 (n.s.)", "0.28", "2.1", "0.8", "1.2", "0.6", "1.5", "1.6", "0.8", "1.0", "1.2"),
  mods = c("A+  S+  E−", "A−", "A+  S+", "A−", "A−  S−", "A+  S−", "A−", "A+  S+", "S−", "A+  E−", "A+", "A−  S−", "0", "A+"),
  src = c("Minnig et al. 2024; Law et al. 2017; Willby et al. 2018; Wright et al. 2002",
          "Stringer & Gaywood 2016 (aspen lost near ponds); d'Epagnier 2023 (woody biomass declines); Rosell & Campbell-Palmer 2022",
          "Minnig et al. 2024",
          "Minnig et al. 2024; Tinner 2024 (stream-wide taxa ×2); Washko et al. 2022; Hoffman et al. 2026",
          "Hoffman et al. 2026 (−72% EPT richness); Washko et al. 2022 (lotic reaches richer in 8 of 15 studies)",
          "Minnig et al. 2024; Kemp et al. 2012; Ecke et al. 2017",
          "Kemp et al. 2012 (dams block movement, silt up spawning gravel); Ecke et al. 2017; Brazier et al. 2021",
          "Minnig et al. 2024; Dalbeck & Weinberg 2009; Dalbeck et al. 2007, 2020",
          "Dalbeck et al. 2020 (pioneer species under-represented in beaver ponds)",
          "Nummi & Holopainen 2014; Stringer & Gaywood 2016",
          "Moser et al. 2025; Ciechanowski et al. 2011",
          "Berger 2023 (Swiss: −28% in summer); Brazier et al. 2021; Puttock et al. 2017; Lazar et al. 2015; Dewey et al. 2022",
          "Ecke et al. 2017 (young ponds release P, old ones retain it); Brazier et al. 2021",
          "Berger 2023 (Swiss: +38% in summer, +10% in winter); Puttock et al. 2017; Ecke et al. 2017; d'Epagnier 2023"))

REFS <- list(
  floodplain = list(
    en = "Floodplain model (the real data used here)", fr = "Modèle de plaines alluviales (données réelles utilisées)",
    de = "Biber-Auenmodell (die hier verwendeten realen Daten)", it = "Modello delle golene (i dati reali usati qui)",
    items = c(
      "Dennis M, Angst C, Larsen JR, Rey E, Larsen A (2024). A national scale floodplain model revealing channel gradient as a key determinant of beaver dam occurrence and inundation potential can anticipate land-use based opportunities and conflicts for river restoration. <i>Global Ecology and Conservation</i> 56: e03304. <a href='https://doi.org/10.1016/j.gecco.2024.e03304' target='_blank'>doi:10.1016/j.gecco.2024.e03304</a>",
      "Dennis M, Larsen A, Larsen J, Rey E, Wotruba L, Angst C (2023). Ein umfassendes Biber-Auenmodell für die Schweiz. WSL, Birmensdorf. CC BY 4.0. <a href='https://doi.org/10.55419/wsl:32044' target='_blank'>doi:10.55419/wsl:32044</a>",
      "info fauna – Nationale Biberfachstelle (2025). «Biber-Auenmodell»: Anleitung zu dessen Verwendung. Neuchâtel.",
      "Angst C, Auberson C, Nienhuis C (2023). Recensement 2022 du castor en Suisse et au Liechtenstein. info fauna & Fornat AG.")),
  swiss = list(
    en = "Swiss studies of beaver effects", fr = "Études suisses sur les effets du castor",
    de = "Schweizer Studien zu Bibereffekten", it = "Studi svizzeri sugli effetti del castoro",
    items = c(
      "Minnig S, Polli T, Krieg R, Lüscher B, Küry D, Kreienbühl T, Jacob G (2024). Expert:innenbericht: Einfluss des Bibers auf die Biodiversität – eine Meta-Analyse. Genossenschaft umweltbildner.ch, Bern. 156 pp. <a href='https://www.infofauna.ch/sites/default/files/files/publications/minnig-et-al._2024_expertinnenbericht-einfluss-des-bibers-auf-die-biodiversitat-eine-meta-analyse_0.pdf' target='_blank'>PDF</a> — 16 paired beaver/control reaches on the Swiss Plateau; species richness ×2.58 overall (macrophytes ×3.1, dragonflies ×2.3, fish & crayfish ×2.1, amphibians ×1.2, macrozoobenthos ×1.1 n.s.); pond size has a positive effect.",
      "Moser V, Capitani L, Zehnder L, Hürbin A, Obrist MK, Ecker K, Boch S, Minnig S, Angst C, Pomati F, Risch AC (2025). Habitat heterogeneity and food availability in beaver-engineered streams foster bat richness, activity and feeding. <i>Journal of Animal Ecology</i> 94: 2403–2420. <a href='https://doi.org/10.1111/1365-2656.70136' target='_blank'>doi:10.1111/1365-2656.70136</a> — bat activity ×1.6, feeding ×2.3.")),
  bio = list(
    en = "Biodiversity", fr = "Biodiversité", de = "Biodiversität", it = "Biodiversità",
    items = c(
      "Stringer AP, Gaywood MJ (2016). The impacts of beavers <i>Castor</i> spp. on biodiversity and the ecological basis for their reintroduction to Scotland, UK. <i>Mammal Review</i> 46: 270–283. <a href='https://doi.org/10.1111/mam.12068' target='_blank'>doi:10.1111/mam.12068</a>",
      "Law A, Gaywood MJ, Jones KC, Ramsay P, Willby NJ (2017). Using ecosystem engineers as tools in habitat restoration and rewilding: beaver and wetlands. <i>Science of the Total Environment</i> 605–606: 1021–1030. <a href='https://doi.org/10.1016/j.scitotenv.2017.06.173' target='_blank'>doi:10.1016/j.scitotenv.2017.06.173</a> — plant richness per plot +46% after 12 years.",
      "Willby NJ, Law A, Levanoni O, Foster G, Ecke F (2018). Rewilding wetlands: beaver as agents of within-habitat heterogeneity and the responses of contrasting biota. <i>Phil. Trans. R. Soc. B</i> 373: 20170444. <a href='https://doi.org/10.1098/rstb.2017.0444' target='_blank'>doi:10.1098/rstb.2017.0444</a>",
      "Wright JP, Jones CG, Flecker AS (2002). An ecosystem engineer, the beaver, increases species richness at the landscape scale. <i>Oecologia</i> 132: 96–101. <a href='https://doi.org/10.1007/s00442-002-0929-1' target='_blank'>doi:10.1007/s00442-002-0929-1</a>",
      "Washko S, Willby N, Law A (2022). How beavers affect riverine aquatic macroinvertebrates: a review. <i>PeerJ</i> 10: e13180. <a href='https://doi.org/10.7717/peerj.13180' target='_blank'>doi:10.7717/peerj.13180</a>",
      "Hoffman TD, Wooster DE, DeBano SJ, Arismendi I (2026). Managing expectations in nature-based restoration: macroinvertebrate responses to beavers and beaver dam analogs. <i>Freshwater Science</i> 45: 624–636. <a href='https://doi.org/10.1086/743689' target='_blank'>doi:10.1086/743689</a> — reach-scale richness −25%, EPT −72%.",
      "Kemp PS, Worthington TA, Langford TEL, Tree ARJ, Gaywood MJ (2012). Qualitative and quantitative effects of reintroduced beavers on stream fish. <i>Fish and Fisheries</i> 13: 158–181. <a href='https://doi.org/10.1111/j.1467-2979.2011.00421.x' target='_blank'>doi:10.1111/j.1467-2979.2011.00421.x</a>",
      "Dalbeck L, Weinberg K (2009). Artificial ponds: a substitute for natural beaver ponds in a Central European highland (Eifel, Germany)? <i>Hydrobiologia</i> 630: 49–62. <a href='https://doi.org/10.1007/s10750-009-9779-8' target='_blank'>doi:10.1007/s10750-009-9779-8</a> — 4.8 vs 3.6 amphibian species.",
      "Dalbeck L, Lüscher B, Ohlhoff D (2007). Beaver ponds as habitat of amphibian communities in a central European highland. <i>Amphibia-Reptilia</i> 28: 493–501. <a href='https://doi.org/10.1163/156853807782152561' target='_blank'>doi:10.1163/156853807782152561</a>",
      "Dalbeck L, Hachtel M, Campbell-Palmer R (2020). A review of the influence of beaver <i>Castor fiber</i> on amphibian assemblages in the floodplains of European temperate streams and rivers. <i>Herpetological Journal</i> 30: 134–145. <a href='https://www.thebhs.org/publications/the-herpetological-journal/volume-30-number-3-july-2020/3116-03-a-review-of-the-influence-of-beaver-i-castor-fiber-i-on-amphibian-assemblages-in-the-floodplains-of-european-temperate-streams-and-rivers' target='_blank'>link</a>",
      "Nummi P, Holopainen S (2014). Whole-community facilitation by beaver: ecosystem engineer increases waterbird diversity. <i>Aquatic Conservation</i> 24: 623–633. <a href='https://doi.org/10.1002/aqc.2437' target='_blank'>doi:10.1002/aqc.2437</a>",
      "Ciechanowski M, Kubic W, Rynkiewicz A, Zwolicki A (2011). Reintroduction of beavers <i>Castor fiber</i> may improve habitat quality for vespertilionid bats foraging in small river valleys. <i>European Journal of Wildlife Research</i> 57: 737–747. <a href='https://doi.org/10.1007/s10344-010-0481-y' target='_blank'>doi:10.1007/s10344-010-0481-y</a>")),
  nut = list(
    en = "Nutrients, carbon and hydrology", fr = "Nutriments, carbone et hydrologie",
    de = "Nährstoffe, Kohlenstoff und Hydrologie", it = "Nutrienti, carbonio e idrologia",
    items = c(
      "Ecke F, Levanoni O, Audet J, Carlson P, Eklöf K, Hartman G, McKie B, Ledesma J, Segersten J, Truchy A, Futter M (2017). Meta-analysis of environmental effects of beaver in relation to artificial dams. <i>Environmental Research Letters</i> 12: 113002. <a href='https://doi.org/10.1088/1748-9326/aa8979' target='_blank'>doi:10.1088/1748-9326/aa8979</a> — young ponds release phosphorus, older ones tend to retain it.",
      "Puttock A, Graham HA, Cunliffe AM, Elliott M, Brazier RE (2017). Eurasian beaver activity increases water storage, attenuates flow and mitigates diffuse pollution from intensively-managed grasslands. <i>Science of the Total Environment</i> 576: 430–443. <a href='https://doi.org/10.1016/j.scitotenv.2016.10.122' target='_blank'>doi:10.1016/j.scitotenv.2016.10.122</a> — lower N and P, higher DOC downstream.",
      "Lazar JG, Addy K, Gold AJ, Groffman PM, McKinney RA, Kellogg DQ (2015). Beaver ponds: resurgent nitrogen sinks for rural watersheds in the northeastern United States. <i>Journal of Environmental Quality</i> 44: 1684–1693. <a href='https://doi.org/10.2134/jeq2014.12.0540' target='_blank'>doi:10.2134/jeq2014.12.0540</a> — ponds may remove 5–45% of watershed nitrate.",
      "Larsen A, Larsen JR, Lane SN (2021). Dam builders and their works: beaver influences on the structure and function of river corridor hydrology, geomorphology, biogeochemistry and ecosystems. <i>Earth-Science Reviews</i> 218: 103623. <a href='https://doi.org/10.1016/j.earscirev.2021.103623' target='_blank'>doi:10.1016/j.earscirev.2021.103623</a>",
      "Brazier RE, Puttock A, Graham HA, Auster RE, Davies KH, Brown CML (2021). Beaver: nature's ecosystem engineers. <i>WIREs Water</i> 8: e1494. <a href='https://doi.org/10.1002/wat2.1494' target='_blank'>doi:10.1002/wat2.1494</a>")),
  stats = list(
    en = "Statistics and software", fr = "Statistiques et logiciels", de = "Statistik und Software", it = "Statistica e software",
    items = c(
      "Stan Development Team. Stan: a probabilistic programming language; and RStan, the R interface to Stan. <a href='https://mc-stan.org' target='_blank'>mc-stan.org</a>",
      "Riutort-Mayol G, Bürkner P-C, Andersen MR, Solin A, Vehtari A (2023). Practical Hilbert space approximate Bayesian Gaussian processes for probabilistic programming. <i>Statistics and Computing</i> 33: 17. <a href='https://doi.org/10.1007/s11222-022-10167-2' target='_blank'>doi:10.1007/s11222-022-10167-2</a>")))

REFS$theses <- list(
  en = "Swiss master theses (national beaver research project 2020–2023)",
  fr = "Mémoires de master suisses (projet national de recherche sur le castor 2020–2023)",
  de = "Schweizer Masterarbeiten (nationales Biber-Forschungsprojekt 2020–2023)",
  it = "Tesi di master svizzere (progetto nazionale di ricerca sul castoro 2020–2023)",
  items = c(
    "Berger K (2023). Modification and spatial variation of riverine water quality due to beaver damming across Switzerland. MSc thesis, University of Bern. — over 200 Swiss beaver systems: in reaches connected to wetlands, median nitrate −3.56 mg/L and DOC +1.05 mg/L in summer (−0.17 and +0.20 in winter); wetland area, not slope, dam age or volume, set the size of the effect.",
    "d'Epagnier RF (2023). Beaver impacts on the riverine carbon budget in a study area in Marthalen (CH). MSc thesis, University of Bern. — the Marthalen beaver wetland is a net carbon sink.",
    "Tinner D (2024). Effect of beaver dams on aquatic invertebrates in Switzerland's lowland streams. MSc thesis, University of Zurich, WSL and Eawag. — local diversity unchanged; the number of taxa in the whole stream doubles with a beaver dam.",
    "Hürbin AT (2023). The effects of beaver activity on flying arthropod communities. MSc thesis, ETH Zürich, WSL and Eawag. — abundance and richness unchanged, Shannon diversity lower at beaver ponds.",
    "Holmes J (2023). Influence of beavers (Castor fiber) on two soil ecosystem functions within and between aquatic and terrestrial ecosystems. MSc thesis, University of Zurich and WSL. — decomposition unchanged; higher nitrogen availability in pond sediments."))
REFS$game <- list(
  en = "Beaver ecology used in the game", fr = "Écologie du castor utilisée dans le jeu",
  de = "Biberökologie im Spiel", it = "Ecologia del castoro usata nel gioco",
  items = c(
    "Rosell F, Campbell-Palmer R (2022). <i>Beavers: Ecology, Behaviour, Conservation, and Management</i>. Oxford University Press. — stream gradients (optimum below 3%, colonisation hindered above 10%), dispersal (mean 4.5–5.9 km), foraging 10–30 m from the bank, territory length.",
    "Dennis M, Angst C, Larsen JR, Larsen A (2024). A spatially explicit model of beaver river-floodplains: understanding drivers and mapping opportunities for restoration. GISRUK 2024 conference paper. — 2931 Swiss dams; channel gradient the strongest predictor (AUC 0.97); land uses scored as opportunity or conflict.",
    "Fairfax E, Westbrook C (2024). The ecology and evolution of beavers: ecosystem engineers that ameliorate climate change. <i>Annual Review of Ecology, Evolution, and Systematics</i> 55: 323–345. <a href='https://doi.org/10.1146/annurev-ecolsys-102722-122317' target='_blank'>doi:10.1146/annurev-ecolsys-102722-122317</a> — 243 m³ of water per 100 m of stream and 2.4× as much in the ground; summer cooling 2.3 °C (0.3–6 °C); flood flows attenuated by up to 60%.",
    "Dewey C, Fox PM, Bouskill NJ, Dwivedi D, Nico P, Fendorf S (2022). Beaver dams overshadow climate extremes in controlling riparian hydrology and water quality. <i>Nature Communications</i> 13: 6509. <a href='https://doi.org/10.1038/s41467-022-34022-0' target='_blank'>doi:10.1038/s41467-022-34022-0</a> — a beaver dam raised subsurface nitrate removal by 44.2%."))
REFS$photos <- list(en = "Photo credits", fr = "Crédits photo", de = "Bildnachweise", it = "Crediti fotografici",
                    items = photo_credits())

STAN_LOGO <- "https://raw.githubusercontent.com/stan-dev/logos/master/logo_tm.png"
SOURCE_URL <- "https://github.com/leomarameo7/leomarameo7.github.io/tree/main/apps"

var_choices <- function(lang) {
  lapply(VARS$key, function(k) tags$span(
    class = paste("var-chip", VARS$group[VARS$key == k]), var_icon(k), LAB[[lang]][[k]]))
}

# ---- UI -------------------------------------------------------------------------
ui <- page_navbar(
  id = "tabs", window_title = "Beaver's effects in Switzerland",
  title = tags$span(icon("water"), textOutput("title", inline = TRUE)),
  theme = bs_theme(version = 5, primary = "#1b6b5f", base_font = font_collection(
    "-apple-system", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif")),
  fillable = "map",
  header = tags$head(
    tags$link(rel = "stylesheet", href = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.css"),
    tags$script(src = "https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"),
    tags$script(HTML(LEAFLET_JS)),
    tags$script(HTML(GAME_JS)),
    tags$style(HTML(GAME_CSS)),
    tags$style(HTML("
    .var-tiles .shiny-options-group { display: grid; grid-template-columns: 1fr; gap: 4px; }
    .var-tiles .radio { margin: 0; }
    .var-tiles input[type=radio] { position: absolute; opacity: 0; }
    .var-tiles label { display: block; cursor: pointer; padding: 6px 10px; border-radius: 8px;
                       border: 1px solid #dfe6e4; font-size: .92rem; }
    .var-tiles label:hover { background: #f1f6f5; }
    .var-tiles .radio:has(input:checked) label { background: #1b6b5f; color: #fff; border-color: #1b6b5f; }
    .var-chip .fa, .var-chip svg { width: 1.3em; margin-right: 6px; }
    .var-chip.bio svg { fill: #2e8b57; } .var-chip.nut svg { fill: #2f6fb0; }
    .radio:has(input:checked) .var-chip svg { fill: #fff; }
    .synthetic-note { font-size: .85rem; }
    .stan-logo { height: 54px; margin-right: 12px; vertical-align: middle; }
    a:has(> .stan-logo) { text-decoration: none; }
    .ref-list li { margin-bottom: .45rem; }
    .bslib-value-box .value-box-title { font-size: .85rem; }
    .bslib-value-box .value-box-value { font-size: 1.7rem; }
    /* tabs and language stay visible: the page body is only one screen tall (fill
       layout for the map), so position: sticky would scroll away; pin the bar instead */
    .navbar { position: fixed; top: 0; left: 0; right: 0; z-index: 1030; }
    body.bslib-page-fill { padding-top: 56px !important; }  /* bslib sets padding: 0 */
    .bat-icon { width: 1.25em; height: 1em; fill: currentColor; vertical-align: -0.125em; }
    .value-box-showcase .bat-icon { width: 4.5rem; height: 3rem; }
    .var-chip .bat-icon, td .bat-icon, .card-header .bat-icon { width: 1.7em; height: 1.1em; margin-left: -0.2em; }
    #map { height: 100%; min-height: 400px; }
    .map-legend { background: rgba(255,255,255,.92); padding: 6px 10px; border-radius: 6px;
                  font-size: .8rem; line-height: 1.25rem; box-shadow: 0 1px 4px rgba(0,0,0,.2); }
    .map-legend i { display: inline-block; width: 14px; height: 14px; margin-right: 6px;
                    vertical-align: middle; border-radius: 2px; }
    .lang-select { min-width: 130px; margin: 0; }
    .lang-select .form-group { margin-bottom: 0; }
  "))),
  nav_panel(
    title = textOutput("tab_map", inline = TRUE), value = "map", icon = icon("map-location-dot"),
    layout_sidebar(
      sidebar = sidebar(
        width = 290,
        tags$strong(textOutput("choose", inline = TRUE)),
        div(class = "var-tiles",
            radioButtons("var", NULL, choiceNames = var_choices("en"), choiceValues = VARS$key)),
        uiOutput("measure"),
        tags$a(href = SOURCE_URL, target = "_blank", icon("code"), textOutput("source", inline = TRUE))),
      uiOutput("warning"),
      layout_columns(fill = FALSE, uiOutput("vb_median"), uiOutput("vb_up"), uiOutput("vb_down")),
      card(full_screen = TRUE, min_height = "460px",
           card_body(padding = 0, div(id = "map")),
           card_footer(uiOutput("map_help"))),
      uiOutput("photos_map"))),
  nav_panel(
    title = textOutput("tab_game", inline = TRUE), value = "game", icon = icon("gamepad"),
    div(class = "container-xl py-3",
        uiOutput("game_hero"),
        layout_columns(col_widths = c(5, 7),
          card(card_header(uiOutput("g_step1")), card_body(padding = 6, div(id = "gmap")),
               card_footer(uiOutput("g_site_info"),
                           actionButton("g_random", "Surprise me", icon = icon("dice"), class = "btn-sm btn-outline-secondary mt-1"))),
          card(card_header(uiOutput("g_step2")), card_body(uiOutput("g_controls")))),
        div(class = "text-center my-3",
            actionButton("g_build", "Build the dam!", class = "btn-primary btn-build")),
        uiOutput("g_result"),
        uiOutput("g_how"))),
  nav_panel(
    title = textOutput("tab_model", inline = TRUE), value = "model", icon = icon("square-root-variable"),
    div(class = "container-lg py-3", uiOutput("model_text"),
        card(card_header(uiOutput("fit_header")), plotOutput("coef_plot", height = "300px"),
             card_footer(uiOutput("fit_note"))),
        uiOutput("model_software"))),
  nav_panel(
    title = textOutput("tab_refs", inline = TRUE), value = "refs", icon = icon("book"),
    div(class = "container-lg py-3", uiOutput("refs"))),
  nav_spacer(),
  nav_item(div(class = "lang-select", selectInput("lang", NULL, choices = LANGS, width = "130px")))
)

# ---- Server ---------------------------------------------------------------------
server <- function(input, output, session) {
  lang <- reactive(input$lang %||% "en")
  tx <- reactive(TX[[lang()]])
  current <- reactive(D$effects[[input$var]])

  output$title <- renderText(tx()$title)
  output$tab_map <- renderText(tx()$tab_map)
  output$tab_model <- renderText(tx()$tab_model)
  output$tab_refs <- renderText(tx()$tab_refs)
  output$choose <- renderText(tx()$choose)
  output$source <- renderText(tx()$source)
  output$warning <- renderUI(div(class = "alert alert-info synthetic-note mb-2",
                                 icon("book-open"), tx()$warning, " ",
                                 actionLink("go_refs", tx()$warn_link)))
  observeEvent(input$go_refs, nav_select("tabs", "refs"))
  output$map_help <- renderUI(tags$small(tx()$map_help))
  output$measure <- renderUI({
    k <- input$var
    m <- MEASURE[[lang()]][[if (k %in% c("bats", "trees")) k else VARS$group[VARS$key == k]]]
    tags$small(class = "text-muted", tags$em(m))
  })

  # translate the variable buttons without losing the selection
  observeEvent(input$lang, ignoreInit = TRUE, {
    updateRadioButtons(session, "var", choiceNames = var_choices(lang()),
                       choiceValues = VARS$key, selected = input$var)
  })

  vb <- function(title, value, sub, theme) value_box(
    title = title, value = value, showcase = var_icon(input$var), theme = theme,
    showcase_layout = "top right", p(sub))
  output$vb_median <- renderUI({
    x <- current()
    unclear <- sum(x$p_increase > .05 & x$p_increase < .95)
    vb(tx()$vb_median, sprintf("%+.0f %%", median(x$effect)),
       tagList(LAB[[lang()]][[input$var]], tags$br(), tags$small(sprintf("%d %s", unclear, tx()$unclear))),
       if (median(x$effect) >= 0) "success" else "danger")
  })
  output$vb_up <- renderUI(vb(tx()$vb_up, sprintf("%d %s %d", sum(current()$p_increase >= .95), tx()$of, D$n_sites),
                              tx()$vb_prob, "light"))
  output$vb_down <- renderUI(vb(tx()$vb_down, sprintf("%d %s %d", sum(current()$p_increase <= .05), tx()$of, D$n_sites),
                                tx()$vb_prob, "light"))

  # the map (JavaScript, see LEAFLET_JS) is drawn once in the browser; the outlines are
  # sent once, then only the markers and legend change
  observeEvent(input$map_ready, session$sendCustomMessage("map_outlines", D$outlines), once = TRUE)
  observe({
    req(input$map_ready)
    x <- current(); t <- tx(); k <- input$var
    popup <- sprintf(
      "<b>%s</b><br>%s: %.1f ha<br>%s: %.1f ha<hr style='margin:4px 0'><b>%s</b><br>%s: %+.0f %%<br>%s: %+.0f – %+.0f %%<br>%s: %.0f %%",
      x$site, t$popup_area15, x$area15_ha, t$popup_area05, x$area05_ha,
      LAB[[lang()]][[k]], t$popup_change, x$effect,
      t$popup_ci, x$lower, x$upper, t$popup_p, 100 * x$p_increase)
    session$sendCustomMessage("map_sites", list(
      lat = x$lat, lng = x$lon, radius = round(x$radius, 1), fill = x$fill, popup = popup,
      title = t$legend, stops = D$legend[[k]]))
  })

  # ---- Model tab (cached per language) ----
  output$model_text <- renderUI({
    m <- MODEL_TXT[[lang()]]; l <- lang()
    rows <- lapply(seq_len(nrow(HYP)), function(i) tags$tr(
      tags$td(var_icon(HYP$key[i]), " ", LAB[[l]][[HYP$key[i]]]),
      tags$td(HYP$factor[i]), tags$td(tags$code(HYP$mods[i])), tags$td(tags$small(HYP$src[i]))))
    withMathJax(
      photo_fig("dam_gluetsch", l, "photo-side"),
      h4(m$h_what), p(m$what),
      h4(m$h_win), p(m$win),
      h4(m$h_model), p(m$model), HTML(eq_for(l)), p(m$terms),
      h4(m$h_priors), HTML(PRIORS), p(m$priors),
      h4(m$h_table),
      tags$table(class = "table table-sm align-middle",
                 tags$thead(tags$tr(tags$th(m$col_var), tags$th(m$col_prior),
                                    tags$th(m$col_mod), tags$th(m$col_src))),
                 tags$tbody(rows)))
  }) |> bindCache(lang())
  output$fit_header <- renderUI({
    tagList(var_icon(input$var), paste0(" ", MODEL_TXT[[lang()]]$h_fit, ": ", LAB[[lang()]][[input$var]]))
  })
  output$fit_note <- renderUI(tags$small(MODEL_TXT[[lang()]]$fit))
  output$coef_plot <- renderPlot({
    cf <- D$coefs[[input$var]]
    labs <- c(beta0 = "β0", beta_A = "β_A", beta_S = "β_S", beta_E = "β_E", sigma_delta = "σ_δ")
    y <- rev(seq_len(nrow(cf)))
    pl <- cf$prior_lower; pu <- cf$prior_upper
    par(mar = c(4, 5, 1, 1), las = 1)
    plot(NA, xlim = range(pl, pu, cf$lower, cf$upper, cf$truth), ylim = c(0.5, nrow(cf) + 0.5),
         yaxt = "n", xlab = "log scale", ylab = "")
    abline(v = 0, col = "grey80", lty = 2)
    segments(pl, y + 0.18, pu, y + 0.18, col = "grey70", lwd = 6)
    segments(cf$lower, y, cf$upper, y, lwd = 3)
    points(cf$median, y, pch = 19)
    points(cf$truth, y, pch = 4, col = "#c0392b", cex = 1.6, lwd = 2)
    axis(2, at = y, labels = labs[cf$term])
  }) |> bindCache(input$var)
  output$model_software <- renderUI({
    m <- MODEL_TXT[[lang()]]
    dg <- D$diag
    tagList(
      h4(m$h_soft),
      p(tags$a(href = "https://mc-stan.org", target = "_blank",
               tags$img(src = STAN_LOGO, class = "stan-logo", alt = "Stan")), m$soft),
      tags$details(tags$summary(m$diag),
        tags$table(class = "table table-sm",
          tags$thead(tags$tr(tags$th(m$col_var), tags$th(m$col_div), tags$th(m$col_rhat), tags$th(m$col_ess))),
          tags$tbody(lapply(seq_len(nrow(dg)), function(i) tags$tr(
            tags$td(LAB[[lang()]][[dg$key[i]]]), tags$td(dg$divergences[i]),
            tags$td(dg$max_rhat[i]), tags$td(dg$min_ess[i])))))))
  }) |> bindCache(lang())

  # ---- Photos under the map ----
  output$photos_map <- renderUI({
    l <- lang()
    layout_columns(fill = FALSE, class = "mt-3",
      photo_fig("beaver_swim", l), photo_fig("dam_rubigen", l), photo_fig("gnaw", l), photo_fig("dams_aare", l))
  }) |> bindCache(lang())

  # ---- The beaver's game ----
  gt <- reactive(GT[[lang()]])
  output$tab_game <- renderText(gt()$tab)
  output$game_hero <- renderUI({
    g <- gt(); ph <- PHOTOS$thayngen
    div(class = "game-hero", style = sprintf("background-image: url('%s')", ph$src),
        div(class = "shade", tags$h2("🦫 ", g$hero), div(class = "aud", g$audience),
            tags$p(style = "max-width: 660px; margin: 0", g$intro)),
        div(class = "credit", ph$cap[[lang()]], " · ", tags$a(href = ph$page, target = "_blank", ph$author), ", ", ph$licence))
  }) |> bindCache(lang())
  output$g_step1 <- renderUI(tags$b(gt()$step1))
  output$g_step2 <- renderUI(tags$b(gt()$step2))
  output$g_how <- renderUI(tags$details(class = "mt-3 mb-4", tags$summary(icon("circle-question"), " ", gt()$how),
                                        tags$p(class = "small mt-2", HTML(gt()$how_txt))))
  observe({
    updateActionButton(session, "g_build", label = paste("🦫", gt()$build))
    updateActionButton(session, "g_random", label = gt()$random)
  })
  # controls are re-drawn when the language changes; they keep their current values
  output$g_controls <- renderUI({
    g <- gt()
    keep <- function(id, default) isolate(input[[id]]) %||% default
    opts <- function(x) setNames(names(x), unname(x))
    tagList(
      sliderInput("g_slope", paste("⛰️", g$slope), 0, 15, keep("g_slope", 1.5), step = 0.5, width = "100%"),
      radioButtons("g_width", paste("📏", g$width), opts(g$width_ch), keep("g_width", "stream"), inline = TRUE),
      radioButtons("g_food", paste("🌳", g$food), opts(g$food_ch), keep("g_food", "few"), inline = TRUE),
      sliderInput("g_dist", paste("🧭", g$dist), 0, 30, keep("g_dist", 3), step = 0.5, width = "100%"),
      radioButtons("g_land", paste("🚜", g$land), opts(g$land_ch), keep("g_land", "meadow"), inline = TRUE),
      radioButtons("g_dam", paste("🪵", g$dam), opts(g$dam_ch), keep("g_dam", "0.5"), inline = TRUE))
  })

  gsite <- reactiveVal(sample(SITES$site, 1))
  select_site <- function(id, fly) {
    gsite(id); s <- SITES[SITES$site == id, ]
    session$sendCustomMessage("game_select", list(site = id, lat = s$lat, lng = s$lon, fly = fly))
  }
  # the game map is drawn the first time the tab is opened (a hidden map has no size).
  # A flag, not once = TRUE: that would also fire, and be used up, while the map tab
  # is showing at start-up.
  game_drawn <- reactiveVal(FALSE)
  observeEvent(input$tabs, {
    if (input$tabs == "game" && !game_drawn()) {
      game_drawn(TRUE)
      session$sendCustomMessage("game_sites", list(site = SITES$site, lat = SITES$lat, lng = SITES$lon))
      select_site(gsite(), TRUE)
    }
  })
  observeEvent(input$game_pick, select_site(input$game_pick, FALSE))
  observeEvent(input$g_random, select_site(sample(SITES$site, 1), TRUE))
  output$g_site_info <- renderUI({
    s <- SITES[SITES$site == gsite(), ]
    tags$small(sprintf(gt()$site, s$site, s$area15_ha, s$area05_ha))
  })

  result <- eventReactive(input$g_build, {
    req(input$g_slope, input$g_width, input$g_food, input$g_dist, input$g_land, input$g_dam)
    dam <- as.numeric(input$g_dam)
    f <- game_factors(input$g_slope, input$g_width, input$g_food, input$g_dist, input$g_land, dam)
    list(site = SITES[SITES$site == gsite(), ], f = f, p = prod(f), dam = dam, pick = sample(3, 1))
  })
  observeEvent(result(), if (result()$p >= 0.75) session$sendCustomMessage("confetti", 1))

  output$g_result <- renderUI({
    r <- result(); g <- gt(); l <- lang()
    pct <- round(100 * r$p); win <- r$p >= 0.75
    col <- if (win) "#1b6b5f" else if (r$p >= 0.5) "#e67e22" else "#c0392b"
    bar_col <- function(v) if (v >= 0.8) "#2e8b57" else if (v >= 0.5) "#e6a23c" else "#c0392b"
    bars <- lapply(names(r$f), function(k) div(class = "factor-row", tags$span(g$f[[k]]),
      div(class = "factor-bar", tags$span(style = sprintf("width: %d%%; background: %s", round(100 * r$f[[k]]), bar_col(r$f[[k]])))),
      tags$span(sprintf("%d%%", round(100 * r$f[[k]])))))
    top <- card(class = "result-card", card_body(layout_columns(col_widths = c(3, 9),
      div(class = "text-center",
          div(class = "gauge", style = sprintf("background: conic-gradient(%s %d%%, #e9ecef 0)", col, pct),
              div(class = "inner", style = sprintf("color: %s", col), paste0(pct, "%"))),
          div(class = "mt-2 small text-muted", g$chance)),
      div(tags$h3(if (win) g$win[r$pick] else g$lose[r$pick]),
          tags$p(class = "small text-muted", paste(r$site$site, "·", g$threshold)),
          tags$h6(g$factors), bars))))
    if (!win) {
      weak <- names(sort(r$f))[1:2]; weak <- weak[r$f[weak] < 0.95]
      return(tagList(top, card(class = "result-card",
        card_header(tags$b("💡 ", g$tips)),
        card_body(layout_columns(col_widths = c(8, 4),
          tagList(tags$ul(lapply(weak, function(k) tags$li(g$tip[[k]]))), tags$p(tags$em(g$again))),
          photo_fig("gnaw", l))))))
    }
    s <- r$site
    area <- if (r$dam > 1) s$area15_ha else s$area05_ha
    water <- area * 1e4 * r$dam / 2          # mean pond depth = half the dam height
    eff <- vapply(VARS$key, function(k) { e <- D$effects[[k]]; e$effect[e$site == s$site] }, numeric(1))
    bio <- eff[VARS$group == "bio"]; nut <- eff[VARS$group == "nut"]
    pts <- round(100 * r$p + 15 * log10(1 + water) + max(0, sum(bio)) / 20)  # net change: losers count
    got <- c(dream = r$p >= 0.9, pool = water >= 2500, green = bio[["plants"]] >= 150,
             clean = nut[["nitrate"]] <= -20, wizard = area >= 5)
    big <- function(x) format(round(x), big.mark = "'", scientific = FALSE)
    # colour by good or bad, not by sign: fewer species is bad, less nitrate/phosphate is good, DOC is neutral
    effect_col <- function(k, v) if (k == "doc") "#6c757d" else
      if ((v < 0) != (k %in% c("nitrate", "phosphate"))) "#c0392b" else "#1b6b5f"
    rows <- function(x) lapply(names(sort(x, decreasing = TRUE)), function(k) div(class = "mini-effect",
      tags$span(var_icon(k), " ", LAB[[l]][[k]]),
      tags$b(style = paste0("color: ", effect_col(k, x[[k]])), sprintf("%+.0f %%", x[[k]]))))
    tagList(top, card(class = "result-card",
      card_header(tags$b("🌿 ", g$benefits, " · ", s$site)),
      card_body(
        layout_columns(col_widths = c(3, 3, 3, 3),
          div(class = "benefit", div(class = "lbl", "💧 ", g$wetland),
              div(class = "big", sprintf("%.2f ha", area)),
              if (area < 0.05) div(class = "small text-danger", g$tiny)),
          div(class = "benefit", div(class = "lbl", "🪣 ", g$water), div(class = "big", paste(big(water), "m³")),
              div(class = "small", sprintf(g$pools, format(round(water / 2500, 1))))),
          div(class = "benefit", div(class = "lbl", "🌡️ ", g$cool), div(class = "big", "−2.3 °C"), div(class = "small", g$cool_v)),
          div(class = "benefit", div(class = "lbl", "🌊 ", g$flood), div(class = "big", "−30 %"), div(class = "small", g$flood_v))),
        layout_columns(col_widths = c(4, 4, 4), class = "mt-3",
          div(tags$h6(g$bio, tags$small(class = "text-muted", paste0(" (", g$est, ")"))), rows(bio),
              tags$p(class = "small text-muted mt-2", g$losers)),
          div(tags$h6(g$nut, tags$small(class = "text-muted", paste0(" (", g$est, ")"))), rows(nut),
              div(class = "mt-3 text-center", div(class = "small text-muted", g$points), div(class = "points", pts)),
              if (any(got)) div(class = "text-center", tags$small(class = "text-muted", g$badges), tags$br(),
                lapply(names(got)[got], function(b) tags$span(class = "badge-pill", "🏅 ", g$badge[[b]])))),
          photo_fig("pond", l)),
        tags$p(class = "mt-2 mb-0 text-center", tags$em(g$again)))))
  })

  # ---- References tab (cached per language) ----
  output$refs <- renderUI({
    l <- lang()
    tagList(lapply(REFS, function(s) tagList(
      h5(class = "mt-3", s[[l]]),
      tags$ol(class = "ref-list", lapply(s$items, function(it) tags$li(HTML(it)))))))
  }) |> bindCache(lang())
}

shinyApp(ui, server)
