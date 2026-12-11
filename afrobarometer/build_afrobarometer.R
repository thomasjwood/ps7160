# Download and convert Afrobarometer merged files.
#
# Sources (direct download, no login):
#   R10 (2025, 38 countries): https://www.afrobarometer.org/wp-content/uploads/2026/10/AB_R10.Merge-Dataset_25Feb26.38ctry.release.sav.zip
#   R9  (2023, 39 countries): https://www.afrobarometer.org/wp-content/uploads/2025/06/R9.Merge_39ctry.20Nov23.final_.release_Updated.4Jun25-3.sav
#   Merged-data index: https://www.afrobarometer.org/data/merged-data/
#   Usage policy: https://www.afrobarometer.org/data/data-usage-and-access-policy/
#
# Rounds 1-8 have no direct merged-file links on that page (country files /
# request by email only), so they are not fetched here.
#
# Output: one labelled .rds per round in this folder (haven::read_sav, labels
# kept as downloaded; don't-know/refused codes left as values). Raw .sav/.zip
# files land in raw/ and are gitignored -- re-run this script to rebuild.
#
# Cite: "Afrobarometer Data, [Country(ies)], [Round(s)], [Year(s)],
# available at http://www.afrobarometer.org" and send publications to
# Afrobarometer's head of publications, per the usage policy.

library(haven)

setwd("C:/Users/thoma/Documents/GitHub/ps7160/afrobarometer")

# ---- downloads --------------------------------------------------------------

dir.create("raw/unzipped", showWarnings = FALSE, recursive = TRUE)

downloads <- list(
  list(
    url = "https://www.afrobarometer.org/wp-content/uploads/2026/10/AB_R10.Merge-Dataset_25Feb26.38ctry.release.sav.zip",
    dest = "raw/AB_R10_EN.sav.zip"
  ),
  list(
    url = "https://www.afrobarometer.org/wp-content/uploads/2025/06/R9.Merge_39ctry.20Nov23.final_.release_Updated.4Jun25-3.sav",
    dest = "raw/AB_R9_EN.sav"
  )
)

r10_sav <- "raw/unzipped/AB_R10.Merge Dataset_25Feb26.38ctry.release.sav"

for (d in downloads) {
  # only the .sav files are kept locally; skip fetching the R10 zip when
  # its unzipped .sav is already on disk
  if (grepl("\\.zip$", d$dest) && file.exists(r10_sav)) next
  if (!file.exists(d$dest)) {
    download.file(
      d$url,
      d$dest,
      mode = "wb"
    )
  }
}

if (!file.exists(r10_sav)) {
  unzip(
    "raw/AB_R10_EN.sav.zip",
    exdir = "raw/unzipped"
  )
}

# ---- convert to labelled .rds ----------------------------------------------

files <- list(
  list(
    round = 9,
    year = 2023,
    path = "raw/AB_R9_EN.sav",
    out = "afrobarometer_r09_2023.rds"
  ),
  list(
    round = 10,
    year = 2025,
    path = "raw/unzipped/AB_R10.Merge Dataset_25Feb26.38ctry.release.sav",
    out = "afrobarometer_r10_2025.rds"
  )
)

manifest <- list()

for (f in files) {
  d <- read_sav(f$path)
  saveRDS(
    d,
    f$out,
    compress = "gzip"
  )
  manifest[[f$out]] <- data.frame(
    file = f$out,
    round = f$round,
    year = f$year,
    nrow = nrow(d),
    ncol = ncol(d),
    stringsAsFactors = FALSE
  )
  cat(f$out, ": ", nrow(d), " rows, ", ncol(d), " cols\n", sep = "")
}

manifest <- do.call(rbind, manifest)
write.csv(
  manifest,
  "manifest.csv",
  row.names = FALSE
)
