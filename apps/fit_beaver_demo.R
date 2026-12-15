# Bayesian models for the beaver floodplain dashboard, fitted in Stan (rstan).
# Run from the repository root. The model itself is in apps/beaver_floodplain.stan.
#
# WHAT IS REAL AND WHAT IS NOT
# - Real: the 250 floodplains and their features. They are a random sample of the
#   "Biber-Auenmodell" (Dennis et al. 2023, WSL, doi:10.55419/wsl:32044, CC BY 4.0):
#   the area a beaver dam would flood at 1.5 m and 0.5 m dam height, and the shape
#   of that area. Prepared by data_prep/01_floodplain_geometry.py and 02_sample_sites.py.
# - SYNTHETIC: every response (species richness, bat activity, nutrient concentrations).
#   No field observation is used. Responses are simulated from effect sizes reported
#   in the literature (see `responses` below and the app's References tab), and the
#   Stan model is then fitted to these simulated data.
library(rstan)
options(mc.cores = 4)
set.seed(2026)

sites <- read.csv("apps/beaver_demo/sites.csv")
z <- function(x) (x - mean(x)) / sd(x)
X <- cbind(A = z(log(sites$area15_ha)),       # size of potential beaver wetland (1.5 m dams)
           S = z(sites$share05),              # share already flooded by low (0.5 m) dams
           E = z(log(sites$shape_index)))     # elongation: narrow strip vs compact wetland
coords <- cbind((sites$east_km  - mean(sites$east_km))  / 100,   # units of 100 km
                (sites$north_km - mean(sites$north_km)) / 100)
J <- nrow(sites)

# Hilbert-space basis functions for the 2-D Gaussian process (Riutort-Mayol et al. 2023):
# m basis functions per dimension, boundary factor c
hsgp_basis <- function(x, m = 10, c = 1.5) {
  L <- c * apply(abs(x), 2, max)
  idx <- as.matrix(expand.grid(1:m, 1:m))
  sqrt_lambda <- sweep(idx * pi, 2, 2 * L, "/")
  PHI <- sapply(seq_len(nrow(idx)), function(k)
    apply(sapply(1:2, function(d) sin(sqrt_lambda[k, d] * (x[, d] + L[d])) / sqrt(L[d])), 1, prod))
  list(PHI = PHI, LAMBDA = sqrt_lambda^2)
}
B <- hsgp_basis(coords)

# Paired design (as in Minnig et al. 2024): every floodplain has one control reach
# without beaver dams and one beaver reach with dams.
site <- rep(seq_len(J), 2)
beaver <- rep(0:1, each = J)

