# OPM Federal Employee Viewpoint Survey (FEVS), public release data files 2010-2024
# Source: https://www.opm.gov/fevs/public-data-file/ (zips <year>_opm_fevs_prdf_revised.zip: csv + codebook)
#   Rscript "prepare fevs.R" <folder with the zips> <output folder> [years, e.g. 2010,2011]   (years can run in parallel; then once with "combine")
#   fevs_<year>.rds       one row per respondent, every column of OPM's file, original variable names
#   fevs_items.csv        year x variable: wording, answer labels, n answering, n "do not know / no basis to judge"
#   codebooks/            OPM's codebooks and read-me files
# These are OPM's REVISED (2025-2026) releases. OPM removed one or more items and some demographic columns from every
# year under Executive Order 14151; the codebooks mark them ("Item has been redacted..."). They are not in these files.
# Labels: variable label = question wording, value labels = answer choices, both parsed from that year's codebook
# (Word 2010-2013, Excel 2014-2024). Letter-coded demographics (A, B, ...) stay letters, with labels.
# "X" (do not know / no basis to judge / no support required) is the tagged missing value NA(x): is.na() is TRUE,
# haven::na_tag() returns "x", and haven::as_factor() shows the label. Blank = not answered or suppressed by OPM.
# Weight: POSTWT. Item numbers change between years: match on wording (fevs_items.csv), not on the Q number.
# Codebook problems handled in FIX(): age codes 2010-2011, collapsed demographics 2012, minority codes 2016, items 34 and 60.
# Check: Employee Engagement Index (15 items, weighted % positive) against OPM's published government-wide index.
suppressPackageStartupMessages({library(data.table); library(haven); library(readxl); library(officer); library(stringr)})
a <- commandArgs(TRUE); src <- a[1]; out <- a[2]; if (length(a) > 2 && a[3] == "combine") { f <- sprintf("%s/items_%d.csv", out, 2010:2024); fwrite(rbindlist(lapply(f, fread, colClasses = "character")), file.path(out, "fevs_items.csv")); unlink(f); quit(save = "no") }
years <- if (length(a) > 2) as.integer(strsplit(a[3], ",")[[1]]) else 2010:2024
dir.create(file.path(out, "codebooks"), FALSE, TRUE)
sq <- \(s) str_squish(str_replace_all(str_replace_all(s, "[\u2018\u2019]", "'"), "[\u201c\u201d]", "\""))
sheet <- \(f, s) { x <- as.data.frame(suppressMessages(read_excel(f, s, col_names = FALSE, col_types = "text", .name_repair = "minimal"))); names(x) <- paste0("c", seq_along(x)); x[] <- lapply(x, sq); x }
item <- \(var, text, code, label) data.table(var = toupper(var), text = text, code = as.character(code), label = label)

