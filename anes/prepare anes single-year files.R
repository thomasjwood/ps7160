# ANES 2016 and 2020 Time Series and the 2016, 2019, 2022 and 2024 Pilot Studies: SPSS files from
# the ANES Data Center (https://electionstudies.org/data-center/), saved as labelled gzip .rds under
# the original file name. The site sits behind a bot check, so the zips are saved by hand from these
# links into `dl` first:
#   2020 TS     https://electionstudies.org/anes_timeseries_2020_spss_20220210/
#   2016 TS     https://electionstudies.org/anes_timeseries_2016_sav/
#   2016 Pilot  https://electionstudies.org/anes_pilot_2016_sav/
#   2019 Pilot  https://electionstudies.org/anes_pilot_2019_sav/
#   2022 Pilot  https://electionstudies.org/anes_pilot_2022_spss_20221114/
#   2024 Pilot  https://electionstudies.org/anes_pilot_2024_sav_20240319/
# Any PDF codebook inside a zip is copied alongside. ANES terms: research use only, no attempt to
# identify respondents, cite ANES.
suppressPackageStartupMessages(library(haven))
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/anes"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/anes"

for (z in list.files(dl, "^anes_.*\\.zip$", full.names = TRUE)) {
  ex <- file.path(dl, sub("\\.zip$", "", basename(z)))
  unzip(z, exdir = ex, junkpaths = TRUE)
  for (s in list.files(ex, "\\.sav$", full.names = TRUE)) {
    x <- read_sav(s)
    f <- file.path(out, sub("\\.sav$", ".rds", basename(s)))
    saveRDS(x, f, compress = "gzip")
    cat(sprintf("%-50s %6d rows %5d cols %5.1f MB\n", basename(f), nrow(x), ncol(x), file.size(f) / 1e6))
  }
  for (p in list.files(ex, "\\.pdf$", full.names = TRUE)) file.copy(p, file.path(out, basename(p)), overwrite = TRUE)
}
