# Survival estimators, tests, Cox models, RMST, and competing risks.

fit_km_death <- function(trial) {
  survival::survfit(survival::Surv(time_years, death) ~ arm, data = trial)
}

fit_km_composite <- function(trial) {
  survival::survfit(survival::Surv(time_years, composite) ~ arm, data = trial)
}

logrank_death <- function(trial) {
  survival::survdiff(survival::Surv(time_years, death) ~ arm, data = trial)
}

logrank_pvalue <- function(sd) {
  1 - stats::pchisq(sd$chisq, length(sd$n) - 1)
}

cox_unadjusted <- function(trial) {
  survival::coxph(survival::Surv(time_years, death) ~ arm, data = trial)
}

# Covariates follow the Mayo natural-history model (Dickson et al., Hepatology 1989),
# specified here as prognostic adjustment rather than selected from this analysis.
cox_adjusted <- function(trial) {
  survival::coxph(
    survival::Surv(time_years, death) ~ arm + age + edema + log_bili + albumin + log_protime,
    data = trial
  )
}

cox_composite <- function(trial) {
  survival::coxph(survival::Surv(time_years, composite) ~ arm, data = trial)
}

cox_stratified_protime <- function(trial) {
  survival::coxph(
    survival::Surv(time_years, death) ~ arm + age + edema + log_bili + albumin + strata(protime_tertile),
    data = trial
  )
}

ph_check <- function(fit) {
  survival::cox.zph(fit)
}

rmst_by_arm <- function(trial, tau) {
  fit <- fit_km_death(trial)
  printed <- summary(fit, rmean = tau)
  tab <- printed$table
  arms <- sub("^arm=", "", rownames(tab))
  rmst <- as.numeric(tab[, "rmean"])
  se <- as.numeric(tab[, "se(rmean)"])
  out <- data.frame(
    arm = arms,
    tau = tau,
    rmst = rmst,
    se = se,
    lcl = rmst - 1.96 * se,
    ucl = rmst + 1.96 * se,
    stringsAsFactors = FALSE
  )
  # Difference: D-penicillamine minus placebo
  i_p <- which(out$arm == "Placebo")
  i_d <- which(out$arm == "D-penicillamine")
  diff <- out$rmst[i_d] - out$rmst[i_p]
  se_diff <- sqrt(out$se[i_d]^2 + out$se[i_p]^2)
  attr(out, "difference") <- data.frame(
    tau = tau,
    diff = diff,
    se = se_diff,
    lcl = diff - 1.96 * se_diff,
    ucl = diff + 1.96 * se_diff,
    z = diff / se_diff,
    p = 2 * stats::pnorm(-abs(diff / se_diff))
  )
  out
}

reverse_km_followup <- function(trial) {
  # Censoring indicator reversed: event = still observed without death/transplant
  # at last contact is not the target. Follow-up uses reverse Kaplan-Meier:
  # an "event" is being censored (status == 0), deaths and transplants are censored.
  survival::survfit(survival::Surv(time_years, status == 0) ~ 1, data = trial)
}

competing_risks <- function(trial) {
  cmprsk::cuminc(
    ftime = trial$time_years,
    fstatus = trial$status,
    group = trial$arm,
    cencode = 0
  )
}

cif_at_times <- function(ci, times = c(5, 8, 10)) {
  tp <- cmprsk::timepoints(ci, times = times)
  est <- tp$est
  var <- tp$var
  rows <- lapply(seq_len(nrow(est)), function(i) {
    data.frame(
      Curve = rownames(est)[i],
      Year = times,
      CIF = as.numeric(est[i, ]),
      SE = sqrt(as.numeric(var[i, ])),
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  out$LCL <- pmax(0, out$CIF - 1.96 * out$SE)
  out$UCL <- pmin(1, out$CIF + 1.96 * out$SE)
  out
}

gray_tests <- function(ci) {
  tests <- as.data.frame(ci$Tests)
  tests$event <- rownames(tests)
  rownames(tests) <- NULL
  tests
}
