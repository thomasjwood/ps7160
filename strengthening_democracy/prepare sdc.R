# Strengthening Democracy Challenge megastudy (Main Survey): public OSF data, https://osf.io/jzbnt
# (component https://osf.io/2sv7p). The authors' anonymized file and their recoded analysis file,
# saved as gzip .rds; questionnaire, Read Me, outcome/intervention name tables and coder sheets kept.
# The OSF project sets no licence: cite the paper and the OSF project.
suppressPackageStartupMessages(library(data.table))
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/sdc"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/strengthening_democracy"
for (k in c(anonymized = "SDC - Data - Anonymized.csv", recoded = "SDC - Data - Recoded.csv")) {
  x <- as.data.frame(fread(file.path(dl, k), showProgress = FALSE))
  f <- file.path(out, paste0("sdc_main_", names(which(c(anonymized = "SDC - Data - Anonymized.csv", recoded = "SDC - Data - Recoded.csv") == k)), ".rds"))
  saveRDS(x, f, compress = "gzip")
  cat(sprintf("%-28s %6d rows %4d cols %5.1f MB\n", basename(f), nrow(x), ncol(x), file.size(f) / 1e6))
}
for (f in c("SDC - Data - Outcome Names.csv", "SDC - Data - Intervention Names.csv",
            "SDC - Data - Intervention - Coding J.xlsx", "SDC - Data - Intervention - Coding N.xlsx",
            "SDC - Questionnaire.pdf", "Read Me.pdf"))
  file.copy(file.path(dl, f), file.path(out, f), overwrite = TRUE)
