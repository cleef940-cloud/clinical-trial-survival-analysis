# CONSORT-style baseline and efficacy tables.

smd_continuous <- function(x, g) {
  x1 <- x[g == levels(g)[1]]
  x2 <- x[g == levels(g)[2]]
  m1 <- mean(x1, na.rm = TRUE)
  m2 <- mean(x2, na.rm = TRUE)
  s1 <- stats::sd(x1, na.rm = TRUE)
  s2 <- stats::sd(x2, na.rm = TRUE)
  sp <- sqrt((s1^2 + s2^2) / 2)
  if (!is.finite(sp) || sp == 0) return(NA_real_)
  (m2 - m1) / sp
}

smd_binary <- function(x, g, positive) {
  p1 <- mean(x[g == levels(g)[1]] == positive, na.rm = TRUE)
  p2 <- mean(x[g == levels(g)[2]] == positive, na.rm = TRUE)
  p <- (p1 + p2) / 2
  sp <- sqrt(p * (1 - p))
  if (!is.finite(sp) || sp == 0) return(NA_real_)
  (p2 - p1) / sp
}

fmt_mean_sd <- function(x, digits = 1) {
  sprintf(paste0("%.", digits, "f (%.", digits, "f)"), mean(x, na.rm = TRUE), stats::sd(x, na.rm = TRUE))
}

fmt_median_iqr <- function(x, digits = 1) {
  qs <- stats::quantile(x, c(0.5, 0.25, 0.75), na.rm = TRUE)
  sprintf(paste0("%.", digits, "f [%.", digits, "f, %.", digits, "f]"), qs[[1]], qs[[2]], qs[[3]])
}

fmt_n_pct <- function(x, positive) {
  n <- sum(x == positive, na.rm = TRUE)
  d <- sum(!is.na(x))
  sprintf("%d (%.1f%%)", n, 100 * n / d)
}

baseline_table <- function(trial) {
  arms <- levels(trial$arm)
  rows <- list()

  add_row <- function(variable, placebo, dpca, smd = NA_real_, missing = 0L) {
    rows[[length(rows) + 1]] <<- data.frame(
      Variable = variable,
      Placebo = placebo,
      `D-penicillamine` = dpca,
      SMD = ifelse(is.na(smd), "", sprintf("%.2f", smd)),
      Missing = missing,
      stringsAsFactors = FALSE,
      check.names = FALSE
    )
  }

  add_row("N randomized", as.character(sum(trial$arm == arms[1])), as.character(sum(trial$arm == arms[2])))
  add_row("Age, years, mean (SD)",
          fmt_mean_sd(trial$age[trial$arm == arms[1]]),
          fmt_mean_sd(trial$age[trial$arm == arms[2]]),
          smd_continuous(trial$age, trial$arm))
  add_row("Age, years, median [IQR]",
          fmt_median_iqr(trial$age[trial$arm == arms[1]]),
          fmt_median_iqr(trial$age[trial$arm == arms[2]]))
  add_row("Female sex",
          fmt_n_pct(trial$sex[trial$arm == arms[1]], "Female"),
          fmt_n_pct(trial$sex[trial$arm == arms[2]], "Female"),
          smd_binary(trial$sex, trial$arm, "Female"))
  add_row("Histologic stage 4",
          fmt_n_pct(trial$stage[trial$arm == arms[1]], 4),
          fmt_n_pct(trial$stage[trial$arm == arms[2]], 4),
          smd_binary(trial$stage, trial$arm, 4),
          sum(is.na(trial$stage)))
  add_row("Ascites present",
          fmt_n_pct(trial$ascites[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$ascites[trial$arm == arms[2]], 1),
          smd_binary(trial$ascites, trial$arm, 1),
          sum(is.na(trial$ascites)))
  add_row("Hepatomegaly",
          fmt_n_pct(trial$hepato[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$hepato[trial$arm == arms[2]], 1),
          smd_binary(trial$hepato, trial$arm, 1),
          sum(is.na(trial$hepato)))
  add_row("Spider angiomata",
          fmt_n_pct(trial$spiders[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$spiders[trial$arm == arms[2]], 1),
          smd_binary(trial$spiders, trial$arm, 1),
          sum(is.na(trial$spiders)))
  add_row("Edema despite diuretics",
          fmt_n_pct(trial$edema[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$edema[trial$arm == arms[2]], 1),
          smd_binary(trial$edema, trial$arm, 1))
  add_row("Bilirubin, mg/dL, median [IQR]",
          fmt_median_iqr(trial$bili[trial$arm == arms[1]]),
          fmt_median_iqr(trial$bili[trial$arm == arms[2]]),
          smd_continuous(trial$bili, trial$arm))
  add_row("Albumin, g/dL, mean (SD)",
          fmt_mean_sd(trial$albumin[trial$arm == arms[1]], 2),
          fmt_mean_sd(trial$albumin[trial$arm == arms[2]], 2),
          smd_continuous(trial$albumin, trial$arm))
  add_row("Prothrombin time, s, mean (SD)",
          fmt_mean_sd(trial$protime[trial$arm == arms[1]], 2),
          fmt_mean_sd(trial$protime[trial$arm == arms[2]], 2),
          smd_continuous(trial$protime, trial$arm))
  add_row("Platelets, mean (SD)",
          fmt_mean_sd(trial$platelet[trial$arm == arms[1]], 0),
          fmt_mean_sd(trial$platelet[trial$arm == arms[2]], 0),
          smd_continuous(trial$platelet, trial$arm),
          sum(is.na(trial$platelet)))
  add_row("Follow-up, years, median [IQR]",
          fmt_median_iqr(trial$time_years[trial$arm == arms[1]], 2),
          fmt_median_iqr(trial$time_years[trial$arm == arms[2]], 2))
  add_row("Deaths",
          fmt_n_pct(trial$death[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$death[trial$arm == arms[2]], 1))
  add_row("Liver transplants",
          fmt_n_pct(trial$transplant[trial$arm == arms[1]], 1),
          fmt_n_pct(trial$transplant[trial$arm == arms[2]], 1))

  do.call(rbind, rows)
}

hr_row <- function(fit, term, label) {
  s <- summary(fit)
  coefs <- s$coefficients
  ci <- s$conf.int
  if (!term %in% rownames(coefs)) {
    stop("Term not found in model: ", term)
  }
  data.frame(
    Term = label,
    HR = unname(ci[term, "exp(coef)"]),
    LCL = unname(ci[term, "lower .95"]),
    UCL = unname(ci[term, "upper .95"]),
    p = unname(coefs[term, "Pr(>|z|)"]),
    stringsAsFactors = FALSE
  )
}

format_hr_table <- function(df) {
  data.frame(
    Term = df$Term,
    `HR (95% CI)` = sprintf("%.2f (%.2f to %.2f)", df$HR, df$LCL, df$UCL),
    `p-value` = ifelse(df$p < 0.001, "<0.001", sprintf("%.3f", df$p)),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}

km_landmark_table <- function(fit, times = c(1, 3, 5, 8, 10)) {
  s <- summary(fit, times = times, extend = TRUE)
  data.frame(
    Arm = sub("^arm=", "", as.character(s$strata)),
    Year = s$time,
    `N at risk` = s$n.risk,
    Survival = sprintf("%.1f%%", 100 * s$surv),
    `95% CI` = sprintf("%.1f%% to %.1f%%", 100 * s$lower, 100 * s$upper),
    stringsAsFactors = FALSE,
    check.names = FALSE
  )
}
