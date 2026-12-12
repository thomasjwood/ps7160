# CPS September civic engagement and volunteering supplements, Census public-use files
# (https://www2.census.gov/programs-surveys/cps/datasets/<year>/supp/). Public domain.
#   2010-2015  Volunteer Supplement                    (BLS sponsor; sepYYpub.dat.gz, fixed width)
#   2017       Volunteering and Civic Life Supplement   (AmeriCorps/CNCS sponsor; sep17pub.dat.gz)
#   2019, 2021 Volunteering and Civic Life Supplement   (sepYYpub.csv)
#   2023, 2025 Civic Engagement and Volunteering Supplement (sepYYpub.csv)
# Fixed-width layouts (saved as cps_sep<yyyy>_layout.csv) combine the basic-CPS layout in effect that
# September, from Census's text data dictionaries (2010/basic/jan10dd.txt for 2010 and 2011,
# 2012/basic/may12dd.txt, 2013/basic/January_2013_Record_Layout.txt, 2014 and 2015 January record
# layouts, 2017 January record layout), with the supplement items from each year's technical
# documentation (techdocs/cpssep<yy>.pdf or cpssept<yy>.pdf, read with pdftools::pdf_data).
# As in cps_voting: all basic and supplement items, weights divided by 10,000, nonresponse left as coded.
# PWNRWGT is the supplement weight. Replicate-weight files are not included.
# Check: weighted volunteer rate, age 16+, vs BLS "Volunteering in the United States" (2010-2015:
# PES1 or PES2 = 1) and AmeriCorps formal volunteering rate (2017-2023: PRSUPVOL = 1). All ten match.
# 2025 (30.6% here) had no AmeriCorps report to check against when this was built (Dec 2026).
suppressPackageStartupMessages({library(readr); library(data.table); library(pdftools)})
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/cpssep"
dd  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/cps"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/cps_civic"

published <- c("2010" = 26.3, "2011" = 26.8, "2012" = 26.5, "2013" = 25.4, "2014" = 25.3, "2015" = 24.9,
               "2017" = 30.3, "2019" = 30.0, "2021" = 23.2, "2023" = 28.3, "2025" = NA)
basic_dd <- c("2010" = "dd_2010.txt", "2011" = "dd_2010.txt", "2012" = "dd_2012.txt", "2013" = "dd_2013.txt",
              "2014" = "dd_2014.txt", "2015" = "dd_2015.txt", "2017" = "dd_2017.txt")
docs <- c("2010" = "cpssep10.pdf", "2011" = "cpssep11.pdf", "2012" = "cpssep12.pdf", "2013" = "cpssep13.pdf",
          "2014" = "cpssep14.pdf", "2015" = "cpssept15.pdf", "2017" = "cpssep17.pdf", "2019" = "cpssept19.pdf",
          "2021" = "cpssept21.pdf", "2023" = "cpssep23.pdf", "2025" = "cpssep25.pdf")

read_lines <- function(txt) iconv(readLines(txt, warn = FALSE, encoding = "latin1"), "latin1", "ASCII", sub = " ")

# Basic-CPS text dictionaries: name + size, then the location on the same line or within the next 4.
parse_layout <- function(L) {
  used <- logical(length(L)); res <- list()
  for (i in seq_along(L)) {
    m <- regmatches(L[i], regexec("^\\s*([A-Z][A-Z0-9_]{2,})\\s+(\\d{1,3})(\\s|$)", L[i]))[[1]]
    if (length(m) < 3) next
    nm <- m[2]; sz <- as.integer(m[3])
    if (nm %in% names(res) || nm %in% c("FILLER", "PADDING", "NAME")) next
    for (j in i:min(i + 4, length(L))) {
      if (used[j]) next
      loc <- regmatches(L[j], regexec("(\\d{1,4})\\s*-\\s*(\\d{1,4})\\s*$", L[j]))[[1]]
      if (length(loc) == 3) {
        a <- as.integer(loc[2]); b <- as.integer(loc[3])
        if (b - a + 1 == sz) { res[[nm]] <- data.frame(name = nm, start = a, end = b); used[j] <- TRUE; break }
      }
    }
  }
  drop_overlaps(rbindlist(res))
}
drop_overlaps <- function(lay) {   # false hits (value lists, tallies) overlap an earlier field
  lay <- lay[order(start)]
  keep <- rep(TRUE, nrow(lay)); last_end <- 0
  for (k in seq_len(nrow(lay))) { if (lay$start[k] <= last_end) keep[k] <- FALSE else last_end <- lay$end[k] }
  lay[keep]
}

