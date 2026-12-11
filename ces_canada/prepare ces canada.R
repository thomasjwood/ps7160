# Canadian Election Study 2019 (online + phone), 2021 and 2025: original Stata files from
# Harvard Dataverse (C-Dem), saved as labelled gzip .rds. Licence CC BY-NC 4.0.
#   2025:        doi:10.7910/DVN/2YAQ8D  (v1, May 2026)
#   2021:        doi:10.7910/DVN/XBZHKC  (v3.1)
#   2019 online: doi:10.7910/DVN/DUS88V  (v3.1)
#   2019 phone:  doi:10.7910/DVN/8RHLG1  (v3.1, data file v1.1)
# Download: https://dataverse.harvard.edu/api/access/datafile/<id>?format=original
suppressPackageStartupMessages(library(haven))
dl <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/ces_canada"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/ces_canada"

files <- c(ces_2025 = "ces2025.dta", ces_2021 = "ces2021.orig",
           ces_2019_web = "ces2019_web.dta", ces_2019_phone = "ces2019_phone.orig")
for (k in names(files)) {
  x <- read_dta(file.path(dl, files[[k]]))
  f <- file.path(out, paste0(k, ".rds"))
  saveRDS(x, f, compress = "gzip")
  cat(sprintf("%-15s %6d rows %5d cols %6.1f MB\n", k, nrow(x), ncol(x), file.size(f) / 1e6))
}
