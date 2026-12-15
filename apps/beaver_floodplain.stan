// Beaver effect on biodiversity and nutrients across Swiss beaver floodplains.
//
// Paired design: each floodplain j has a control reach (beaver = 0) and a beaver
// reach with dams (beaver = 1), each surveyed twice. The beaver effect delta_j (log
// scale) varies between floodplains: part of it is explained by three features of
// the floodplain from the Biber-Auenmodell (Dennis et al. 2023), the rest is a
// floodplain-specific deviation (sd sigma_delta), so effects can differ in size and
// even in direction between sites, as field studies show:
//   A = size of the potential beaver wetland (1.5 m dams, log, standardised)
//   S = share of it already flooded by low 0.5 m dams (standardised)
//   E = elongation of the wetland (log shape index, standardised)
// Spatial structure: a Gaussian process over the floodplain coordinates, using the
// Hilbert-space approximation of Riutort-Mayol et al. (2023) with a squared
// exponential kernel. One program serves counts (negative binomial) and
// concentrations (lognormal).
functions {
  // spectral density of the 2-D squared exponential kernel at the basis eigenvalues
  vector spd_se_2d(matrix lambda, real sdgp, real lscale) {
    return square(sdgp) * 2 * pi() * square(lscale)
           * exp(-0.5 * square(lscale) * (lambda[, 1] + lambda[, 2]));
  }
}
data {
  int<lower=1> N;                       // surveys (2 reaches x 2 visits per floodplain)
  int<lower=1> J;                       // floodplains
  array[N] int<lower=1, upper=J> site;  // floodplain of each reach
  vector<lower=0, upper=1>[N] beaver;   // 0 = control reach, 1 = beaver reach
  matrix[J, 3] X;                       // floodplain features A, S, E
  int<lower=0, upper=1> is_count;       // 1 = species counts, 0 = concentrations
  array[is_count ? N : 0] int<lower=0> y_count;
  vector<lower=0>[is_count ? 0 : N] y_cont;
  int<lower=1> M;                       // number of basis functions
  matrix[J, M] PHI;                     // basis functions at the floodplain coordinates
  matrix[M, 2] LAMBDA;                  // their eigenvalues
  real prior_alpha_mean;                // log of the typical value in a control reach
  real prior_beta0_mean;                // literature-based beaver effect (log scale)
  real<lower=0> prior_beta0_sd;
}
parameters {
  real alpha;                 // log mean in a control reach
  real beta0;                 // beaver effect in an average floodplain
  vector[3] beta_x;           // how the beaver effect changes with A, S, E
  vector[J] z_site;           // floodplain-level deviations (non-centred)
  real<lower=0> tau;
  vector[J] z_delta;          // floodplain-specific beaver effect deviations (non-centred)
  real<lower=0> sigma_delta;
  vector[M] z_gp;             // basis-function weights (non-centred)
  real<lower=0> sdgp;
  real<lower=0> lscale;       // in units of 100 km
  real<lower=0> aux;          // counts: 1/sqrt(phi) of the negative binomial; else lognormal sigma
}
transformed parameters {
  vector[J] f = PHI * (sqrt(spd_se_2d(LAMBDA, sdgp, lscale)) .* z_gp);
  vector[J] delta = beta0 + X * beta_x + sigma_delta * z_delta;  // beaver effect per floodplain
}
model {
  vector[N] eta = alpha + f[site] + tau * z_site[site] + beaver .* delta[site];
  alpha ~ normal(prior_alpha_mean, 1);
  beta0 ~ normal(prior_beta0_mean, prior_beta0_sd);
  beta_x ~ normal(0, 0.25);
  z_site ~ std_normal();
  tau ~ exponential(3);
  z_delta ~ std_normal();
  sigma_delta ~ exponential(2);
  z_gp ~ std_normal();
  sdgp ~ exponential(3);
  lscale ~ inv_gamma(4, 2);
  if (is_count) {
    // 1/sqrt(phi) parameterisation: aux -> 0 recovers the Poisson, and avoids the
    // funnel that a prior on phi itself creates when the data are nearly Poisson
    aux ~ normal(0, 0.5);
    y_count ~ neg_binomial_2_log(eta, inv_square(aux));
  } else {
    aux ~ exponential(2);
    y_cont ~ lognormal(eta, aux);
  }
}
