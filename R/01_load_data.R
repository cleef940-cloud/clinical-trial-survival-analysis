# Load the Mayo Clinic PBC trial extract from a local copy, a Kaggle attachment,
# the survival package, or the public Rdatasets URL.

PBC_RDATASETS_URL <- "https://vincentarelbundock.github.io/Rdatasets/csv/survival/pbc.csv"

project_root <- function() {
  candidates <- c(".", "..", "/kaggle/working")
  for (path in candidates) {
    if (file.exists(file.path(path, "data", "pbc.csv")) ||
        dir.exists(file.path(path, "R"))) {
      return(normalizePath(path, mustWork = FALSE))
    }
  }
  normalizePath(".", mustWork = FALSE)
}

read_rdatasets_pbc <- function(path_or_url) {
  raw <- utils::read.csv(path_or_url, stringsAsFactors = FALSE, na.strings = c("", "NA", "."))
  if ("rownames" %in% names(raw)) {
    raw$rownames <- NULL
  }
  raw
}

# Recode the Kaggle "Cirrhosis Prediction Dataset" (fedesoriano) to the
# survival::pbc schema. Age in that file is stored in days.
recode_kaggle_cirrhosis <- function(path) {
  raw <- utils::read.csv(path, stringsAsFactors = FALSE, na.strings = c("", "NA"))
  needed <- c("ID", "N_Days", "Status", "Drug", "Age", "Sex")
  if (!all(needed %in% names(raw))) {
    stop("Kaggle cirrhosis file is missing expected columns: ", path)
  }
  status <- ifelse(raw$Status == "D", 2L, ifelse(raw$Status == "CL", 1L, 0L))
  trt <- ifelse(is.na(raw$Drug) | raw$Drug == "", NA_integer_,
                ifelse(grepl("penicillamine", raw$Drug, ignore.case = TRUE), 1L, 2L))
  edema <- ifelse(raw$Edema == "Y", 1, ifelse(raw$Edema == "S", 0.5, 0))
  yn <- function(x) ifelse(x == "Y", 1L, ifelse(x == "N", 0L, NA_integer_))
  data.frame(
    id = raw$ID,
    time = raw$N_Days,
    status = status,
    trt = trt,
    age = raw$Age / 365.25,
    sex = tolower(substr(raw$Sex, 1, 1)),
    ascites = yn(raw$Ascites),
    hepato = yn(raw$Hepatomegaly),
    spiders = yn(raw$Spiders),
    edema = edema,
    bili = raw$Bilirubin,
    chol = raw$Cholesterol,
    albumin = raw$Albumin,
    copper = raw$Copper,
    alk.phos = raw$Alk_Phos,
    ast = raw$SGOT,
    trig = raw$Tryglicerides,
    platelet = raw$Platelets,
    protime = raw$Prothrombin,
    stage = raw$Stage,
    stringsAsFactors = FALSE
  )
}

find_kaggle_cirrhosis <- function() {
  roots <- c("/kaggle/input", "data")
  hits <- unlist(lapply(roots, function(root) {
    if (!dir.exists(root)) return(character(0))
    list.files(root, pattern = "cirrhosis\\.csv$", recursive = TRUE, full.names = TRUE)
  }))
  if (length(hits) == 0) NULL else hits[[1]]
}

load_pbc <- function(prefer_url = TRUE) {
  root <- project_root()
  local_csv <- file.path(root, "data", "pbc.csv")
  kaggle_csv <- find_kaggle_cirrhosis()

  source_used <- NULL
  pbc <- NULL

  if (prefer_url) {
    pbc <- tryCatch(read_rdatasets_pbc(PBC_RDATASETS_URL), error = function(e) NULL)
    if (!is.null(pbc)) source_used <- PBC_RDATASETS_URL
  }
  if (is.null(pbc) && file.exists(local_csv)) {
    pbc <- read_rdatasets_pbc(local_csv)
    source_used <- local_csv
  }
  if (is.null(pbc) && !is.null(kaggle_csv)) {
    pbc <- recode_kaggle_cirrhosis(kaggle_csv)
    source_used <- kaggle_csv
  }
  if (is.null(pbc) && requireNamespace("survival", quietly = TRUE)) {
    data("pbc", package = "survival", envir = environment())
    pbc <- get("pbc", envir = environment())
    source_used <- "survival::pbc"
  }
  if (is.null(pbc) && !prefer_url) {
    pbc <- tryCatch(read_rdatasets_pbc(PBC_RDATASETS_URL), error = function(e) NULL)
    if (!is.null(pbc)) source_used <- PBC_RDATASETS_URL
  }
  if (is.null(pbc)) {
    stop("Could not load the PBC trial data from the URL, local file, Kaggle input, or survival package.")
  }

  attr(pbc, "source_used") <- source_used
  pbc
}
