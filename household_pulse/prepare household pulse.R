# Census Household Pulse Survey (HPS, 2020-2024) and its HTOPS successor (2025-2026):
# one public-use file per week/cycle/month, from https://www2.census.gov/programs-surveys/demo/datasets/hhp/
# Public domain (U.S. federal data). Replicate weights are NOT kept (they would double the folder);
# each wave's Census zip, listed in manifest.csv, has them as *repwgt*.csv, joined on SCRAM/SCRAMID.
# Labels: variable label = question wording (else description / variable label), value labels parsed
# from the "n) text" lines in each wave's Census data dictionary (kept in dictionaries/).
# Supplemental PUFs (Oct/Dec 2024, Feb 2025: a few extra items keyed on SCRAMID) are merged into
# their wave. 2020 weeks 1-12: HWEIGHT comes from Census's separate household-weight files.
suppressPackageStartupMessages({library(data.table); library(haven)})
options(timeout = 3600)
base <- "https://www2.census.gov/programs-surveys/demo/datasets/hhp"
dl   <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/dl/hhp"
out  <- "C:/Users/thoma/AppData/Local/Temp/claude/s/077649093165/scratchpad/ps7160/household_pulse"
dir.create(dl, showWarnings = FALSE, recursive = TRUE)
dir.create(file.path(out, "dictionaries"), showWarnings = FALSE)

# census.gov answers bursts with HTTP 429: pace requests and retry with backoff
retry <- function(f, tries = 8) {
  for (k in seq_len(tries)) {
    r <- tryCatch(f(), error = function(e) e, warning = function(w) w)
    if (!inherits(r, "condition")) return(r)
    Sys.sleep(5 * 2^(k - 1))
  }
  stop(conditionMessage(r))
}
hrefs <- function(u) {
  Sys.sleep(1)
  h <- retry(function() readLines(u, warn = FALSE))
  m <- regmatches(h, gregexpr('href="[^"?/][^"]*"', h))
  gsub('^href="|"$', "", unlist(m))
}

# ---- 1. enumerate waves (cached) ----
wcache <- file.path(dl, "waves.csv")
if (file.exists(wcache)) waves <- fread(wcache, na.strings = "") else {
  waves <- list()
  for (y in 2020:2026) {
    top <- hrefs(sprintf("%s/%d/", base, y))
    for (s in grep("^(wk|cycle)\\d+/$", top, value = TRUE)) {
      z <- grep("_CSV\\.zip$", hrefs(sprintf("%s/%d/%s", base, y, s)), value = TRUE)
      n <- as.integer(gsub("\\D", "", s))
      id <- if (grepl("^wk", s)) sprintf("pulse_%d_wk%02d", y, n) else sprintf("pulse_%d_cycle%02d", y, n)
      waves[[id]] <- data.frame(id = id, year = y, url = sprintf("%s/%d/%s%s", base, y, s, z[1]), supp_url = NA)
    }
    if ("topical/" %in% top) {
      tz <- hrefs(sprintf("%s/%d/topical/", base, y))
      tz <- grep("_CSV\\.zip$", tz, value = TRUE); tz <- tz[!grepl(" |%20", tz)]
      mm <- function(f) {   # month of a topical file: HTOPS_HPS_2502_... or HPS_OCTOBER2024_...
        if (grepl("_\\d{4}_", f)) return(as.integer(substr(sub(".*_(\\d{4})_.*", "\\1", f), 3, 4)))
        match(sub("^HPS_([A-Z]+)\\d{4}_.*", "\\1", f), toupper(month.name))
      }
      for (f in tz[!grepl("Supplemental", tz)]) {
        id <- sprintf("pulse_%d_%02d", y, mm(f))
        sup <- tz[grepl("Supplemental", tz) & sapply(tz, mm) == mm(f)]
        waves[[id]] <- data.frame(id = id, year = y, url = sprintf("%s/%d/topical/%s", base, y, f),
                                  supp_url = if (length(sup)) sprintf("%s/%d/topical/%s", base, y, sup[1]) else NA)
      }
    }
  }
  waves <- rbindlist(waves)[order(id)]
  fwrite(waves, wcache)
}
cat(nrow(waves), "waves\n")

