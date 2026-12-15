# Fits Bayesian spatial models for the demo app. Run from the repository root.
# EVERYTHING here is SYNTHETIC: the site locations and all five variables are
# invented with a random number generator. No observed field data is used, and
# nothing in the app says anything about real beaver effects.
library(brms)
set.seed(2026)

# --- Synthetic sites ---------------------------------------------------------
# A rough outline of Switzerland (lon, lat), used only to keep random points on
# Swiss ground. It is deliberately coarse.
outline <- data.frame(
  lon = c(6.0, 6.8, 7.6, 8.6, 9.6, 10.4, 10.4, 9.0, 8.4, 7.0, 6.2, 6.0),
  lat = c(46.2, 46.4, 47.5, 47.7, 47.5, 46.9, 46.5, 46.0, 46.4, 45.9, 46.2, 46.2))
inside <- function(x, y, p) {  # ray-casting point-in-polygon test
  n <- nrow(p); j <- n; hit <- rep(FALSE, length(x))
  for (i in seq_len(n)) {
    cross <- ((p$lat[i] > y) != (p$lat[j] > y)) &
      (x < (p$lon[j] - p$lon[i]) * (y - p$lat[i]) / (p$lat[j] - p$lat[i]) + p$lon[i])
    hit <- xor(hit, cross); j <- i
  }
  hit
}
n_sites <- 180
cand <- data.frame(lon = runif(5000, 6, 10.4), lat = runif(5000, 45.9, 47.7))
sites <- head(cand[inside(cand$lon, cand$lat, outline), ], n_sites)
sites$id <- sprintf("Synthetic site %03d", seq_len(n_sites))
# coordinates in units of 100 km
sites$east  <- (sites$lon - mean(sites$lon)) * 111.32 * cos(mean(sites$lat) * pi / 180) / 100
sites$north <- (sites$lat - mean(sites$lat)) * 111.32 / 100

# --- Model helpers ------------------------------------------------------------
fit <- function(formula, data, priors) {
  brm(formula, data = data, family = student(), prior = priors, chains = 4, cores = 4,
      iter = 2000, seed = 2026, refresh = 0, control = list(adapt_delta = 0.99))
}
summarise_sites <- function(m, newdata, name, unit) {
  p <- posterior_epred(m, newdata = newdata)
  cat(name, "divergences:", sum(subset(nuts_params(m), Parameter == "divergent__")$Value),
      "max Rhat:", max(rhat(m), na.rm = TRUE), "\n")
  data.frame(id = newdata$id, variable = name, unit = unit, data_type = "simulated",
             effect = apply(p, 2, median), lower = apply(p, 2, quantile, .025),
             upper = apply(p, 2, quantile, .975), p_increase = colMeans(p > 0))
}
pri <- function(sd) c(set_prior(sprintf("normal(0, %s)", sd), class = "Intercept"),
                      set_prior(sprintf("exponential(%s)", 1 / sd), class = "sdgp"),
                      set_prior("inv_gamma(4, 2)", class = "lscale", coef = "gpeastnorth"))

# --- Synthetic responses: invented difference (beaver reach minus control) ----
# name, unit, mean, spread
sim <- list(
  c("Dissolved organic carbon", "mg C per L", 0.4, 0.3),
  c("Arthropod species",  "species", 6,    3),
  c("Fish species",       "species", 1,    0.8),
  c("Plant species",      "species", 4,    2),
  c("Nitrogen (nitrate)", "mg N per L", -0.3, 0.2))
out <- NULL
for (s in sim) {
  mu <- as.numeric(s[3]); sd <- as.numeric(s[4])
  a <- runif(1, 0, 2 * pi)  # random direction of a smooth spatial wave
  sites$y <- mu + sd * sin(1.5 * (cos(a) * sites$east + sin(a) * sites$north)) +
    rnorm(nrow(sites), 0, sd)
  m <- fit(y ~ 1 + gp(east, north, k = 10, c = 1.5), sites, pri(max(abs(mu), sd)))
  out <- rbind(out, summarise_sites(m, sites, s[1], s[2]))
}
out <- merge(out, sites[, c("id", "lon", "lat")], by = "id")
write.csv(out, "apps/beaver_demo/effects.csv", row.names = FALSE)
cat("sites:", nrow(sites), "\n")
print(aggregate(effect ~ variable, out, mean))
