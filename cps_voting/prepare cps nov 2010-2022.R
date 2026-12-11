# CPS November Voting and Registration Supplements 2010-2022, Census public-use files
# (https://www2.census.gov/programs-surveys/cps/datasets/<year>/supp/). Public domain.
# 2010-2018 are fixed-width. Their layouts (saved as cps_nov<yyyy>_layout.csv) combine
#   - the basic-CPS record layout in effect that November, from Census's text data dictionaries
#     (datasets/2010/basic/jan10dd.txt, 2012/basic/may12dd.txt, 2014/basic/January_2014_Record_Layout.txt,
#      2015/basic/January_2015_Record_Layout.txt for Nov 2016, 2017/basic/January_2017_Record_Layout.txt
#      for Nov 2018), and
#   - the supplement items (PES1 onward) from each year's technical documentation
#     (techdocs/cpsnov<yy>.pdf, via pdftotext -layout).
# 2020 and 2022 come as CSV. As in the 2024 file: all basic and supplement items, weights divided by
# 10,000, nonresponse left as coded (-1 not in universe, -2 don't know, -3 refused, -9 no response).
# From 2022 Census no longer uses -9: supplement nonrespondents are -1, so count turnout over all
# citizen adults (PES1 == 1 / everyone), which is Census's own definition (nonresponse = did not vote).
# Check: weighted share voted / registered among citizen adults vs Census Table A-1.
suppressPackageStartupMessages({library(readr); library(data.table)})
dl  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/cps"
out <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/cps_voting"

census <- data.frame(year = c(2010, 2012, 2014, 2016, 2018, 2020, 2022),
                     voted = c(45.5, 61.8, 41.9, 61.4, 53.4, 66.8, 52.2),
                     registered = c(65.1, 71.2, 64.6, 70.3, 66.9, 72.7, 69.1))
basic_dd <- c("2010" = "dd_2010.txt", "2012" = "dd_2012.txt", "2014" = "dd_2014.txt",
              "2016" = "dd_2015.txt", "2018" = "dd_2017.txt")

parse_layout <- function(txt) {
  L <- iconv(readLines(txt, warn = FALSE, encoding = "latin1"), "latin1", "ASCII", sub = " ")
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
  lay <- rbindlist(res)[order(start)]
  # drop false hits (value lists, frequency tables) that overlap an earlier field
  keep <- rep(TRUE, nrow(lay)); last_end <- 0
  for (k in seq_len(nrow(lay))) { if (lay$start[k] <= last_end) keep[k] <- FALSE else last_end <- lay$end[k] }
  lay[keep]
}

check <- function(x, y) {
  age <- if ("PRTAGE" %in% names(x)) x$PRTAGE else x$PEAGE   # 2010 layout calls it PEAGE (same columns 122-123)
  ca <- age >= 18 & x$PRCITSHP %in% 1:4 & x$PRPERTYP == 2
  w <- x$PWSSWGT[ca]; p1 <- x$PES1[ca]; p2 <- x$PES2[ca]
  v <- round(100 * weighted.mean(p1 == 1, w), 1)
  r <- round(100 * weighted.mean(p1 == 1 | p2 == 1, w), 1)
  cs <- census[census$year == y, ]
  cat(sprintf("%d: %d rows x %d cols | voted %.1f (Census %.1f) | registered %.1f (Census %.1f) | age range %s\n",
              y, nrow(x), ncol(x), v, cs$voted, r, cs$registered, paste(range(age, na.rm = TRUE), collapse = "-")))
}

for (yy in c(10, 12, 14, 16, 18, 20, 22)) {
  y <- 2000 + yy
  if (yy <= 18) {
    supp <- parse_layout(file.path(dl, sprintf("cpsnov%d.txt", yy)))
    s0 <- supp$start[supp$name == "PES1"]
    basic <- parse_layout(file.path(dl, basic_dd[[as.character(y)]]))
    lay <- rbind(basic[end < s0], supp[start >= s0])
    stopifnot(!anyDuplicated(lay$name), all(diff(lay$start) > 0), all(lay$start[-1] > lay$end[-nrow(lay)]))
    fwrite(lay, file.path(out, sprintf("cps_nov%d_layout.csv", y)))
    ids <- intersect(c("HRHHID", "HRHHID2"), lay$name)
    ct <- do.call(cols, c(list(.default = col_double()), setNames(rep(list(col_character()), length(ids)), ids)))
    x <- read_fwf(file.path(dl, sprintf("nov%dpub.dat.gz", yy)),
                  fwf_positions(lay$start, lay$end, lay$name), col_types = ct, progress = FALSE)
    x <- as.data.frame(x)
  } else {
    x <- fread(file.path(dl, sprintf("nov%dpub.csv", yy)), colClasses = list(character = c("HRHHID", "HRHHID2")))
    setnames(x, toupper(names(x))); x <- as.data.frame(x)
  }
  # weights carry four implied decimals in both the fixed-width and CSV releases
  for (w in grep("WGT$", names(x), value = TRUE)) if (max(x[[w]], na.rm = TRUE) > 1e6) x[[w]] <- x[[w]] / 1e4
  check(x, y)
  saveRDS(x, file.path(out, sprintf("cps_nov%d_voting_supplement.rds", y)), compress = "gzip")
}
