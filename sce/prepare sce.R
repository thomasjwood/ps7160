# New York Fed Survey of Consumer Expectations (SCE): public microdata workbooks from
# https://www.newyorkfed.org/microeconomics/databank.html (core survey 2013 on, and the Credit Access,
# Housing, Job Search, Household Finance, Household Spending, Labor Market and Public Policy modules),
# saved as gzip .rds (every cell read as text, then type-converted, so sparse columns keep their values).
# Codebook and notes sheets are saved as CSV. Licence (FRBNY SCE licence): reuse and redistribution
# allowed; any publication or presentation must carry FRBNY's attribution and disclaimer (see README),
# and may not use FRBNY logos or imply FRBNY endorsement.
suppressPackageStartupMessages({library(readxl); library(data.table)})
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/sce"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/sce"

read_data_sheet <- function(f, s) {
  top <- read_excel(f, sheet = s, n_max = 30, col_names = FALSE, col_types = "text", .name_repair = "minimal")
  hdr <- which(apply(top, 1, function(r) any(tolower(trimws(r)) == "userid", na.rm = TRUE)))[1]
  x <- read_excel(f, sheet = s, skip = hdr - 1, col_types = "text", .name_repair = "unique_quiet")
  x <- as.data.frame(x)
  x <- x[rowSums(!is.na(x)) > 0, , drop = FALSE]
  x[] <- lapply(x, type.convert, as.is = TRUE)
  x
}
save_aux <- function(f, stem) {
  for (s in excel_sheets(f)) if (grepl("codebook|notes", s, ignore.case = TRUE)) {
    d <- read_excel(f, sheet = s, col_names = FALSE, col_types = "text", .name_repair = "minimal")
    fwrite(d, file.path(out, sprintf("%s_%s.csv", stem, gsub("\\s+", "_", tolower(trimws(s))))), col.names = FALSE)
  }
}
books <- c(sce_core_2013_2016 = "frbny-sce-public-microdata-complete-13-16.xlsx",
           sce_core_2017_2019 = "frbny-sce-public-microdata-complete-17-19.xlsx",
           sce_core_2020_2024 = "frbny-sce-public-microdata-20-24.xlsx",
           sce_core_latest    = "frbny-sce-public-microdata-latest.xlsx",
           sce_credit_access  = "frbny-sce-credit-access-complete_microdata.xlsx",
           sce_housing        = "frbny-sce-housing-survey-public-microdata-complete.xlsx",
           sce_job_search     = "sce-job-search-complete-microdata.xlsx",
           sce_household_finance  = "sce_public_hh-finance_quarterly_microdata.xlsx",
           sce_household_spending = "sce-household-spending-microdata.xlsx",
           sce_labor_market   = "sce-labor-microdata-public.xlsx",
           sce_public_policy  = "sce-policy-public-microdata.xlsx")
man <- list()
for (k in names(books)) {
  f <- file.path(dl, books[[k]])
  ds <- grep("^data", excel_sheets(f), ignore.case = TRUE, value = TRUE)
  x <- rbindlist(lapply(ds, function(s) {
    d <- read_data_sheet(f, s)
    if (length(ds) > 1) d$survey_year <- as.integer(gsub("\\D", "", s))   # housing: one sheet per year
    d
  }), fill = TRUE)
  x <- as.data.frame(x)
  stem <- k
  if (k == "sce_core_latest") stem <- sprintf("sce_core_%d_%d", min(x$date) %/% 100, max(x$date) %/% 100)
  fo <- file.path(out, paste0(stem, ".rds")); saveRDS(x, fo, compress = "gzip")
  save_aux(f, stem)
  tcol <- intersect(c("survey_year", "date", "year"), names(x))[1]   # housing: date only from 2022; job search: year
  man[[k]] <- data.frame(file = basename(fo), source = books[[k]], nrow = nrow(x), ncol = ncol(x), period = tcol,
                         first = min(x[[tcol]], na.rm = TRUE), last = max(x[[tcol]], na.rm = TRUE), mb = round(file.size(fo) / 1e6, 1))
  print(man[[k]], row.names = FALSE)
}
fwrite(rbindlist(man), file.path(out, "manifest.csv"))
file.copy(file.path(dl, "frbny-sce-survey-core-module-public-questionnaire.pdf"), out, overwrite = TRUE)
