# Download and convert Arab Barometer waves I-IX (English).
#
# Sources (free of charge; site asks for a short access form, file URLs are
# direct): https://www.arabbarometer.org/survey-data/data-downloads/
# Use policy: https://www.arabbarometer.org/policies/
# ("The Arab Barometer does not allow any full text reproduction of any
# Arab Barometer content on any website other than the Arab Barometer's own
# website" -- hence raw/ is gitignored and only the build script, this
# manifest, and the terms file are committed.)
#
# Output: one labelled .rds per wave/part in this folder (haven::read_sav on
# the English .sav; wave VI was fielded in three parts, kept separate).
# Don't-know/refused codes left as values, as downloaded.

library(haven)

setwd("C:/Users/thoma/Documents/GitHub/ps7160/arab_barometer")

# ---- downloads --------------------------------------------------------------

dir.create("raw/unzipped", showWarnings = FALSE, recursive = TRUE)

downloads <- list(
  list(
    wave = "I",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ABI_English.sav_.zip",
    dest = "raw/ABI_English.sav.zip"
  ),
  list(
    wave = "II",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ABII_English.sav_.zip",
    dest = "raw/ABII_English.sav.zip"
  ),
  list(
    wave = "III",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ABIII_English.sav_.zip",
    dest = "raw/ABIII_English.sav.zip"
  ),
  list(
    wave = "IV",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ABIV_English.sav_.zip",
    dest = "raw/ABIV_English.sav.zip"
  ),
  list(
    wave = "V",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ArabBarometer_WaveV_ENG.zip",
    dest = "raw/ArabBarometer_WaveV_ENG.zip"
  ),
  list(
    wave = "VI",
    part = "1",
    url = "https://www.arabbarometer.org/wp-content/uploads/ENG-Arab-Barometer-Wave-VI-Part-1_DEC.zip",
    dest = "raw/ENG_WaveVI_Part1.zip"
  ),
  list(
    wave = "VI",
    part = "2",
    url = "https://www.arabbarometer.org/wp-content/uploads/ENG-Arab-Barometer-Wave-VI-Part-2-1.zip",
    dest = "raw/ENG_WaveVI_Part2.zip"
  ),
  list(
    wave = "VI",
    part = "3",
    url = "https://www.arabbarometer.org/wp-content/uploads/ENG-Arab-Barometer-Wave-VI-Part-3_DEC.zip",
    dest = "raw/ENG_WaveVI_Part3.zip"
  ),
  list(
    wave = "VII",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/AB7_English_Version6.zip",
    dest = "raw/AB7_English.zip"
  ),
  list(
    wave = "VIII",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ArabBarometer_WaveVIII_English_v2.zip",
    dest = "raw/ArabBarometer_WaveVIII_English_v2.zip"
  ),
  list(
    wave = "IX",
    part = "",
    url = "https://www.arabbarometer.org/wp-content/uploads/ArabBarometer_WaveIX_English_Datasets_NOV_2026.zip",
    dest = "raw/ArabBarometer_WaveIX_English.zip"
  )
)

# only the .sav files are kept locally; when all 11 wave/part .sav files
# are already unzipped there, skip fetching the producer zips entirely
have_savs <- list.files("raw/unzipped", pattern = "\\.sav$", recursive = TRUE)
have_savs <- have_savs[!grepl("__MACOSX", have_savs)]

if (length(have_savs) < length(downloads)) {
  for (d in downloads) {
    if (!file.exists(d$dest)) {
      download.file(
        d$url,
        d$dest,
        mode = "wb"
      )
    }
    exdir <- file.path("raw/unzipped", tools::file_path_sans_ext(basename(d$dest)))
    if (!dir.exists(exdir)) {
      dir.create(exdir, showWarnings = FALSE, recursive = TRUE)
      unzip(
        d$dest,
        exdir = exdir
      )
    }
  }
}

# ---- convert to labelled .rds ----------------------------------------------

sav_files <- list.files("raw/unzipped", pattern = "\\.sav$", recursive = TRUE, full.names = TRUE)
sav_files <- sav_files[!grepl("__MACOSX", sav_files)]

# wave/part label from the file name, so the output name does not depend on
# the producer's folder layout inside each zip
wave_of <- function(path) {
  b <- basename(path)
  if (grepl("WaveIX|Wave_9|AB9", b)) return("IX")
  if (grepl("WaveVIII|Wave_8|AB8", b)) return("VIII")
  if (grepl("AB7_|Wave_7", b)) return("VII")
  if (grepl("Wave_6_Part_1", b)) return("VI.1")
  if (grepl("Wave_6_Part_2", b)) return("VI.2")
  if (grepl("Wave_6_Part_3", b)) return("VI.3")
  if (grepl("WaveV_|Wave_V", b)) return("V")
  if (grepl("ABIV", b)) return("IV")
  if (grepl("ABIII", b)) return("III")
  if (grepl("ABII", b)) return("II")
  if (grepl("ABI_", b)) return("I")
  NA_character_
}

manifest <- list()

for (f in sav_files) {
  w <- wave_of(f)
  if (is.na(w)) {
    warning("no wave match for ", f)
    next
  }
  out <- paste0("arab_barometer_wave", gsub("\\.", "_", w), ".rds")
  d <- read_sav(f)
  saveRDS(
    d,
    out,
    compress = "gzip"
  )
  manifest[[out]] <- data.frame(
    file = out,
    wave = w,
    source_sav = f,
    nrow = nrow(d),
    ncol = ncol(d),
    stringsAsFactors = FALSE
  )
  cat(out, ": ", nrow(d), " rows, ", ncol(d), " cols\n", sep = "")
}

manifest <- do.call(rbind, manifest)
manifest <- manifest[order(manifest$file), ]
write.csv(
  manifest,
  "manifest.csv",
  row.names = FALSE
)
