# TISP: Trust in Science and Science-Related Populism, 68 countries, Nov 2022-Aug 2023 (Many Labs study)
# Source: https://osf.io/5c3qd/ (02_data/survey-data). Licence CC BY 4.0.
# Cite: Mede, Cologna, Berger, et al. (2025), Scientific Data 12, 114, doi:10.1038/s41597-024-04100-7; Cologna, Mede, et al. (2025), Nature Human Behaviour 9(4), 713-730, doi:10.1038/s41562-024-02090-5.
#   Rscript "prepare tisp.R" <folder with ds_final.rds, ds_main.rds, core questionnaire> <output folder>
#   tisp_final.rds  69,534 respondents with the authors' weights (the file for analysis)
#   tisp_main.rds   71,922 respondents, before the authors' last exclusions, no weights
# Values are the authors'. Changes: variable labels stored as plain text, blank value labels (unlabelled middle scale points) dropped,
# underscores in value labels turned into spaces, platform IDs (Qualtrics response ID, polling-company ID) left out.
# The demographic and region items came as unlabelled factors: ADD gives them labels, from the core questionnaire (0 = rural, 1 = urban in
# DEM_RESIDENCE is inferred from the questionnaire's order, 1 rural, 2 urban).
# Item wording is in the variable labels and the core questionnaire. Some items allow 99 = don't know: see the value labels.
suppressPackageStartupMessages(library(haven))
edu <- c("Did not attend school" = 1, "Primary education" = 2, "Secondary education" = 3, "Higher education" = 4)
reg <- c("Africa" = 1, "Asia" = 2, "Australia and Oceania" = 3, "Europe" = 4, "Latin America" = 5, "North America" = 6)
ADD <- list(DEM_GENDER = list("What gender do you identify with?", c("Woman" = 0, "Man" = 1, "Self-described" = 2)), DEM_GENDER_male = list("Gender: man", c("No" = 0, "Yes" = 1)),
  DEM_EDU = list("What is your highest completed level of education?", edu), DEM_EDU_uni = list("Education: higher education completed", c("No" = 0, "Yes" = 1)),
  DEM_EDU_collbot2 = list("Education, lowest two categories combined", c("No school or primary education" = 1, "Secondary education" = 2, "Higher education" = 3)),
  BENEFIT_REGION_MOST = list("Which region do you think benefits THE MOST from the work that scientists do?", reg), BENEFIT_REGION_LEAST = list("Which region do you think benefits THE LEAST from the work that scientists do?", reg),
  DEM_RESIDENCE = list("Which of the following best describes the area you live in?", c("Rural" = 0, "Urban" = 1)), DEM_INCOME = list("Household's yearly net income (local currency)", NULL))
a <- commandArgs(TRUE); src <- a[1]; out <- a[2]
for (f in c("final", "main")) {
  d <- readRDS(file.path(src, paste0("ds_", f, ".rds"))); n <- nrow(d)
  d <- tibble::as_tibble(d[setdiff(names(d), c("ID_QUALTRICS", "ID_POLLCMPNY"))])
  for (k in names(ADD)) { v <- if (is.factor(d[[k]])) as.numeric(as.character(d[[k]])) else as.numeric(d[[k]]); l <- ADD[[k]][[2]]
    stopifnot(is.null(l) || all(na.omit(v) %in% l)); d[[k]] <- if (is.null(l)) structure(v, label = ADD[[k]][[1]]) else labelled(v, l, ADD[[k]][[1]]) }
  for (k in names(d)) { lb <- attr(d[[k]], "label"); l <- attr(d[[k]], "labels")
    if (!is.null(lb)) attr(d[[k]], "label") <- trimws(gsub("\\s+", " ", unname(lb)[1]))
    if (!is.null(l)) { l <- l[!is.na(names(l)) & nzchar(names(l))]; names(l) <- gsub("_", " ", names(l)); at <- attr(d[[k]], "label"); v <- as.vector(unclass(d[[k]])); if (is.numeric(v)) d[[k]] <- labelled(as.numeric(v), setNames(as.numeric(l), names(l)), at) } }
  stopifnot(nrow(d) == n, length(unique(d$COUNTRY_NAME)) == 68)
  saveRDS(d, file.path(out, paste0("tisp_", f, ".rds")), compress = "gzip")
  if (f == "final") { t <- rowMeans(sapply(d[grep("^TRUST_SCI_", names(d))], as.numeric), na.rm = TRUE); us <- d$COUNTRY_CODE == "USA"
    cat("trust in scientists, mean of 12 items: weighted", round(weighted.mean(t, d$WEIGHT_GLOBL, na.rm = TRUE), 2), " US", round(weighted.mean(t[us], d$WEIGHT_CNTRY[us], na.rm = TRUE), 2), "\n") }
  cat(f, dim(d), "no label:", names(d)[vapply(d, \(x) is.null(attr(x, "label")), NA)], round(file.size(file.path(out, paste0("tisp_", f, ".rds"))) / 1e6, 1), "MB\n") }
file.copy(file.path(src, "core-questionnaire_english.pdf"), file.path(out, "tisp_core_questionnaire_english.pdf"), overwrite = TRUE)