# One row per response. `eff` is the beaver effect (log scale) used to SIMULATE the
# data, taken from the literature; `mA`, `mS`, `mE` are how that effect changes with
# the floodplain features (hypotheses, see the Model tab). The prior for the main
# beaver effect is normal(prior_mean, prior_sd); `noise` is the negative binomial
# shape (counts) or the lognormal sigma (concentrations).
responses <- read.csv(text = "
key,family,baseline,eff,mA,mS,mE,prior_mean,prior_sd,noise
plants,count,4,1.131,0.10,0.05,-0.05,0.69,0.5,20
dragonflies,count,3,0.833,0.15,0.05,0,0.69,0.5,20
invertebrates,count,25,-0.05,-0.05,0,0,0,0.3,30
fish,count,3,0.742,0.05,-0.05,0,0.41,0.5,20
amphibians,count,1.5,0.182,0.10,0.10,0,0.25,0.4,20
waterbirds,count,2,0.405,0.15,0,-0.10,0.41,0.4,20
bats,count,40,0.470,0.05,0,0,0.47,0.3,8
nitrate,lognormal,3,-0.223,-0.15,-0.05,0,-0.22,0.3,0.3
phosphate,lognormal,0.04,0,0,0,0,0,0.3,0.4
doc,lognormal,4,0.182,0.10,0,0,0.18,0.2,0.25
", strip.white = TRUE)
# eff sources: plants log(3.1), dragonflies log(2.3), fish log(2.1), amphibians log(1.2)
# and invertebrates (x1.1, n.s.) from Minnig et al. 2024; bats log(1.6) from Moser et al.
# 2025; waterbirds from Nummi & Holopainen 2014; nitrate, phosphate and DOC from
# Puttock et al. 2017, Lazar et al. 2015 and Ecke et al. 2017.
# Updated after reading the Swiss theses in full: DOC x1.2 (Berger 2023: +38% in
# summer, +10% in winter in >200 Swiss beaver systems); the wetland-size modifier is
# stronger for nitrate and DOC (Berger 2023: wetland area, not slope, dam age or
# volume, set the extent of nitrate removal and DOC gain); the plant size modifier is
# weaker (Willby et al. 2018 found no effect of wetland area on plant richness, while
# Minnig et al. 2024 found a positive effect of pond size).

simulate <- function(r) {
  a <- runif(1, 0, 2 * pi)  # smooth spatial wave in a random direction
  spatial <- 0.2 * sin(2 * (cos(a) * coords[, 1] + sin(a) * coords[, 2]))
  eta <- log(r$baseline) + (spatial + rnorm(J, 0, 0.2))[site] +
    beaver * (r$eff + X %*% c(r$mA, r$mS, r$mE))[site]
  if (r$family == "count") rnbinom(length(eta), mu = exp(eta), size = r$noise)
  else exp(rnorm(length(eta), eta, r$noise))
}

model <- stan_model("apps/beaver_floodplain.stan")  # compiled once, reused for all responses
terms <- c("beta0", "beta_x[1]", "beta_x[2]", "beta_x[3]")
q <- function(x, p) apply(x, 2, quantile, p)
effects <- coefs <- diag <- NULL
only <- strsplit(Sys.getenv("RESPONSES"), ",")[[1]]   # optional: refit only some responses
for (i in if (length(only)) which(responses$key %in% only) else seq_len(nrow(responses))) {
  r <- responses[i, ]
  set.seed(2026 + i)  # each response has its own seed, so any one can be refitted alone
  y <- simulate(r)
  is_count <- as.integer(r$family == "count")
  stan_data <- list(
    N = 2 * J, J = J, site = site, beaver = beaver, X = X, is_count = is_count,
    y_count = if (is_count) y else integer(0), y_cont = if (is_count) numeric(0) else y,
    M = ncol(B$PHI), PHI = B$PHI, LAMBDA = B$LAMBDA,
    prior_alpha_mean = log(r$baseline), prior_beta0_mean = r$prior_mean,
    prior_beta0_sd = r$prior_sd)
  # with few, nearly Poisson counts a chain can get stuck far from the others; if the
  # chains disagree (R-hat > 1.01), refit with initial values closer to zero
  for (attempt in 1:3) {
    fit <- sampling(model, data = stan_data, chains = 4, iter = 2000, seed = 2026 + attempt,
                    init_r = if (attempt == 1) 2 else 0.5, refresh = 0,
                    control = list(adapt_delta = 0.99, max_treedepth = 12),
                    pars = c("alpha", "beta0", "beta_x", "tau", "sdgp", "lscale", "aux", "delta"))
    if (max(summary(fit)$summary[, "Rhat"], na.rm = TRUE) < 1.01) break
  }
  delta <- as.matrix(fit, pars = "delta")              # draws x floodplains
  pct <- 100 * (exp(delta) - 1)                         # % change, beaver vs control reach
  effects <- rbind(effects, data.frame(
    fp_id = sites$fp_id, key = r$key, effect = apply(pct, 2, median),
    lower = q(pct, .05), upper = q(pct, .95), p_increase = colMeans(delta > 0)))
  b <- as.matrix(fit, pars = terms)
  coefs <- rbind(coefs, data.frame(
    key = r$key, term = c("beta0", "beta_A", "beta_S", "beta_E"),
    truth = c(r$eff, r$mA, r$mS, r$mE),
    prior_mean = c(r$prior_mean, 0, 0, 0), prior_sd = c(r$prior_sd, .25, .25, .25),
    median = apply(b, 2, median), lower = q(b, .05), upper = q(b, .95)))
  s <- summary(fit, pars = c("alpha", terms, "tau", "sdgp", "lscale", "aux"))$summary
  diag <- rbind(diag, data.frame(
    key = r$key, divergences = get_num_divergent(fit),
    max_rhat = round(max(s[, "Rhat"]), 3), min_ess = round(min(s[, "n_eff"]))))
  print(tail(diag, 1))
}
if (length(only)) {  # keep the other responses from the previous run
  old <- function(f, new) rbind(subset(read.csv(f), !key %in% only), new)
  effects <- old("apps/beaver_demo/effects.csv", effects)
  coefs <- old("apps/beaver_demo/coefs.csv", coefs)
  diag <- old("apps/beaver_demo/diagnostics.csv", diag)
  diag <- diag[match(responses$key, diag$key), ]
}
num <- sapply(effects, is.numeric) & names(effects) != "fp_id"  # never round the IDs
effects[num] <- lapply(effects[num], signif, 4)
num <- sapply(coefs, is.numeric); coefs[num] <- lapply(coefs[num], signif, 4)
write.csv(effects, "apps/beaver_demo/effects.csv", row.names = FALSE)
write.csv(coefs, "apps/beaver_demo/coefs.csv", row.names = FALSE)
write.csv(diag, "apps/beaver_demo/diagnostics.csv", row.names = FALSE)
print(diag)
print(aggregate(effect ~ key, effects, median))