from_word <- function(f) {                                                     # 2010-2013
  d <- docx_summary(read_docx(f)); d <- d[!is.na(d$text) & nzchar(str_trim(d$text)), ]
  p <- d[d$content_type == "paragraph", ]; t <- unlist(strsplit(p$text, "\n")); raw <- t; t <- sq(t); keep <- nzchar(t); raw <- raw[keep]; t <- t[keep]
  vl <- grep("^VALUE LABELS|^Q1 ?(TO|-|\u2013)", t, TRUE); vl <- vl[vl > 20][1]
  q <- str_match(t[seq_len(vl - 1)], "^(\\d+)\\. ?(.*)$"); q <- q[!is.na(q[, 1]), ]
  dem <- grep("^D[A-Z]{3,}$", t); end <- grep("^Additional Variables", t)[1]
  res <- list(); cur <- NULL
  for (i in vl:(dem[1] - 1)) {
    h <- str_match(t[i], "^Q(\\d+)\\s*(?:(?:TO|-|\u2013)\\s*Q?(\\d+))?$")
    if (!is.na(h[1])) { cur <- as.integer(h[2]):as.integer(if (is.na(h[3])) h[2] else h[3]); next }
    v <- str_match(t[i], "^([0-9X])\\s*\"\\s*(.*?)\\s*\"$"); if (is.na(v[1])) next
    res[[length(res) + 1]] <- item(paste0("Q", cur), q[match(cur, q[, 2]), 3], v[2], v[3])
  }
  for (k in seq_along(dem)) { b <- t[(dem[k] + 1):(c(dem[-1], end)[k] - 1)]; code <- str_match(b, "^(?:\\[(\\w)\\]|(\\w)(?= \"))\\s*\"?(.*?)\"?$")
    has <- !is.na(code[, 1]); text <- if (!has[1] && t[dem[k]] != "DMINORITY") b[1] else if (!has[1]) b[1] else "Minority status"
    op <- if (!has[1]) seq_along(b)[-1] else seq_along(b)
    cc <- if (any(has)) ifelse(is.na(code[op, 2]) | code[op, 2] == "", code[op, 3], code[op, 2]) else LETTERS[seq_along(op)]
    res[[length(res) + 1]] <- item(t[dem[k]], text, cc, if (any(has)) code[op, 4] else b[op]) }
  units <- str_match(raw, "^\\s*([A-Z]{2}[A-Z0-9]{0,6})\\s*\\t+\\s*(.+)$"); units <- units[!is.na(units[, 1]), 2:3, drop = FALSE]
  cells <- d[d$content_type == "table cell", ]
  if (nrow(cells)) { ct <- as.data.table(cells)[, .(code = sq(text[cell_id == 1][1]), name = str_remove_all(sq(text[cell_id == 2][1]), "^\"|\"$")), by = .(doc_index, row_id)]; units <- rbind(units, as.matrix(ct[grepl("^[A-Z]{2}[A-Z0-9]{0,6}$", code), .(code, name)])) }
  list(items = rbindlist(res), units = units)
}
from_grid <- function(f) {                                                      # 2014-2019
  res <- list(); x <- sheet(f, "Core Survey Items"); codes <- NULL; stem <- ""
  for (i in seq_len(nrow(x))) { r <- unlist(x[i, ]); v <- r[3:min(8, length(r))]
    if (is.na(r[1]) && any(v %in% c(1:5, "X"))) { codes <- v; stem <- ""; next }
    if (is.na(r[1]) && !is.na(r[2]) && all(is.na(v))) { stem <- r[2]; next }
    if (is.na(r[1]) || !grepl("^\\d+$", r[1]) || all(is.na(v))) next
    k <- !is.na(v) & !is.na(codes); res[[length(res) + 1]] <- item(paste0("Q", r[1]), str_squish(paste(stem, str_remove(r[2], "^\\d+\\. "))), codes[k], v[k]) }
  fill <- \(z) { i <- cumsum(!is.na(z)); z[!is.na(z)][replace(i, i == 0, NA)] }
  d <- sheet(f, "Demographics")[-1, ]; d <- d[!is.na(d$c1) | !is.na(d$c3), ]; d$v <- fill(d$c1)
  res[[length(res) + 1]] <- as.data.table(d)[, item(v[1], c2[1], c3[!is.na(c3)], c4[!is.na(c3)]), by = .(g = v)][, g := NULL]
  if ("Shutdown" %in% excel_sheets(f)) { s <- sheet(f, "Shutdown")[-1, ]; s <- s[!is.na(s$c1) | !is.na(s$c3), ]; s$v <- fill(s$c1); st <- s$c2[s$c1 %in% "75"]
    res[[length(res) + 1]] <- as.data.table(s)[v != "75", item(paste0("Q", v[1]), if (grepl("_", v[1])) paste(st, "-", c4[1]) else c2[1], c3[!is.na(c3)], c4[!is.na(c3)]), by = .(g = v)][, g := NULL] }
  u <- sheet(f, "Work Unit Information"); u <- u[grepl("^[A-Z]{2}[A-Z0-9]{0,6}$", u$c1) & !is.na(u$c2), ]
  list(items = rbindlist(res), units = as.matrix(u[, 1:2]))
}
from_list <- function(f) {                                                      # 2020-2024
  sh <- excel_sheets(f); fill <- \(z) { i <- cumsum(!is.na(z)); z[!is.na(z)][replace(i, i == 0, NA)] }
  it <- rbindlist(lapply(grep("Survey Items|Demographics", sh, value = TRUE), \(s) { x <- as.data.table(sheet(f, s))[-1][!is.na(c1) | !is.na(c3)]; x[, v := fill(c1)]; x[, t := c2[!is.na(c2)][1], by = v]
    x[!is.na(c3), item(v, t, c3, c4)] }))
  u <- sheet(f, grep("Agency", sh, value = TRUE)[1])[-1, ]; list(items = it, units = as.matrix(u[!is.na(u$c1), 1:2]))
}
# Codes in the data that OPM's codebook lists differently. FIX replaces the codebook's answer list
FIX <- function(I, y) {
  put <- \(who, code, label) { k <- I$var == who; I <<- rbind(I[!k], item(who, I$text[k][1], code, label)) }
  if (y %in% 2010:2011) put("DAGEGRP", LETTERS[2:6], c("29 and under", "30-39", "40-49", "50-59", "60 or older"))   # unlettered in the codebook; the data start at B
  if (y == 2012) {     # the revised file has the collapsed categories but its codebook still lists the full ones. Read from the 2011 and 2013 shares
    put("DSUPER", c("A", "B"), c("Non-Supervisor/Team Leader", "Supervisor/Manager/Executive"))
    put("DAGEGRP", c("A", "B"), c("Under 40", "40 or older"))
    put("DFEDTEN", c("A", "B"), c("10 or fewer years (inferred)", "More than 10 years (inferred)"))
    put("DRETIRE", c("A", "B"), c("Within five years", "Not within five years"))
    put("DLEAVING", LETTERS[1:4], c("No", "Yes, to take another job within the Federal Government", "Yes, to take another job outside the Federal Government", "Yes, other")) }
  if (y == 2016) put("DMINORITY", c("A", "B"), c("Minority", "Non-minority"))                        # codebook says 1, 2; 2017-2019 use A, B
  if (y == 2014) I <- rbind(I, item("Q34", "Item 34: wording redacted from OPM's 2014 codebook, but the answers are still in OPM's file", c(5:1, "X"),
    c("Strongly Agree", "Agree", "Neither Agree nor Disagree", "Disagree", "Strongly Disagree", "Do Not Know")))
  if (y %in% 2014:2019) I <- rbind(I, item("Q60", I$text[I$var == "Q60"][1], "X", "Do Not Know"))      # answer used in the data, listed in the 2010-2013 codebooks
  I
}
ENG <- c("Q3|Q4|Q6|Q11|Q12", "Q47|Q48|Q49|Q51|Q52", "Q53|Q54|Q56|Q60|Q61")         # intrinsic, supervisors, leaders (2010-2019 numbering)
ENG_TEXT <- list(c("I feel encouraged to come up with new and better ways of doing things.", "My work gives me a feeling of personal accomplishment.", "I know what is expected of me on the job.",
    "My talents are used well in the workplace.", "I know how my work relates to the agency's goals."),
  c("Supervisors in my work unit support employee development.", "My supervisor listens to what I have to say.", "My supervisor treats me with respect.", "I have trust and confidence in my supervisor.", "Overall, how good a job do you feel is being done by your immediate supervisor?"),
  c("In my organization, senior leaders generate high levels of motivation and commitment in the workforce.", "My organization's senior leaders maintain high standards of honesty and integrity.", "Managers communicate the goals of the organization.",
    "Overall, how good a job do you feel is being done by the manager directly above your immediate supervisor?", "I have a high level of respect for my organization's senior leaders."))
