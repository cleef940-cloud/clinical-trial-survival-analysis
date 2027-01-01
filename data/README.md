# Data

`pbc.csv` is the Mayo Clinic primary biliary cholangitis (PBC) trial extract distributed with the R `survival` package (Therneau) and mirrored by Rdatasets.

- Download URL used by this project: https://vincentarelbundock.github.io/Rdatasets/csv/survival/pbc.csv
- Package documentation: https://stat.ethz.ch/CRAN/web/packages/survival/survival.pdf (object `pbc`)
- Original trial: Dickson ER, Fleming TR, Wiesner RH, et al. Trial of penicillamine in advanced primary biliary cirrhosis. *N Engl J Med*. 1985;312:1011-1015.
- Data appendix: Fleming TR, Harrington DP. *Counting Processes and Survival Analysis*. Wiley; 1991.
- Natural-history model: Dickson ER, Grambsch PM, Fleming TR, Fisher LD, Langworthy A. Prognosis in primary biliary cirrhosis: model for decision making. *Hepatology*. 1989;10:1-7.

The file has 418 rows and 20 clinical variables. The first 312 rows are the randomized trial (treatment coded 1 = D-penicillamine, 2 = placebo). The remaining 106 rows are eligible patients who declined randomization (`trt` missing) and are excluded from the efficacy analysis.

Status coding: 0 = censored, 1 = liver transplant, 2 = death. Time is days from registration to death, transplant, or last contact (July 1986 analysis cut-off).

The extract is public scientific data redistributed with `survival` and on Rdatasets. The committed copy is 33 KB. The analysis notebook downloads the same file from the Rdatasets URL when internet is available, so Kaggle runs do not depend on this folder.

Kaggle alternative: the Cirrhosis Prediction Dataset (https://www.kaggle.com/datasets/fedesoriano/cirrhosis-prediction-dataset) is the same Mayo cohort with renamed columns. The notebook can recode that file if it is attached under `/kaggle/input/`.
