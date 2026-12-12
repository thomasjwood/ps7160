# Federal Reserve Survey of Household Economics and Decisionmaking (SHED), 2013-2025, plus the April
# and July 2020 COVID supplements: Stata public-use files from
# https://www.federalreserve.gov/consumerscommunities/shed_data.htm, saved as labelled gzip .rds,
# with the Fed's codebooks. Cite: Board of Governors of the Federal Reserve System, SHED,
# doi:10.17016/datasets.002. The Fed recommends using the survey weight in every analysis.
suppressPackageStartupMessages(library(haven))
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/shed"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/shed"
zips <- c(setNames(sprintf("shed_%d.zip", 2013:2025), sprintf("shed_%d", 2013:2025)),
          shed_2020_supp_april = "shed_2019_supp_apr2020.zip", shed_2020_supp_july = "shed_2019_supp_sep2020.zip")
for (k in names(zips)) {
  ex <- file.path(dl, sub("\\.zip$", "", zips[[k]])); unzip(file.path(dl, zips[[k]]), exdir = ex, junkpaths = TRUE)
  x <- read_dta(list.files(ex, "\\.dta$", full.names = TRUE)[1])
  f <- file.path(out, paste0(k, ".rds")); saveRDS(x, f, compress = "gzip")
  cat(sprintf("%-22s %6d rows %5d cols %5.1f MB\n", k, nrow(x), ncol(x), file.size(f) / 1e6))
}
cb <- c(shed_2013 = "shed_2013codebook.pdf", shed_2014 = "shed_2014codebook.pdf", shed_2015 = "shed_2015codebook.pdf",
        shed_2016 = "shed_2016codebook.pdf", shed_2017 = "SHED_2017codebook.pdf", shed_2018 = "SHED_2018codebook.pdf",
        shed_2019 = "SHED-2019-codebook.pdf", shed_2020_supp_april = "SHED-2019-codebook-supplemental-survey-april-2020.pdf",
        shed_2020_supp_july = "SHED-2019-codebook-supplemental-survey-july-2020.pdf",
        setNames(sprintf("SHED_%dcodebook.pdf", 2020:2025), sprintf("shed_%d", 2020:2025)))
for (k in names(cb)) file.copy(file.path(dl, cb[[k]]), file.path(out, paste0(k, "_codebook.pdf")), overwrite = TRUE)
