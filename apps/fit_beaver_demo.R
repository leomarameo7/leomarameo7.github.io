# Fits Bayesian spatial models for the demo app. Run from the repository root.
# DOC is real (public repo leomarameo7/beavers_DOC). Species richness and
# nitrogen are SIMULATED for illustration and are not research results.
library(brms)
set.seed(2026)
url <- "https://raw.githubusercontent.com/leomarameo7/beavers_DOC/HEAD/data/processed/m6.csv"
local_copy <- "../beavers_DOC/data/processed/m6.csv"
d <- read.csv(if (file.exists(local_copy)) local_copy else url)
d$id <- paste(d$site, d$beaver_territory)
d <- d[is.finite(d$delta_DOC) & is.finite(d$x_downstream) & is.finite(d$y_downstream), ]

sites <- aggregate(cbind(lon = x_downstream, lat = y_downstream) ~ id, d, mean)
# coordinates in units of 100 km
sites$east  <- (sites$lon - mean(sites$lon)) * 111.32 * cos(mean(sites$lat) * pi / 180) / 100
sites$north <- (sites$lat - mean(sites$lat)) * 111.32 / 100
d <- merge(d, sites[, c("id", "east", "north")], by = "id")

fit <- function(formula, data, priors) {
  brm(formula, data = data, family = student(), prior = priors, chains = 4, cores = 4,
      iter = 2000, seed = 2026, backend = "cmdstanr", refresh = 0,
      control = list(adapt_delta = 0.99))
}
summarise_sites <- function(m, newdata, name, unit, type, re = NA) {
  p <- posterior_epred(m, newdata = newdata, re_formula = re)
  cat(name, "divergences:", sum(subset(nuts_params(m), Parameter == "divergent__")$Value),
      "max Rhat:", max(rhat(m), na.rm = TRUE), "\n")
  data.frame(id = newdata$id, variable = name, unit = unit, data_type = type,
             effect = apply(p, 2, median), lower = apply(p, 2, quantile, .025),
             upper = apply(p, 2, quantile, .975), p_increase = colMeans(p > 0))
}
pri <- function(sd) c(set_prior(sprintf("normal(0, %s)", sd), class = "Intercept"),
                      set_prior(sprintf("exponential(%s)", 1 / sd), class = "sdgp"),
                      set_prior("inv_gamma(4, 2)", class = "lscale", coef = "gpeastnorth"))

# Real data: change in DOC (downstream minus upstream), averaged over seasons
m_doc <- fit(delta_DOC ~ 1 + gp(east, north, k = 10, c = 1.5) + (1 | id), d, pri(1))
out <- summarise_sites(m_doc, sites, "Dissolved organic carbon", "mg C per L", "real", re = NULL)

# Simulated data: invented difference (beaver reach minus control) with spatial structure
sim <- list(
  c("Arthropod species",  "species", 6,    3),
  c("Fish species",       "species", 1,    0.8),
  c("Plant species",      "species", 4,    2),
  c("Nitrogen (nitrate)", "mg N per L", -0.3, 0.2))
for (s in sim) {
  mu <- as.numeric(s[3]); sd <- as.numeric(s[4])
  a <- runif(1, 0, 2 * pi)
  sites$y <- mu + sd * sin(1.5 * (cos(a) * sites$east + sin(a) * sites$north)) +
    rnorm(nrow(sites), 0, sd)
  m <- fit(y ~ 1 + gp(east, north, k = 10, c = 1.5), sites,
           pri(max(abs(mu), sd)))
  out <- rbind(out, summarise_sites(m, sites, s[1], s[2], "simulated"))
}
out <- merge(out, sites[, c("id", "lon", "lat")], by = "id")
write.csv(out, "apps/beaver_demo/effects.csv", row.names = FALSE)
cat("sites:", nrow(sites), "\n")
print(aggregate(effect ~ variable, out, mean))
