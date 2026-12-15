# Beavers in Swiss streams: demonstration Shiny app

Source code of the [demonstration dashboard](https://leomarameo7.github.io/apps/beaver-demo/) on the Learning page.

**All data are synthetic.** The 180 site locations and all five variables are made up with a random number generator. They are not field data and say nothing about real beaver effects.

- [`fit_beaver_demo.R`](fit_beaver_demo.R) simulates the sites and variables, fits one Bayesian spatial model per variable with `brms` (a Gaussian process over the coordinates), and writes the site-level estimates to `beaver_demo/effects.csv`. Run it from the repository root.
- [`beaver_demo/app.R`](beaver_demo/app.R) is the Shiny app: a `leaflet` map coloured by the estimated change at each site.

The published version runs in the browser with [shinylive](https://posit-dev.github.io/r-shinylive/) (R compiled to WebAssembly). Its export lives in `docs/apps/beaver-demo/`.
