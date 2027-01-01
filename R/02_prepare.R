# Analysis population, endpoints, and derived covariates.

DAYS_PER_YEAR <- 365.25

prepare_trial <- function(pbc) {
  randomized <- !is.na(pbc$trt)
  trial <- pbc[randomized, , drop = FALSE]

  trial$arm <- factor(
    trial$trt,
    levels = c(2, 1),
    labels = c("Placebo", "D-penicillamine")
  )
  trial$sex <- factor(trial$sex, levels = c("f", "m"), labels = c("Female", "Male"))
  trial$stage_f <- factor(trial$stage, levels = 1:4, labels = paste("Stage", 1:4))
  trial$edema_f <- factor(
    trial$edema,
    levels = c(0, 0.5, 1),
    labels = c("None", "Diuretic-controlled", "Despite diuretics")
  )
  trial$ascites_f <- factor(trial$ascites, levels = c(0, 1), labels = c("No", "Yes"))
  trial$hepato_f <- factor(trial$hepato, levels = c(0, 1), labels = c("No", "Yes"))
  trial$spiders_f <- factor(trial$spiders, levels = c(0, 1), labels = c("No", "Yes"))

  # Primary endpoint: death. Transplant is a competing event and is censored
  # in the cause-specific analysis.
  trial$death <- as.integer(trial$status == 2)
  trial$transplant <- as.integer(trial$status == 1)
  trial$composite <- as.integer(trial$status %in% c(1, 2))
  trial$time_years <- trial$time / DAYS_PER_YEAR

  trial$log_bili <- log(trial$bili)
  trial$log_albumin <- log(trial$albumin)
  trial$log_protime <- log(trial$protime)
  trial$log_copper <- log(trial$copper)
  trial$protime_tertile <- cut(
    trial$protime,
    breaks = stats::quantile(trial$protime, probs = c(0, 1 / 3, 2 / 3, 1), na.rm = TRUE),
    include.lowest = TRUE,
    labels = c("T1 short", "T2 mid", "T3 long")
  )

  trial
}

consort_counts <- function(pbc, trial) {
  list(
    extract_n = nrow(pbc),
    randomized_n = nrow(trial),
    declined_n = sum(is.na(pbc$trt)),
    dpca_n = sum(trial$arm == "D-penicillamine"),
    placebo_n = sum(trial$arm == "Placebo"),
    deaths = sum(trial$death),
    transplants = sum(trial$transplant),
    censored = sum(trial$status == 0),
    deaths_dpca = sum(trial$death[trial$arm == "D-penicillamine"]),
    deaths_placebo = sum(trial$death[trial$arm == "Placebo"]),
    tx_dpca = sum(trial$transplant[trial$arm == "D-penicillamine"]),
    tx_placebo = sum(trial$transplant[trial$arm == "Placebo"])
  )
}