PUB <- c("2010" = NA, "2011" = NA, "2012" = NA, "2013" = NA, "2014" = NA, "2015" = NA, "2016" = NA, "2017" = 67, "2018" = 68, "2019" = 68, "2020" = 72, "2021" = 71, "2022" = NA, "2023" = 72, "2024" = 73)   # OPM releases and index tables

for (y in years) {
  z <- file.path(src, sprintf("%d_opm_fevs_prdf_revised.zip", y)); tmp <- file.path(tempdir(), y); dir.create(tmp, FALSE)
  l <- unzip(z, list = TRUE)$Name; l <- l[!grepl("/$", l)]; unzip(z, exdir = tmp, junkpaths = TRUE)
  fs <- list.files(tmp, full.names = TRUE); csv <- fs[grepl("csv$", fs)]; docs <- fs[!grepl("csv$", fs)]; cb <- docs[grepl("codebook", docs, TRUE)]
  file.copy(docs, file.path(out, "codebooks", gsub(" ", "_", ifelse(grepl(y, basename(docs)), basename(docs), paste0(y, "_", basename(docs))))), overwrite = TRUE)
  B <- if (y <= 2013) from_word(cb) else if (y <= 2019) from_grid(cb) else from_list(cb)
  I <- unique(B$items[!is.na(label)], by = c("var", "code")); I[, label := str_replace(label, "^No Basis to Judge.*", "No basis to judge")]
  I <- FIX(I, y)
  units <- as.data.table(B$units); setnames(units, c("code", "name")); units <- unique(units[!is.na(name)], by = "code")
  x <- fread(csv, colClasses = "character", na.strings = c("", "NA")); unlink(tmp, recursive = TRUE); n <- nrow(x); rep <- list()
  for (k in names(x)) {
    K <- toupper(k); v <- str_trim(x[[k]]); d <- I[var == K]
    if (K == "POSTWT") { set(x, j = k, value = as.numeric(v)); attr(x[[k]], "label") <- "Analysis weight"; next }
    if (K == "YEAR") { set(x, j = k, value = as.integer(v)); attr(x[[k]], "label") <- "Survey year"; next }
    if (K %in% c("USERID", "RANDOM", "RANDOMID")) { attr(x[[k]], "label") <- "Respondent number (random; some years are rounded in OPM's csv, so not a unique key)"; next }
    if (K %in% c("AGENCY", "SUBELEM", "PLEVEL1", "PLEVEL2", "LEVEL1")) { cd <- sort(unique(v[!is.na(v)])); nm <- units$name[match(cd, units$code)]
      lab <- setNames(cd, ifelse(is.na(nm), cd, nm))
      set(x, j = k, value = labelled(v, lab, c(AGENCY = "Agency", SUBELEM = "Agency component", PLEVEL1 = "First level below agency", PLEVEL2 = "Second level below agency", LEVEL1 = "First level below agency")[[K]]))
      rep[[k]] <- data.table(year = y, variable = k, text = attr(x[[k]], "label"), answers = sprintf("%d codes, %d named", length(cd), sum(!is.na(nm))), n = sum(!is.na(v)), n_x = 0L); next }
    if (!nrow(d)) { cat(y, "no codebook entry:", k, "values", head(sort(unique(v)), 8), "\n"); d <- item(k, k, character(), character()) }
    if (grepl("^D", K)) { odd <- setdiff(unique(v[!is.na(v)]), d$code); val <- labelled(v, setNames(d$code, d$label), d$text[1]) }
    else { if (identical(d$code, "1") && "0" %in% v) d <- rbind(d, item(k, d$text[1], "0", "Not selected"))
      num <- suppressWarnings(as.numeric(v)); odd <- setdiff(unique(v[!is.na(v) & v != "X"]), d$code); num[v %in% "X"] <- tagged_na("x")
      if ("X" %in% v && !"X" %in% d$code) odd <- c(odd, "X")
      code <- ifelse(d$code == "X", tagged_na("x"), suppressWarnings(as.numeric(d$code))); o <- order(is.na(code), code); val <- labelled(num, setNames(code[o], d$label[o]), d$text[1]) }
    if (length(odd)) cat(y, k, "codes without a label:", odd, "n", sum(v %in% odd), "\n")
    set(x, j = k, value = val)
    rep[[k]] <- data.table(year = y, variable = k, text = d$text[1], answers = paste(d$code, "=", d$label, collapse = "; "), n = sum(!is.na(v)), n_x = sum(v %in% "X"))
  }
  x <- tibble::as_tibble(x); it <- rbindlist(rep); 
  { w <- x$POSTWT; pos <- \(q) { v <- as.numeric(x[[q]]); 100 * sum(w[v %in% 4:5]) / sum(w[!is.na(v)]) }
    q <- strsplit(ENG, "[|]"); if (y >= 2020) { key <- \(s) str_remove_all(tolower(str_remove(s, "\\(for example.*|/team leader.*")), "[^a-z]"); q <- lapply(ENG_TEXT, \(t) it$variable[match(key(t), key(it$text))]) }
    if (anyNA(unlist(q))) cat(y, "engagement items not found:", unlist(ENG_TEXT)[is.na(unlist(q))], "\n")
    e <- sapply(q, \(s) mean(sapply(s[!is.na(s)], pos))); cat(y, "rows", n, "cols", ncol(x), "engagement index", round(mean(e), 1), "published", PUB[[as.character(y)]], "\n") }
  saveRDS(x, file.path(out, sprintf("fevs_%d.rds", y)), compress = "gzip"); fwrite(it, file.path(out, sprintf("items_%d.csv", y))); rm(x); invisible(gc())
}
