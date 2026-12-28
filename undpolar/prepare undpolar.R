# UNDPOLAR: survey on populism, polarization and democracy in nine European countries (Belgium, Denmark, France, Greece,
# Hungary, the Netherlands, Spain, the UK, Poland), about 1,200 online respondents each (1,529 in Poland), 8 Dec 2021-12 Jan 2022
# Source: DataverseNL, https://doi.org/10.34894/IME1EY, file version 12 (August 2026). Licence CC BY 4.0: cite the dataset.
#   Rscript "prepare undpolar.R" <folder with UNDPOLAR_V12.sav and documents> <output folder>
# undpolar_2021.rds is the authors' SPSS file as released (all 256 variables, labels kept).
# Weights: Weight_GenderAgeEducation_Region (eight countries; Poland has none), Weight_GenderAgeEducation.
# Hungary was asked how much immigration there actually is, not the question the other countries got. Since file version 12 its
# answers are in immigration_actual_right / _left, and immigration_right / _left are missing for Hungary: see updated_immigration_items.R
# The technical report gives N = 11,218; the released file has 11,217 rows.
suppressPackageStartupMessages(library(haven))
a <- commandArgs(TRUE); src <- a[1]; out <- a[2]
d <- read_sav(file.path(src, "UNDPOLAR_V12.sav"), user_na = TRUE)
for (k in names(d)) { attr(d[[k]], "format.spss") <- NULL; attr(d[[k]], "display_width") <- NULL }
stopifnot(nrow(d) == 11217, !anyDuplicated(d$id))
o <- file.path(out, "undpolar_2021.rds"); saveRDS(d, o, compress = "gzip"); print(table(as_factor(d$Country))); cat(dim(d), round(file.size(o) / 1e6, 1), "MB\n")
file.copy(file.path(src, c("technical_report_2026.pdf", "questionnaire_en.pdf", "Updated_Immigration_Items.R", "variables.ods")),
          file.path(out, c("undpolar_technical_report_2026.pdf", "undpolar_questionnaire_en.pdf", "updated_immigration_items.R", "undpolar_variables.ods")), overwrite = TRUE)
