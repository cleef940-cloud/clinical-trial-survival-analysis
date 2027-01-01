#!/usr/bin/env Rscript
# Scripted reproduction of the PBC trial survival analysis.

args_root <- {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) == 1) {
    normalizePath(file.path(dirname(sub("^--file=", "", file_arg)), ".."))
  } else {
    normalizePath(".")
  }
}
setwd(args_root)

source("R/00_packages.R")
ensure_packages()
source("R/01_load_data.R")
source("R/02_prepare.R")
source("R/03_tables.R")
source("R/04_survival.R")
source("R/05_plots.R")

dir.create("figures", showWarnings = FALSE)
dir.create("tables", showWarnings = FALSE)

pbc <- load_pbc(prefer_url = TRUE)
trial <- prepare_trial(pbc)
counts <- consort_counts(pbc, trial)

baseline <- baseline_table(trial)
utils::write.csv(baseline, "tables/baseline_by_arm.csv", row.names = FALSE)

km_death <- fit_km_death(trial)
km_comp <- fit_km_composite(trial)
lr <- logrank_death(trial)
lr_p <- logrank_pvalue(lr)
cox_u <- cox_unadjusted(trial)
cox_a <- cox_adjusted(trial)
cox_c <- cox_composite(trial)
cox_s <- cox_stratified_protime(trial)
zph_u <- ph_check(cox_u)
zph_a <- ph_check(cox_a)
zph_s <- ph_check(cox_s)
rmst8 <- rmst_by_arm(trial, tau = 8)
rmst10 <- rmst_by_arm(trial, tau = 10)
fu <- reverse_km_followup(trial)
ci <- competing_risks(trial)
cif_tab <- cif_at_times(ci)
gray <- gray_tests(ci)

hr_u <- hr_row(cox_u, "armD-penicillamine", "D-penicillamine vs placebo, unadjusted")
hr_a <- hr_row(cox_a, "armD-penicillamine", "D-penicillamine vs placebo, adjusted")
hr_c <- hr_row(cox_c, "armD-penicillamine", "Composite death or transplant, unadjusted")
hr_s <- hr_row(cox_s, "armD-penicillamine", "Adjusted, stratified by prothrombin tertile")

adj_terms <- c(
  "armD-penicillamine", "age", "edema", "log_bili", "albumin", "log_protime"
)
adj_labels <- c(
  "D-penicillamine vs placebo",
  "Age, per year",
  "Edema score, per unit",
  "log serum bilirubin",
  "Serum albumin, per g/dL",
  "log prothrombin time"
)
adj_hr <- do.call(rbind, Map(function(term, label) hr_row(cox_a, term, label), adj_terms, adj_labels))

utils::write.csv(format_hr_table(adj_hr), "tables/cox_adjusted.csv", row.names = FALSE)
utils::write.csv(km_landmark_table(km_death), "tables/km_landmarks.csv", row.names = FALSE)
utils::write.csv(cif_tab, "tables/cumulative_incidence.csv", row.names = FALSE)
utils::write.csv(as.data.frame(zph_a$table), "tables/schoenfeld_adjusted.csv")

forest_df <- rbind(
  hr_u[, c("Term", "HR", "LCL", "UCL")],
  hr_a[, c("Term", "HR", "LCL", "UCL")],
  hr_c[, c("Term", "HR", "LCL", "UCL")],
  hr_s[, c("Term", "HR", "LCL", "UCL")]
)

save_png(plot_consort(counts), "figures/consort_flow.png", 8.5, 6.4)
save_ggsurvplot(plot_km_with_risk(trial, km_death), "figures/km_overall_survival.png", 9.0, 7.4)
save_png(plot_schoenfeld(zph_a), "figures/schoenfeld_residuals.png", 9.2, 6.6)
save_png(plot_forest(forest_df), "figures/forest_hazard_ratios.png", 8.6, 5.2)
save_png(plot_cif(ci), "figures/cumulative_incidence.png", 9.0, 5.6)

fmt_p <- function(p) ifelse(p < 0.001, "<0.001", sprintf("%.3f", p))
fmt_hr <- function(row) sprintf("%.2f (95%% CI %.2f to %.2f)", row$HR, row$LCL, row$UCL)