# Supplement items, from word positions in the technical documentation PDF: a variable name in the
# left-hand NAME column, its size just right of it, and "start-end" in the LOCATION column on the same
# baseline. (Plain-text extraction of these PDFs shifts locations onto neighbouring lines.)
supp_layout <- function(pdf) {
  res <- list()
  for (p in pdf_data(pdf)) {
    if (!nrow(p)) next
    # a few names are printed in mixed case (PES8a, pes5g): accept those when they contain a digit
    nm <- p[(grepl("^[A-Z][A-Z0-9_]{2,}$", p$text) | grepl("^[A-Za-z][A-Za-z0-9_]*\\d[A-Za-z0-9_]*$", p$text)) & p$x < 110, ]
    for (k in seq_len(nrow(nm))) {
      same <- p[abs(p$y - nm$y[k]) <= 2, ]; same <- same[order(same$x), ]
      right <- paste(same$text[same$x > 380], collapse = " ")
      loc <- regmatches(right, regexec("(?:^|\\s)(\\d{1,4})\\s*-\\s*(\\d{1,4})$", right, perl = TRUE))[[1]]
      if (length(loc) != 3) next
      a <- as.integer(loc[2]); b <- as.integer(loc[3])
      sz <- suppressWarnings(as.integer(same$text[same$x > nm$x[k] + nm$width[k] & same$x < nm$x[k] + 100][1]))
      if (b < a || (!is.na(sz) && b - a + 1 != sz)) next
      res[[length(res) + 1]] <- data.frame(name = toupper(nm$text[k]), start = a, end = b)
    }
  }
  lay <- rbindlist(res)
  lay <- lay[!duplicated(name) & !name %in% c("FILLER", "PADDING", "NAME")]
  lay <- drop_overlaps(lay[start >= lay$start[lay$name == "PES1"][1]])
  lay
}

check <- function(x, y) {
  age <- if ("PRTAGE" %in% names(x)) x$PRTAGE else x$PEAGE   # 2010-11 layout calls it PEAGE
  vol <- if (y <= 2015) x$PES1 == 1 | x$PES2 == 1 else x$PRSUPVOL == 1
  u <- age >= 16 & x$PRPERTYP == 2 & x$PRSUPINT == 1 & x$PWNRWGT > 0
  r <- round(100 * weighted.mean(vol[u], x$PWNRWGT[u]), 1)
  data.frame(year = y, rows = nrow(x), cols = ncol(x), respondents_16plus = sum(u),
             pop_16plus_m = round(sum(x$PWNRWGT[u]) / 1e6, 1), volunteer_rate = r, published = published[[as.character(y)]])
}

res <- list()
for (y in as.integer(names(docs))) {
  yy <- y %% 100
  if (y <= 2017) {
    supp <- supp_layout(file.path(dl, docs[[as.character(y)]]))
    # the 2013 document prints PES5G's location (983-984) on the page-header line; 2012 and 2014 agree
    if (y == 2013) supp <- drop_overlaps(rbind(supp, data.frame(name = "PES5G", start = 983, end = 984)))
    s0 <- min(supp$start)
    basic <- parse_layout(read_lines(file.path(dd, basic_dd[[as.character(y)]])))
    lay <- rbind(basic[end < s0], supp)
    stopifnot(!anyDuplicated(lay$name), all(lay$start[-1] > lay$end[-nrow(lay)]),
              all(c("PES1", "PES2", "PRSUPINT", "PWNRWGT", "PRPERTYP", "PWSSWGT") %in% lay$name))
    gaps <- supp[-1][start > supp$end[-nrow(supp)] + 1]
    if (nrow(gaps)) cat(y, "supplement gaps before:", paste(gaps$name, collapse = " "), "\n")
    fwrite(lay, file.path(out, sprintf("cps_sep%d_layout.csv", y)))
    ids <- intersect(c("HRHHID", "HRHHID2"), lay$name)
    ct <- do.call(cols, c(list(.default = col_double()), setNames(rep(list(col_character()), length(ids)), ids)))
    x <- read_fwf(file.path(dl, sprintf("sep%02dpub.dat.gz", yy)),
                  fwf_positions(lay$start, lay$end, lay$name), col_types = ct, progress = FALSE)
    x <- as.data.frame(x)
  } else {
    x <- fread(file.path(dl, sprintf("sep%02dpub.csv", yy)), colClasses = list(character = c("HRHHID", "HRHHID2")))
    setnames(x, toupper(names(x))); x <- as.data.frame(x)
  }
  for (w in grep("WGT$", names(x), value = TRUE)) if (max(x[[w]], na.rm = TRUE) > 1e6) x[[w]] <- x[[w]] / 1e4
  res[[as.character(y)]] <- check(x, y); print(res[[as.character(y)]], row.names = FALSE)
  saveRDS(x, file.path(out, sprintf("cps_sep%d_civic_supplement.rds", y)), compress = "gzip")
  file.copy(file.path(dl, docs[[as.character(y)]]), file.path(out, sprintf("cpssep%02d_technical_documentation.pdf", yy)), overwrite = TRUE)
}
chk <- rbindlist(res); chk$mb <- round(file.size(file.path(out, sprintf("cps_sep%d_civic_supplement.rds", chk$year))) / 1e6, 1)
print(chk)
