# Package loading and Kaggle-safe installation.

required_packages <- function() {
  c(
    "survival", "ggplot2", "dplyr", "tidyr", "survminer",
    "cmprsk", "broom", "patchwork", "scales", "jsonlite"
  )
}

ensure_packages <- function(pkgs = required_packages()) {
  missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0) {
    install.packages(missing, repos = "https://cloud.r-project.org")
  }
  invisible(lapply(pkgs, library, character.only = TRUE))
}