med <- summary(km_death)$table
fu_med <- as.numeric(summary(fu)$table["median"])

results <- list(
  source = attr(pbc, "source_used"),
  n_extract = counts$extract_n,
  n_randomized = counts$randomized_n,
  n_dpca = counts$dpca_n,
  n_placebo = counts$placebo_n,
  deaths = counts$deaths,
  transplants = counts$transplants,
  censored = counts$censored,
  median_followup_years = fu_med,
  logrank_chisq = unname(lr$chisq),
  logrank_p = lr_p,
  hr_unadjusted = hr_u$HR,
  hr_unadjusted_lcl = hr_u$LCL,
  hr_unadjusted_ucl = hr_u$UCL,
  hr_unadjusted_p = hr_u$p,
  hr_adjusted = hr_a$HR,
  hr_adjusted_lcl = hr_a$LCL,
  hr_adjusted_ucl = hr_a$UCL,
  hr_adjusted_p = hr_a$p,
  hr_composite = hr_c$HR,
  hr_composite_lcl = hr_c$LCL,
  hr_composite_ucl = hr_c$UCL,
  hr_composite_p = hr_c$p,
  hr_stratified = hr_s$HR,
  hr_stratified_lcl = hr_s$LCL,
  hr_stratified_ucl = hr_s$UCL,
  hr_stratified_p = hr_s$p,
  concordance_adjusted = unname(summary(cox_a)$concordance[1]),
  ph_global_p = unname(zph_a$table["GLOBAL", "p"]),
  ph_treatment_p = unname(zph_a$table["arm", "p"]),
  ph_edema_p = unname(zph_a$table["edema", "p"]),
  ph_protime_p = unname(zph_a$table["log_protime", "p"]),
  median_survival_placebo = unname(med["arm=Placebo", "median"]),
  median_survival_dpca = unname(med["arm=D-penicillamine", "median"]),
  rmst8_placebo = rmst8$rmst[rmst8$arm == "Placebo"],
  rmst8_dpca = rmst8$rmst[rmst8$arm == "D-penicillamine"],
  rmst8_diff = attr(rmst8, "difference")$diff,
  rmst8_diff_lcl = attr(rmst8, "difference")$lcl,
  rmst8_diff_ucl = attr(rmst8, "difference")$ucl,
  rmst8_diff_p = attr(rmst8, "difference")$p,
  gray_death_p = gray$pv[gray$event == "2"],
  gray_transplant_p = gray$pv[gray$event == "1"]
)

jsonlite::write_json(results, "tables/headline_results.json", auto_unbox = TRUE, pretty = TRUE, digits = 6)

cat("Source:", results$source, "\n")
cat("Randomized:", results$n_randomized, " DPCA", results$n_dpca, " placebo", results$n_placebo, "\n")
cat("Deaths:", results$deaths, " transplants:", results$transplants, "\n")
cat("Median follow-up (reverse KM), years:", round(results$median_followup_years, 2), "\n")
cat("Log-rank p:", fmt_p(results$logrank_p), "\n")
cat("Unadjusted HR:", fmt_hr(hr_u), " p", fmt_p(hr_u$p), "\n")
cat("Adjusted HR:", fmt_hr(hr_a), " p", fmt_p(hr_a$p), "\n")
cat("Composite HR:", fmt_hr(hr_c), " p", fmt_p(hr_c$p), "\n")
cat("Stratified adjusted HR:", fmt_hr(hr_s), " p", fmt_p(hr_s$p), "\n")
cat("PH global p:", fmt_p(results$ph_global_p), " treatment p:", fmt_p(results$ph_treatment_p), "\n")
cat("RMST 8y difference (DPCA - placebo):",
    sprintf("%.2f (%.2f to %.2f)", results$rmst8_diff, results$rmst8_diff_lcl, results$rmst8_diff_ucl), "\n")
cat("Gray death p:", fmt_p(results$gray_death_p), " transplant p:", fmt_p(results$gray_transplant_p), "\n")
cat("Wrote figures/ and tables/\n")
print(baseline, row.names = FALSE)
print(format_hr_table(adj_hr), row.names = FALSE)
print(zph_a)
print(cif_tab)
print(gray)
