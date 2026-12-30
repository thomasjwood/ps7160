# Survey of Income and Program Participation (SIPP), Census Bureau: the 2018-2025 public-use files with 200 variables under
# their Census names, one row per person per month. Public domain (U.S. federal data).
# These are the redesigned years only. For 1984-2025 in one set of about 50 columns see "prepare sipp long.R" (run after this).
#   https://www.census.gov/programs-surveys/sipp/data/datasets.html
#
#   sipp_full_<years>.rds    all 200 kept variables, two file years at a time (about 1 GB each in memory;
#                            same columns, types and labels, so dplyr::bind_rows() stacks them)
#   sipp_items.csv           one row per variable: topic, label, universe, level, years, n answering by year
#   sipp_value_labels.csv    every answer code and its label by year, as printed in that year's Census dictionary
#   sipp_variables.txt       the variables kept, by topic. Add a name and rerun to keep more (each file has ~5,000)
#
# Added columns: sipp_year (year of the file), ref_year (the year the answers describe = sipp_year - 1),
#   date (first day of the reference month), pid (SSUID + PNUM, the same person across months and waves of a panel)
# * Blank in the Census file = not asked / not in universe -> NA. Census has already imputed item
#   nonresponse. The imputation flags (A...), topcode summaries (..._MED, ..._STD) and replicate weights are left out.
# * Weight: WPFINWGT, a person-month weight. For annual or point-in-time estimates keep one month per person
#   (MONTHCODE == 12 is Census's choice for annual measures and wealth). Household estimates: one row per household,
#   the householder (ERELRPE 1 or 2), without group quarters (TLIVQTR 3). Checked: median THNETWORTH in month 12 is then
#   $166,875 for 2021 and $176,500 for 2022; Census published $166,900 and $176,500 (P70BR-183, P70BR-202). Standard errors need the replicate weights (rw<year>_csv.zip at the source).
# * Person-, household- and year-level answers (education, wealth, food security ...) repeat on all of a person's months.
# * One recode: TRACE. The 2018 file has 21 race codes, later files 10, and 9 and 10 mean different things. 2018 is
#   put on the later scheme (Black-AIAN = 9; every other multiracial group = 10).
# * TLIVQTR 2 in 2018 is "Other", i.e. everything but a house/apartment/flat; group quarters (3) start in 2019.
# * Medical debt (TDEBT_MD, THDEBT_MD) starts with the 2024 file, interview mode (EINTMODE) with 2020: NA before.
# * Labels are the newest wording for each code. TYRENTRY has no value labels: it is a year, but Census bins it
#   differently in each file. Occupation and industry labels follow the newest code list.
suppressPackageStartupMessages({library(data.table); library(haven); library(parallel)})
options(timeout = 3600)
work  <- Sys.getenv("SIPP_WORK", file.path(dirname(tempdir()), "sipp_work"))
out   <- Sys.getenv("SIPP_OUT", "C:/Users/thoma/Documents/GitHub/ps7160/sipp")
bash  <- "C:/Program Files/Git/bin/bash.exe"
years <- 2018:2025
parts <- list(sipp_full_2018_2019 = 2018:2019, sipp_full_2020_2021 = 2020:2021,
              sipp_full_2022_2023 = 2022:2023, sipp_full_2024_2025 = 2024:2025)
base  <- "https://www2.census.gov/programs-surveys/sipp"
dicts <- c("2018_SIPP_Data_Dictionary_v3", "2019_SIPP_Data_Dictionary", "2020_SIPP_Data_Dictionary",
           "2021_SIPP_Data_Dictionary_AUG22", paste0(2022:2025, "_SIPP_Data_Dictionary"))
for (d in c("dl", "docs", "slim", "fst")) dir.create(file.path(work, d), showWarnings = FALSE, recursive = TRUE)
w <- function(...) file.path(work, ...)

v <- readLines(file.path(out, "sipp_variables.txt")); v <- v[!grepl("^#", v) & nzchar(v)]
vars <- rbindlist(lapply(strsplit(v, ": "), \(x) data.table(topic = x[1], var = strsplit(trimws(x[2]), "\\s+")[[1]])))
stopifnot(!anyDuplicated(vars$var))

# ---- 1. download (skips what is already there) ----
get <- function(url, f) for (k in 1:6) {
  if (file.exists(f)) return(invisible())
  tryCatch(download.file(url, paste0(f, ".part"), mode = "wb", quiet = TRUE), error = \(e) Sys.sleep(5 * 2^k), warning = \(e) Sys.sleep(5 * 2^k))
  if (file.exists(paste0(f, ".part"))) file.rename(paste0(f, ".part"), f)
}
for (i in seq_along(years)) { y <- years[i]
  get(sprintf("%s/data/datasets/%d/pu%d_csv.zip", base, y, y),       w("dl",   sprintf("pu%d_csv.zip", y)))
  get(sprintf("%s/data/datasets/%d/pu%d_schema.json", base, y, y),   w("docs", sprintf("schema_%d.json", y)))
  get(sprintf("%s/data/datasets/%d/pu%d_validate.xlsx", base, y, y), w("docs", sprintf("validate_%d.xlsx", y)))
  get(sprintf("%s/tech-documentation/data-dictionaries/%d/%s.pdf", base, y, dicts[i]), w("docs", paste0(dicts[i], ".pdf")))
}