# ---- 2. dictionary parser ----
# Census dictionaries come in several layouts: the variable column is "Variable", "Variable Name",
# "PUF Variable Name" or "SAS Variable Name"; wording is "Question Wording" or "Question text";
# some files spread items over several sheets. Parse every sheet and keep the first label/values found.
is_vhdr <- function(s) grepl("^((PUF|SAS) )?variable( name)?$", trimws(s), ignore.case = TRUE)
# label = question wording; where several items share one wording (select-all grids) the item's
# description is appended; with no wording, the description alone
parse_dict <- function(xlsx) {
  r <- rbindlist(lapply(readxl::excel_sheets(xlsx), function(s) tryCatch(parse_sheet(xlsx, s), error = function(e) NULL)), fill = TRUE)
  if (!nrow(r)) return(NULL)
  first <- function(v) { v <- v[!is.na(v) & nzchar(trimws(v))]; if (length(v)) v[1] else NA_character_ }
  r <- r[!is.na(var) & nzchar(var), .(wording = first(wording), desc = first(desc), values = first(values)), by = var]
  r[, wording := gsub("\\s+", " ", trimws(wording))][, desc := gsub("\\s+", " ", trimws(desc))]
  shared <- r[!is.na(wording), .N, by = wording][N > 1, wording]
  r[, label := fifelse(is.na(wording), desc,
                       fifelse(wording %in% shared & !is.na(desc) & desc != wording, paste0(wording, " - ", desc), wording))]
  r[, .(var, label, values)]
}
parse_sheet <- function(xlsx, sheet) {
  d <- as.data.frame(readxl::read_excel(xlsx, sheet = sheet, col_names = FALSE, col_types = "text", .name_repair = "minimal"))
  names(d) <- paste0("c", seq_along(d))
  hdr <- which(apply(d, 1, function(r) any(is_vhdr(r), na.rm = TRUE)))[1]
  if (is.na(hdr)) return(NULL)
  h <- trimws(unlist(d[hdr, ])); body <- d[-(1:hdr), , drop = FALSE]
  vcol <- which(is_vhdr(h))[1]
  wcol <- grep("wording|question text", h, ignore.case = TRUE)[1]
  # block layout (HPS 2020-2024): the column after Variable holds row types (Description / Values / ...)
  tcol <- vcol + 1
  if (sum(body[[tcol]] %in% c("Description", "Values"), na.rm = TRUE) > 10) {
    vcol_txt <- tcol + 1
    var <- body[[vcol]]; for (i in seq_along(var)[-1]) if (is.na(var[i])) var[i] <- var[i - 1]
    res <- list()
    for (v in unique(na.omit(var))) {
      b <- body[var %in% v, , drop = FALSE]
      desc <- b[[vcol_txt]][b[[tcol]] %in% "Description"][1]
      wording <- if (!is.na(wcol)) b[[wcol]][b[[tcol]] %in% "Description"][1] else NA
      vals <- b[[vcol_txt]][b[[tcol]] %in% "Values"][1]
      res[[v]] <- data.table(var = v, wording = wording, desc = desc, values = vals)
    }
    return(rbindlist(res))
  }
  # flat layout (Oct 2024 on): one row per variable, "Variable Label" and "Values" columns
  dcol <- setdiff(grep("description|label", h, ignore.case = TRUE), vcol)[1]
  valcol <- grep("^values?$|value label", h, ignore.case = TRUE)[1]
  col <- function(k) if (!is.na(k)) body[[k]] else rep(NA_character_, nrow(body))
  data.table(var = trimws(body[[vcol]]), wording = col(wcol), desc = col(dcol), values = col(valcol))[!is.na(var)]
}

val_labels <- function(txt) {
  if (is.na(txt)) return(NULL)
  txt <- gsub("\\n", "\n", txt, fixed = TRUE)   # some dictionaries write newlines as a literal \n
  l <- trimws(unlist(strsplit(txt, "[\r\n]+")))
  m <- regmatches(l, regexec("^(-?\\d+)\\)\\s*(.+)$", l))
  m <- m[lengths(m) == 3]
  if (!length(m)) return(NULL)
  setNames(as.numeric(sapply(m, `[`, 2)), trimws(sapply(m, `[`, 3)))
}

apply_labels <- function(x, dict) {
  n <- 0L
  if (is.null(dict)) return(list(x = x, n = n))
  dict <- dict[var %in% names(x)][!duplicated(var)]
  for (i in seq_len(nrow(dict))) {
    v <- dict$var[i]; lab <- gsub("\\s+", " ", trimws(dict$label[i]))
    vl <- val_labels(dict$values[i])
    if (!is.null(vl) && is.numeric(x[[v]]) && !anyDuplicated(vl) && !anyDuplicated(names(vl)))
      x[[v]] <- labelled(x[[v]], labels = vl)
    if (!is.na(lab) && nzchar(lab)) { attr(x[[v]], "label") <- lab; n <- n + 1L }
  }
  list(x = x, n = n)
}

