# Survival analysis of the Mayo Clinic PBC trial

Did D-penicillamine prolong survival versus placebo in primary biliary cholangitis? This repository is a trial-statistician efficacy report on the Mayo Clinic randomized trial (1974-1984). The analysis uses Kaplan-Meier curves with risk tables, the log-rank test, Cox models with confidence intervals, Schoenfeld proportional-hazards checks, restricted mean survival time, and a competing-risks analysis for liver transplant.

## Dataset

Public extract of the Mayo Clinic PBC trial, distributed with the R `survival` package and downloaded from Rdatasets:

- Data: https://vincentarelbundock.github.io/Rdatasets/csv/survival/pbc.csv
- Local copy: `data/pbc.csv` (33 KB)
- Dickson ER, Fleming TR, Wiesner RH, et al. Trial of penicillamine in advanced primary biliary cirrhosis. *N Engl J Med*. 1985;312:1011-1015. https://www.nejm.org/doi/full/10.1056/NEJM198504183121602
- Fleming TR, Harrington DP. *Counting Processes and Survival Analysis*. Wiley; 1991.
- Dickson ER, Grambsch PM, Fleming TR, Fisher LD, Langworthy A. Prognosis in primary biliary cirrhosis: model for decision making. *Hepatology*. 1989;10:1-7.

The file has 418 patients. Efficacy analyses use the 312 randomized patients (158 D-penicillamine, 154 placebo). The other 106 patients declined randomization and are excluded from the treatment comparison. Status is coded 0 = censored, 1 = liver transplant, 2 = death. Time is days from registration.

