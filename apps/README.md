# Beaver's effects in Switzerland: demonstration dashboard

Source code of the [dashboard](https://leomarameo7.github.io/apps/beaver-demo/) on the Learning page. The dashboard is in English, French, German and Italian.

## What is real and what is synthetic

- **Real:** 250 floodplains randomly sampled from the Swiss beaver floodplain model, the *Biber-Auenmodell* (Dennis et al. 2023, WSL, [doi:10.55419/wsl:32044](https://doi.org/10.55419/wsl:32044), CC BY 4.0; Dennis et al. 2024, [doi:10.1016/j.gecco.2024.e03304](https://doi.org/10.1016/j.gecco.2024.e03304)). For each floodplain the model gives the area beaver dams would flood at 0.5 m and 1.5 m dam height. The outlines, areas and shapes used here come from it.
- **Synthetic:** every response (species richness of seven groups, bat activity, nitrate, phosphate, dissolved organic carbon). They are simulated from effect sizes in the literature, mainly the Swiss paired-reach study of Minnig et al. (2024). They are not field measurements.

## Files

| Step | File | What it does |
|---|---|---|
| 1 | [`data_prep/01_floodplain_geometry.py`](data_prep/01_floodplain_geometry.py) | Reads the floodplain shapefiles and computes area, perimeter and centroid of every floodplain. |
| 2 | [`data_prep/02_sample_sites.py`](data_prep/02_sample_sites.py) | Samples 250 floodplains of at least 1 ha and exports their predictors (`sites.csv`) and simplified outlines (`outlines.csv`). |
| 3 | [`beaver_floodplain.stan`](beaver_floodplain.stan) | The Bayesian model, written in Stan: paired control/beaver reaches, a beaver effect that depends on the floodplain's features, and a Hilbert-space approximate spatial Gaussian process. |
| 4 | [`fit_beaver_demo.R`](fit_beaver_demo.R) | Simulates the responses from the literature and fits the Stan model to each one with `rstan`. |
| 5 | [`build_app_data.R`](build_app_data.R) | Pre-computes everything the app shows into one `data.rds`. |
| 6 | [`beaver_demo/app.R`](beaver_demo/app.R) | The Shiny app (`bslib`, with the map in Leaflet JavaScript), exported with [shinylive](https://posit-dev.github.io/r-shinylive/) so it runs in the browser. |
| 7 | [`beaver_demo/game.R`](beaver_demo/game.R) | "The beaver's game": the chance that a beaver settles at a floodplain (arrive × build × stay, each factor from the literature) and, above 75%, the benefits there; also the credited beaver photos from Wikimedia Commons. |

The steps run from the repository root. Steps 1 and 2 need Python with `pyshp` and `pyproj`, and the floodplain data downloaded from [info fauna](https://www.infofauna.ch/de/conservation/2024_modellierung-von-auengebieten-der-schweiz). The export lives in `docs/apps/beaver-demo/`.

## Speed

Following [Posit's tips](https://posit.co/blog/4-tips-to-make-your-shiny-dashboard-faster): everything is pre-computed in `data.rds`, which the app reads once and all sessions share. Popups are vectorised. The map is drawn once and only its markers change. Text pages and the plot are cached with `bindCache()`.

The biggest gain: the map is drawn with Leaflet's JavaScript library directly, not the R `leaflet` package. In the browser, R `leaflet` pulls in spatial packages the app never uses (`sf`, `terra`, `raster`, `sp`, `s2`), about 52 MB, which made the first load very slow. Now only `shiny` and `bslib` load.