# download a zip, keep its non-replicate-weight CSV/XLSX files in dir wd
fetch <- function(url, wd) {
  dir.create(wd, showWarnings = FALSE, recursive = TRUE)
  if (length(list.files(wd, "\\.csv$"))) return(invisible())
  zf <- file.path(dl, basename(url))
  retry(function() download.file(gsub(" ", "%20", url), zf, mode = "wb", quiet = TRUE))
  zl <- unzip(zf, list = TRUE)$Name
  keep <- zl[!grepl("repwgt", zl, ignore.case = TRUE) & grepl("\\.(csv|xlsx)$", zl, ignore.case = TRUE)]
  unzip(zf, files = keep, exdir = wd, junkpaths = TRUE)
  unlink(zf)
}

read_wave <- function(wd) {
  csvs <- list.files(wd, "\\.csv$", full.names = TRUE)
  main <- csvs[which.max(file.size(csvs))]
  ids <- intersect(c("SCRAM", "SCRAMID"), names(fread(main, nrows = 0)))
  x <- as.data.frame(fread(main, showProgress = FALSE, colClasses = list(character = ids)))
  dicts <- list.files(wd, "\\.xlsx$", full.names = TRUE)
  dict <- if (length(dicts)) tryCatch(parse_dict(dicts[1]), error = function(e) NULL) else NULL
  list(x = x, dict = dict, dict_file = if (length(dicts)) dicts[1] else NA, csv = basename(main))
}

# ---- 3. download, merge supplements, label, save ----
man <- list()
for (i in seq_len(nrow(waves))) {
  w <- waves[i]
  wd <- file.path(dl, w$id); fetch(w$url, wd)
  r <- read_wave(wd); x <- r$x
  if (!is.na(r$dict_file)) file.copy(r$dict_file, file.path(out, "dictionaries", paste0(w$id, "_dictionary.xlsx")), overwrite = TRUE)
  dict <- r$dict
  if (!is.na(w$supp_url)) {
    swd <- file.path(dl, paste0(w$id, "_supp")); fetch(w$supp_url, swd)
    s <- read_wave(swd)
    stopifnot("SCRAMID" %in% names(s$x), !anyDuplicated(s$x$SCRAMID), all(s$x$SCRAMID %in% x$SCRAMID))
    add <- setdiff(names(s$x), names(x))
    x <- cbind(x, s$x[match(x$SCRAMID, s$x$SCRAMID), add, drop = FALSE])
    dict <- rbindlist(list(dict, s$dict), fill = TRUE)
    if (!is.na(s$dict_file)) file.copy(s$dict_file, file.path(out, "dictionaries", paste0(w$id, "_supplement_dictionary.xlsx")), overwrite = TRUE)
  }
  # 2020 weeks 1-12: household weight released separately (with 80 replicates; only HWEIGHT kept)
  if (grepl("^pulse_2020_wk(0[1-9]|1[0-2])$", w$id)) {
    wk <- as.integer(sub(".*wk", "", w$id))
    h <- retry(function() fread(sprintf("%s/2020/wk%d/pulse2020_puf_hhwgt_%02d.csv", base, wk, wk),
                                select = c("SCRAM", "HWEIGHT"), colClasses = list(character = "SCRAM")))
    k <- match(x$SCRAM, h$SCRAM); stopifnot(!anyNA(k))
    x$HWEIGHT <- h$HWEIGHT[k]
    x <- x[c(setdiff(names(x)[seq_len(match("PWEIGHT", names(x)) - 1)], "HWEIGHT"), "HWEIGHT",
             setdiff(names(x)[match("PWEIGHT", names(x)):ncol(x)], "HWEIGHT"))]
    dict <- rbindlist(list(dict, data.table(var = "HWEIGHT", label = "Household weight (Census separate release, weeks 1-12)", values = NA)), fill = TRUE)
  }
  al <- apply_labels(x, dict); x <- al$x
  f_rds <- file.path(out, paste0(w$id, ".rds"))
  saveRDS(x, f_rds, compress = "gzip")
  man[[w$id]] <- data.frame(file = basename(f_rds), year = w$year, nrow = nrow(x), ncol = ncol(x),
                            vars_labelled = al$n, mb = round(file.size(f_rds) / 1e6, 1),
                            source_csv = r$csv, source_zip = w$url, supplement_zip = w$supp_url)
  cat(sprintf("%-22s %6d x %3d  labelled %3d  %5.1f MB%s\n", w$id, nrow(x), ncol(x), al$n,
              file.size(f_rds) / 1e6, if (!is.na(w$supp_url)) "  (+ supplement)" else ""))
}
fwrite(rbindlist(man), file.path(out, "manifest.csv"))