# ---- 2. value labels from the dictionaries ----
# 2021 on: "Name: X ... Possible Values", then "  1. Yes" lines. 2018-2020: a page headed "X   Variable" (or the
# reverse), "Answer List:", then "1    Yes" lines, up to "Status Flag:". Long labels wrap onto the next line.
parse_dict <- function(i) {
  library(data.table)
  y <- years[i]; txt <- w("docs", sprintf("dict_%d.txt", y))
  if (!file.exists(txt)) system2("pdftotext", c("-layout", shQuote(w("docs", paste0(dicts[i], ".pdf"))), shQuote(txt)))
  L <- readLines(txt, warn = FALSE); bad <- !validUTF8(L); L[bad] <- iconv(L[bad], "windows-1252", "UTF-8", sub = "")
  L <- strsplit(gsub("\f", "\n@@PAGE\n", paste(L, collapse = "\n"), fixed = TRUE), "\n", fixed = TRUE)[[1]]
  old <- y <= 2020
  hd <- if (old) "^\\s*(?:Variable\\s+([A-Z][A-Z0-9_]+)|([A-Z][A-Z0-9_]+)\\s+Variable)\\s*$" else "^\\s*Name:\\s*([A-Z][A-Z0-9_]+)()\\s*$"
  s  <- grep(hd, L, perl = TRUE); nm <- sub(hd, "\\1\\2", L[s], perl = TRUE)
  e  <- c(s[-1] - 1, length(L)); k <- nm %in% vars$var
  rx <- if (old) "^\\s*(-?\\d+)\\s{2,}(\\S.*?)\\s*$" else "^\\s*(-?\\d+)\\.\\s+(\\S.*?)\\s*$"
  rbindlist(Map(function(n, a, b) {
    B <- L[a:b]; p <- grep(if (old) "Answer List:" else "Possible Values", B)[1]
    u <- paste(B[1:(if (is.na(p)) length(B) else p)], collapse = " ")
    uni <- if (old) NA_character_ else trimws(gsub("\\s+", " ", sub(".*Universe Description:(.*?)Length:.*", "\\1", u, perl = TRUE)))
    lev <- if (old) NA_character_ else trimws(sub(".*File:\\s*([A-Za-z-]+).*", "\\1", u))
    val <- integer(); lab <- character(); open <- FALSE
    if (!is.na(p) && p < length(B)) for (l in B[(p + 1):length(B)]) {
      if (old && grepl("Status Flag:", l)) break
      if (!nzchar(trimws(l)) || grepl("^\\s*\\d{1,4}\\s*$", l)) next
      if (grepl("^@@PAGE|Printed On|Topic:|Subtopic|^\\s*Variable|^\\s*Value:|M(in|ax)(imum)?:", l)) { open <- FALSE; next }
      if (grepl(rx, l, perl = TRUE)) {
        val <- c(val, as.integer(sub(rx, "\\1", l, perl = TRUE))); lab <- c(lab, sub(rx, "\\2", l, perl = TRUE)); open <- TRUE
      } else if (open) lab[length(lab)] <- paste(lab[length(lab)], trimws(l))
    }
    if (!length(val)) { val <- NA_integer_; lab <- NA_character_ }
    data.table(sipp_year = y, var = n, value = val, label = gsub("\\s+", " ", lab), universe = uni, level = lev)
  }, nm[k], s[k], e[k]))
}
# ---- 3. pull the kept columns out of each 3-5 GB csv by streaming (no unzipping to disk, no memory use) ----
slim <- function(y) {
  z <- w("dl", sprintf("pu%d_csv.zip", y)); f <- w("slim", sprintf("pu%d.psv", y)); if (file.exists(f)) return(f)
  h <- strsplit(readLines(unz(z, sprintf("pu%d.csv", y)), 1), "|", fixed = TRUE)[[1]]
  system2(bash, c("-c", shQuote(sprintf("unzip -p '%s' | cut -d'|' -f%s > '%s.part' && mv '%s.part' '%s'", z,
                                        paste(which(h %in% vars$var), collapse = ","), f, f, f))))
  f
}
to_fst <- function(y) {
  library(data.table); setDTthreads(2)
  f <- w("fst", sprintf("pu%d.fst", y)); if (file.exists(f)) return(f)
  d <- fread(slim(y), sep = "|", na.strings = "", colClasses = list(character = "SSUID"), integer64 = "double")
  lg <- names(d)[vapply(d, is.logical, NA)]; if (length(lg)) d[, (lg) := lapply(.SD, as.integer), .SDcols = lg]
  setorder(d, SSUID, PNUM, MONTHCODE)
  fst::write_fst(d, f, compress = 30); f
}
stage <- function(fun, x, n) { cl <- makeCluster(n); on.exit(stopCluster(cl))
  clusterExport(cl, c("w", "work", "vars", "years", "dicts", "bash", "slim")); parLapplyLB(cl, x, fun) }