Kaggle no longer runs R notebooks. The Kaggle deliverable is the Python companion in `notebooks/analysis_python.ipynb`. Both notebooks read the Rdatasets URL with internet enabled. The same Mayo cohort can also be attached as the [Cirrhosis Prediction Dataset](https://www.kaggle.com/datasets/fedesoriano/cirrhosis-prediction-dataset); each notebook recodes that file if the URL is unavailable.

## Methods

- Population: intention-to-treat, randomized patients only.
- Primary endpoint: time to death. Transplant and last contact are censored in the cause-specific analysis.
- Primary comparison: Kaplan-Meier, log-rank test, unadjusted Cox hazard ratio.
- Adjustment: Cox model with the Mayo prognostic covariates age, edema, log bilirubin, albumin, and log prothrombin time.
- Diagnostics: Schoenfeld residuals (`cox.zph`). A model stratified by prothrombin-time tertile is the sensitivity analysis for non-proportional prognostic effects.
- Complementary summaries: RMST at 8 years; composite endpoint of death or transplant; Aalen-Johansen cumulative incidence and Gray's test.

## Key results

All figures below are from the executed analysis in this repository.

| Comparison | Estimate | Uncertainty |
|---|---|---|
| Deaths / transplants | 125 deaths, 19 transplants among 312 patients | Median reverse Kaplan-Meier follow-up 7.14 years |
| Median survival | 8.99 years D-penicillamine; 9.39 years placebo | Log-rank p = 0.750 |
| 5-year survival | 70.8% vs 71.5% | 95% CI 63.7-78.6% vs 64.5-79.2% |
| Unadjusted Cox HR | 1.06 | 95% CI 0.75 to 1.50; p = 0.749 |
| Adjusted Cox HR | 0.87 | 95% CI 0.61 to 1.25; p = 0.461 |
| Stratified adjusted HR | 0.84 | 95% CI 0.58 to 1.22; p = 0.353 |
| Composite death or transplant HR | 1.06 | 95% CI 0.76 to 1.47; p = 0.728 |
| RMST difference at 8 years | -0.06 years | 95% CI -0.65 to 0.54; p = 0.849 |
| 10-year cumulative incidence of death | 54.2% vs 51.4% | Gray's test p = 0.796 |

D-penicillamine did not prolong survival. Every treatment confidence interval includes 1, and the RMST difference is about three weeks. After adjustment, bilirubin (HR 2.41 per log unit), albumin (HR 0.38 per g/dL), prothrombin time, edema, and age remain strong prognostic factors. The adjusted model concordance is 0.84. Those associations describe prognosis. They do not create a treatment effect.

Age was the main baseline imbalance (mean 51.4 vs 48.6 years; SMD 0.27). The adjusted model includes age for that reason.

![Kaplan-Meier overall survival with risk table](figures/km_overall_survival.png)

![Treatment hazard ratios](figures/forest_hazard_ratios.png)

![Cumulative incidence of death and transplant](figures/cumulative_incidence.png)

![Schoenfeld residuals](figures/schoenfeld_residuals.png)

## Assumptions checked

- Treatment satisfied the proportional-hazards check (Schoenfeld p = 0.441).
- In the adjusted model, edema (p = 0.037) and log prothrombin time (p = 0.021) showed non-proportional hazards; the global test p-value was 0.054. Stratifying on prothrombin-time tertiles left the treatment conclusion unchanged.
- Censoring at transplant is a strong assumption. Composite and competing-risks analyses were run because transplant marks advanced disease. Transplant was uncommon (19/312), and those analyses agreed with the primary result.
- Primary covariates used in the adjusted model were complete in the randomized set.

## Limitations

- The public file is the July 1986 analysis extract. Later follow-up and the adverse-event listing are not in this dataset. The 1985 *NEJM* report noted that 22% of penicillamine-treated patients stopped the drug because of side effects.
- 125 deaths give modest precision. The unadjusted interval still includes a 25% reduction and a 50% increase in the death rate.
- Cause of death is not separated in the public status field.
- Care of PBC has changed since the 1980s, so the absolute survival curves describe that era.
- The 106 non-randomized patients are not used to estimate efficacy.

## Python version (Kaggle)

Kaggle has ended R support: new R notebooks cannot be created, and existing R notebooks are view-only ([announcement](https://www.kaggle.com/discussions/product-announcements/751525)). The R analysis remains the primary report. `notebooks/analysis_python.ipynb` is a faithful Python companion for Kaggle, written with `lifelines` and executed with outputs saved.

It uses the same Rdatasets CSV, the same 312 randomized patients, death as the primary event, and the same Cox covariates. Kaplan-Meier curves with risk tables, the log-rank test, Cox hazard ratios, RMST at 8 years, and Aalen-Johansen cumulative incidence match the R numbers at the displayed precision. Examples: unadjusted HR 1.06 (0.75 to 1.50), adjusted HR 0.87 (0.61 to 1.25), log-rank p = 0.750, RMST difference -0.06 years.

Small differences:

- Schoenfeld p-values differ because `lifelines.proportional_hazard_test` and R `cox.zph` are different implementations. Both find no evidence against proportional hazards for treatment. R flagged edema (p = 0.037) and log prothrombin time (p = 0.021); the Python rank-transform test flags log prothrombin time (p = 0.025) and leaves edema at p = 0.089.
- Landmark survival probabilities match. The 95% intervals can differ slightly because the two libraries use different default confidence-interval transformations.
- Gray's test is reported from the R analysis. The Python notebook reproduces the cumulative incidence curves.

`kaggle/kernel-metadata.json` points at the Python notebook with `"language": "python"`.

## Reproduce

R 4.2 or later, plus the packages in `requirements.txt` / `DESCRIPTION`. The Python companion needs the packages in `requirements-python.txt`.

```bash
make analysis          # R analysis: writes figures/ and tables/
make notebook          # re-executes notebooks/analysis.ipynb
make python-notebook   # re-executes notebooks/analysis_python.ipynb
```

Each notebook is self-contained: it installs missing packages, downloads the public CSV, and runs from top to bottom. On Kaggle, use the Python notebook, enable internet, or attach the cirrhosis dataset named above. Replace `KAGGLE_USERNAME` in `kaggle/kernel-metadata.json` before pushing with the Kaggle API.

The executed R notebook is `notebooks/analysis.ipynb`. Reusable R functions live in `R/`.

## Skills demonstrated

- Randomized-trial survival analysis: Kaplan-Meier, risk tables, log-rank, Cox models
- Estimand choices for censoring, transplant as an intercurrent event, and competing risks
- Proportional-hazards diagnostics and a stratified sensitivity analysis
- Uncertainty reporting with confidence intervals and plain-language interpretation
- CONSORT-style population accounting and a baseline balance table
- Reproducible R workflow, with a Python `lifelines` companion that can run on Kaggle
