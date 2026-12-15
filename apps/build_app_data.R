# Bundles everything the dashboard needs into one file, apps/beaver_demo/data.rds,
# so the app does no data wrangling at start-up (it runs R in the browser, where
# every computation is slow). Run after fit_beaver_demo.R, from the repository root.
library(leaflet)
dir <- "apps/beaver_demo"
sites   <- read.csv(file.path(dir, "sites.csv"))
effects <- read.csv(file.path(dir, "effects.csv"))
coefs   <- read.csv(file.path(dir, "coefs.csv"))
diag    <- read.csv(file.path(dir, "diagnostics.csv"))
outl    <- read.csv(file.path(dir, "outlines.csv"))

sites$site <- paste0("site_", seq_len(nrow(sites)))  # display names: site_1, site_2, ...
effects <- merge(effects, sites[, c("fp_id", "site", "lon", "lat", "area15_ha", "area05_ha")], by = "fp_id")

# Colour scale per variable: symmetric around 0, capped at the 95th percentile of
# |% change| so a few extreme sites do not flatten the rest. Pre-computed here.
scales <- lapply(split(effects, effects$key), function(x) {
  lim <- signif(unname(quantile(abs(x$effect), 0.95)), 2)
  pal <- colorNumeric("BrBG", c(-lim, lim))  # teal = increase, brown = decrease
  list(limit = lim, fill = setNames(pal(pmax(pmin(x$effect, lim), -lim)), x$fp_id))
})
effects$fill <- mapply(function(k, id) scales[[k]]$fill[[as.character(id)]], effects$key, effects$fp_id)
effects$radius <- 4 + 2 * sqrt(pmin(effects$area15_ha, 50))  # marker size ~ wetland size

# Floodplain outlines as one NA-separated ring set, ready for leaflet::addPolygons
rings <- split(outl, list(outl$id, outl$part), drop = TRUE)
lng <- unlist(lapply(rings, function(r) c(r$lon, NA)), use.names = FALSE)
lat <- unlist(lapply(rings, function(r) c(r$lat, NA)), use.names = FALSE)

data <- list(
  effects = split(effects[order(effects$fp_id), ], effects$key[order(effects$fp_id)]),
  limits = vapply(scales, `[[`, numeric(1), "limit"),
  coefs = split(coefs, coefs$key),
  diag = diag,
  outlines = list(lng = lng, lat = lat),
  n_sites = nrow(sites))
saveRDS(data, file.path(dir, "data.rds"), compress = "xz")
cat("data.rds:", round(file.size(file.path(dir, "data.rds")) / 1024), "KB\n")