vl <- rbindlist(stage(parse_dict, seq_along(years), 4)); invisible(stage(slim, years, 4)); invisible(stage(to_fst, years, 2))

# ---- 4. labels: newest wording for each code, newest variable label ----
vl[var == "EEDGRADE" & value == 1, label := "1st"]   # two labels the PDF text layer splits across columns
vl[var == "EEDGRADE" & value == 18, label := "College year 6+ (Second year or higher in graduate or professional school)"]
fwrite(vl[!is.na(value), .(var, value, sipp_year, label)][order(match(var, vars$var), value, sipp_year)], file.path(out, "sipp_value_labels.csv"))
# no labels for years, IDs and a count, where the dictionary lists only some values
lab_of <- vl[!is.na(value) & !var %in% c("TYRENTRY", "SPANEL", "SHHADID", "RFOODR")][order(sipp_year)][, .(label = last(label)), by = .(var, value)][order(var, value)]
sch <- rbindlist(lapply(years, \(y) { s <- jsonlite::fromJSON(w("docs", sprintf("schema_%d.json", y))); data.table(sipp_year = y, var = s$name, vlabel = gsub("\\s+", " ", trimws(s$label))) }))
vars[sch[, .(label = last(vlabel)), by = var], label := i.label, on = "var"]
vars[vl[sipp_year == max(years), .(universe = universe[1], level = level[1]), by = var], `:=`(universe = i.universe, level = i.level), on = "var"]

# ---- 5. assemble column by column and save ----
nn <- list()
col_part <- function(v, ys) {
  x <- lapply(ys, function(y) { f <- w("fst", sprintf("pu%d.fst", y)); m <- fst::metadata_fst(f)
    r <- if (v %in% m$columnNames) fst::read_fst(f, columns = v)[[1]] else rep(NA_integer_, m$nrOfRows)
    if (v == "TRACE" && y == 2018) r <- fcase(r <= 8L, r, r == 10L, 9L, r >= 9L, 10L)
    nn[[length(nn) + 1]] <<- data.table(var = v, sipp_year = y, n = sum(!is.na(r))); r })
  x <- unlist(x, use.names = FALSE)
  dbl <- any(vapply(years, \(y) { f <- w("fst", sprintf("pu%d.fst", y)); m <- fst::metadata_fst(f)   # same type in both parts
    k <- match(v, m$columnNames); !is.na(k) && m$columnBaseTypes[k] == 5L }, NA))
  if (dbl) x <- as.numeric(x)
  l <- lab_of[var == v]; vb <- vars[var == v, label]
  if (nrow(l) && is.numeric(x)) labelled(x, setNames(if (is.integer(x)) l$value else as.numeric(l$value), l$label), vb)
  else structure(x, label = vb)
}
for (p in names(parts)) { ys <- parts[[p]]
  k <- vars$var
  d <- lapply(setNames(k, k), col_part, ys = ys)
  y <- rep(ys, vapply(ys, \(y) fst::metadata_fst(w("fst", sprintf("pu%d.fst", y)))$nrOfRows, 1))
  add <- list(sipp_year = structure(as.integer(y), label = "SIPP file year (interviews)"),
              ref_year  = structure(as.integer(y - 1L), label = "Reference year the answers describe (sipp_year - 1)"),
              date      = structure(as.Date(ISOdate(y - 1L, as.integer(d$MONTHCODE), 1)), label = "Reference month (first day)"),
              pid       = structure(paste0(d$SSUID, "_", as.integer(d$PNUM)), label = "Person ID: SSUID + PNUM, constant across months and waves"))
  d <- tibble::new_tibble(c(add, d), nrow = length(y))
  saveRDS(d, file.path(out, paste0(p, ".rds")))
  cat(p, dim(d), format(object.size(d), "GB"), file.size(file.path(out, paste0(p, ".rds"))) / 2^20, "MB\n"); rm(d, add, y); invisible(gc())
}
nw <- dcast(unique(rbindlist(nn)), var ~ paste0("n_", sipp_year), value.var = "n")
items <- merge(vars, nw, by = "var", sort = FALSE)[match(vars$var, var)]
items[, years := apply(.SD, 1, \(r) { k <- years[r > 0]; if (length(k)) paste0(min(k), "-", max(k)) else "" }), .SDcols = paste0("n_", years)]
fwrite(items[, c("var", "topic", "label", "level", "universe", "years", paste0("n_", years)), with = FALSE], file.path(out, "sipp_items.csv"))
