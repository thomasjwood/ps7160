# Survey of Income and Program Participation (SIPP), Census Bureau: every topical module of the 1984-2008 panels, one labelled
# file per module file. Public domain (U.S. federal data).
#   https://www.census.gov/programs-surveys/sipp/data/datasets.html
#
#   modules/sipp_module_<panel>_w<wave>[_part].rds   one row per person (sipp_module_2001_w1_housing: one per household)
#   modules/sipp_module_index.csv                    each file: topics, rows, variables, the Census file and layout behind it
#   modules/sipp_module_items.csv.gz                 every item: wording, who was asked, codes, range, share missing. Search this first
#   modules/sipp_module_sources.csv                  Census paths of the module files and layouts (1984-1989 are in ../sipp_long_sources.csv)
#
# How to use
# * pid is the same person ID as in sipp_long_*, and hhid the same household ID, so a module joins to monthly income, program
#   receipt and demographics with left_join(filter(long, refmonth == 4), by = c("pid", "wave")). Interviews were every four months.
# * Weight: fnlwgt_4 (1984-88), finalwgt (1989-93) or wpfinwgt (1996-2008), the person weight for reference month 4.
# * Variable names are Census's, in lower case. They are NOT matched across panels: the same question has different names and
#   codes in different years. Values are exactly as Census released them, except that implied decimals are applied.
# * 0 (1984-93, and amounts throughout) or -1 (1996-2008) usually means "not in universe", i.e. not asked. It is labelled; recode it before averaging.
# * Household totals such as net worth (hhtnw, hh_tnw, thhtnw) repeat on every person: keep the reference person (rrp or errp 1 or 2).
#
# Cautions
# * 1996 panel: thhtnw leaves out 401(k) accounts, unlike Census's published figures. Add the household's sum of taltb: wave 12 then gives a median of
#   $54,785 (published for 2000: $55,000) instead of $46,474.
# * 2004 panel: use the stock values, and for wave 6 net worth, from the two "aoa" files, Census's later correction. Wave 6 then gives a median net worth
#   of $93,388 (published for 2005: $93,200) instead of $88,189. For wave 3 Census corrected the stock items only, so thhtnw there is still too low.
# * 1990-1993: age, household and weight on the modules are for the interview month, one month after reference month 4, so 9% of ages differ from sipp_long_*.
#   About 5% of the people on those files, and 1-2% in 1984-1989, are not in sipp_long_* for that wave or month: they were not in the sample then.
# * tm8736, year of arrival in the U.S., is empty in 1986 wave 2, and is 8 for everybody not asked in 1987 wave 2.
#
# Checked: every layout position against the data (no data bytes left uncovered) and against Census's SAS programs where they exist; values against listed codes;
# IDs, sex and weights against sipp_long_*; median household net worth against 11 published figures for 1984-2011 (within 3%, 2004 panel wave 3 excepted at 5%).
#
# What is not here
# * Panel-long files (longitudinal extracts), replicate weights, the revised job ID files, and the separate Survey of Program Dynamics.
# * 1993 wave 5 "s93w5tm" is a second copy of the wave 6 module that Census left in the wave 5 folder; the wave 6 copy is used. 1996 wave 9 uses the
#   later release (p96putm9). 1985 wave 8 has 276 bytes at the end of each record that Census never documented.
suppressPackageStartupMessages({library(data.table); library(haven); library(parallel)})
work <- Sys.getenv("SIPP_WORK", file.path(dirname(tempdir()), "sipp_work"))
out  <- Sys.getenv("SIPP_OUT", "C:/Users/thoma/Documents/GitHub/ps7160/sipp")
bash <- "C:/Program Files/Git/bin/bash.exe"
w <- function(...) file.path(work, "old", ...)
mod <- file.path(out, "modules")
for (d in c(w("core"), w("lay"), w("tm"), w("tmlay"), w("tmp"), mod)) dir.create(d, showWarnings = FALSE, recursive = TRUE)

# ---- 1. the module files ----
# 1984-1989: the modules are the last block of each wave file, from byte `from` on
early <- fread("panel wave from\n1984 3 5401\n1984 4 5361\n1984 5 5349\n1984 7 5361\n1984 8 5349\n1985 3 5481\n1985 4 5481\n1985 6 5481\n1985 7 5481\n
1988 2 5541\n1988 3 5541\n1988 4 5541\n1988 5 5541\n1988 6 5541\n1989 3 5541", blank.lines.skip = TRUE)
early <- rbind(early, CJ(panel = 1986:1987, wave = 2:7)[, from := 5529L])[order(panel, wave)]
early[, `:=`(part = "", data = sprintf("core/%d_w%d.gz", panel, wave), layout = sprintf("lay/%d_w%d.ddf", panel, wave))]
# 1990-2008: separate files. part = Census's suffix where a wave has more than one
late <- rbind(
  fread("panel wave part zip layout
1990 2 . s90w2tm s90tm2dd.asc\n1990 3 . s90w3tm s90tm3dd.asc\n1990 4 . s90w4tm s90tm4dd.asc\n1990 5 e s90w5tm s90tm5dd.asc\n1990 5 r s90w5tmr s90tm5rdd.asc
1990 5 ea s90w5tea s90tm5eadd.asc\n1990 6 . s90w6tm s90tm6dd.asc\n1990 7 . s90w7tm s90tm7dd.asc\n1990 8 e s90w8tm s90tm8dd.asc\n1990 8 ea s90w8tea s90tm8eadd.asc
1991 2 . s91w2tm s91tm2dd.asc\n1991 3 . s91w3tm s91tm3dd.asc\n1991 4 . s91w4tm s91tm4dd.asc\n1991 5 e s91w5tm s91tm5dd.asc\n1991 5 ea s91w5tea s91tm5eadd.asc
1991 6 . s91w6tm s91tm6dd.asc\n1991 7 . s91w7tm s91tm7dd.asc\n1991 8 e s91w8tme s91tm8edd.asc\n1991 8 r s91w8tmr s91tm8rdd.asc\n1991 8 ea s91w8tea s91tm8eadd.asc
1992 1 . s92w1tm s92tm1dd.asc\n1992 2 . s92w2tm s92tm2dd.asc\n1992 3 . s92w3tm s92tm3dd.asc\n1992 4 . s92w4tm s92tm4dd.asc\n1992 5 e s92w5tme s92tm5edd.asc
1992 5 r s92w5tmr s92tm5rdd.asc\n1992 5 ea s92w5tea s92tm5eadd.asc\n1992 6 . s92w6tm s92tm6dd.asc\n1992 6 a s92w6tma s92tm6add.asc\n1992 7 . s92w7tm s92tm7dd.asc
1992 8 e s92w8tme s92tm8edd.asc\n1992 8 r s92w8tmr s92tm8rdd.asc\n1992 8 ea s92w8tea s92tm8eadd.asc\n1992 9 . s92w9tm s92tm9dd.asc
1993 1 . s93w1tm s93tm1dd.asc\n1993 2 . s93w2tm s93tm2dd.asc\n1993 3 . s93w3tm s93tm3dd.asc\n1993 3 a s93w3tma s93tm3add.asc\n1993 4 . s93w4tm s93tm4dd.asc
1993 5 e s93w5tme s93tm5edd.asc\n1993 5 r s93w5tmr s93tm5rdd.asc\n1993 5 ea s93w5tea s93tm5eadd.asc\n1993 6 . s93w6tm s93tm6dd.asc\n1993 7 . s93w7tm s93tm7dd.asc
1993 8 e s93w8tme s93tm8edd.asc\n1993 8 r s93w8tmr s93tm8rdd.asc\n1993 8 ea s93w8tea s93tm8eadd.asc\n1993 9 . s93w9tm s93tm9dd.asc
1996 1 x p96putm1x p96tm1xd.txt\n2001 1 housing hhldpuw1 hhpuw1d.txt\n2001 8 x p01putm8x p01tm8xd.txt\n2004 3 aoa p04putm3_aoa p04tm3ad.txt\n2004 6 aoa p04putm6_aoa p04tm6ad.txt"),
  data.table(panel = 1996L, wave = 1:12, part = ".", zip = ifelse(1:12 %in% 9:10, paste0("p96putm", 1:12), paste0("tm96puw", 1:12)), layout = sprintf("tm96pw%dd.asc", 1:12)),
  data.table(panel = 2001L, wave = 1:9, part = ".", zip = paste0("p01putm", 1:9), layout = sprintf("p01%stm%dd.txt", rep(c("p", ""), c(6, 3)), 1:9)),
  data.table(panel = 2004L, wave = 1:8, part = ".", zip = paste0("p04putm", 1:8), layout = sprintf("p04tm%dd.txt", 1:8)),
  data.table(panel = 2008L, wave = c(1:11, 13L), part = ".", zip = paste0("p08putm", c(1:11, 13)), layout = sprintf("p08tm%dd.txt", c(1:11, 13))))
late[, `:=`(part = sub("^\\.$", "", part), data = paste0("tm/", zip, ".zip"), layout = paste0("tmlay/", layout), zip = NULL)]
FILES <- rbind(early, late, fill = TRUE)[order(panel, wave, part)]
FILES[, file := paste0("sipp_module_", panel, "_w", wave, ifelse(part == "", "", paste0("_", part)), ".rds")]

if (!nzchar(Sys.getenv("SIPP_LIB"))) {                                      # download what is not here yet, a few at a time
  src <- rbind(fread(file.path(mod, "sipp_module_sources.csv")), fread(file.path(out, "sipp_long_sources.csv"))[file %in% c(FILES$data, FILES$layout)])
  stopifnot(all(c(FILES$data, FILES$layout) %in% src$file)); src <- src[!file.exists(w(file))]
  for (r in seq_len(nrow(src))) for (try in 1:5) { f <- w(src$file[r]); if (file.exists(f)) break
    tryCatch({ download.file(paste0("https://www2.census.gov/programs-surveys/sipp/data/datasets/", src$path[r]), paste0(f, ".part"), mode = "wb", quiet = TRUE); file.rename(paste0(f, ".part"), f) },
             error = \(e) Sys.sleep(5 * 2^try), warning = \(e) Sys.sleep(5 * 2^try)) }
  stopifnot(file.exists(w(FILES$data)), file.exists(w(FILES$layout)))
}

# ---- 2. layouts: every item's position, wording, universe and codes ----
WORD <- c(one = 1, two = 2, three = 3, four = 4)
read_items <- function(f, from = NA, also = character()) {
  # read as bytes: readLines() drops lines after stray control characters that some of these files contain
  L <- readBin(f, "raw", file.size(f)); L[!(L %in% as.raw(c(10, 32:126)))] <- as.raw(32); L <- strsplit(rawToChar(L), "\n", fixed = TRUE)[[1]]
  L <- L[!grepl("^\\s*\\*", L)]
  L <- sub("^\\s+D\\s+(?=[A-Z]\\S*\\s+\\d+\\s+\\d+)", "D ", L, perl = TRUE)          # header lines printed with a space before the D, or without the D
  L <- sub("^\\s?([A-Z][A-Z0-9-]{2,}\\s+\\d{1,2}\\s+\\d{3,4}\\s*)$", "D \\1", L, perl = TRUE)
  L <- L[!grepl("^D\\s+786\\s+6146\\s*$", L)]                                            # 1984 wave 7: a nameless repeat of TM8248
  at <- grep("^D\\s+\\S+\\s+\\d+", L); end <- c(at[-1] - 1L, length(L)); hd <- strsplit(trimws(L[at]), "\\s+")
  name <- vapply(hd, `[`, "", 2); num <- lapply(hd, \(p) { n <- suppressWarnings(as.integer(p[3:min(6, length(p))])); n[!is.na(n)] })
  size <- vapply(num, `[`, 1L, 1); begin <- dec <- integer(length(at)); pos <- 1L
  for (i in seq_along(at)) { rest <- num[[i]][-1]; big <- rest[rest > 6L]           # the 1984 modules give a position within the module, then the true one
    begin[i] <- if (!length(rest)) pos else if (length(big)) max(big) else rest[1]; pos <- begin[i] + size[i]
    if (length(rest) > 1 && rest[length(rest)] <= 6L) dec[i] <- rest[length(rest)] }
  # widths and positions printed wrong, found by looking for bytes no item covers
  fix <- basename(f); size[fix == "s90tm4dd.asc" & name == "HHTNW"] <- 10L; size[fix == "s91tm7dd.asc" & name == "TM8326"] <- 2L; size[fix == "1986_w4.ddf" & name %in% c("TM8128", "TM8202")] <- 9L
  # 1987 wave 2: from the migration flags on, everything sits 2 bytes earlier than printed, and from TM8750 on 32 bytes earlier
  if (fix == "1987_w2.ddf") begin <- begin - ifelse(begin >= 6215L, 32L, ifelse(begin >= 6173L, 2L, 0L))
  dec[name %in% c("FINALWGT", "WPFINWGT")] <- 4L
  # one pass over the lines: kind of line, its text, and any code at its start
  kind <- ifelse(grepl("^([TUVv]\\s|V-?[0-9])", L), toupper(substr(L, 1, 1)), ""); X <- trimws(ifelse(kind == "", L, substring(L, 2)))
  empty <- !nzchar(X); inset <- grepl("^ {1,3}\\S", L); cr <- "^(-?[0-9][0-9,]*(?:\\s*(?:-|:|to)\\s*-?[0-9][0-9,]*)?|[A-Z]|[Bb]lank)\\s*\\.\\s*(.*)$"
  is_code <- kind == "V" & grepl(cr, X, perl = TRUE); val <- txt <- character(length(L))
  val[is_code] <- gsub("[ ,]", "", sub("to", ":", sub(cr, "\\1", X[is_code], perl = TRUE))); txt[is_code] <- sub(cr, "\\2", X[is_code], perl = TRUE)
  X[kind == "V" & !is_code] <- sub("^\\.\\s*", "", X[kind == "V" & !is_code])
  tidy <- function(v) trimws(gsub("\\s+", " ", gsub("- (?=[a-z])", "", paste(v, collapse = " "), perl = TRUE)))
  want <- if (is.na(from)) seq_along(at) else which(begin >= from | (name %in% also & !duplicated(name)))
  want <- want[!grepl("^\\W*FILL|^G2.?FILL", name[want])]
  items <- lapply(want, function(i) {
    title <- desc <- univ <- value <- text <- character(); st <- "d"
    if (end[i] > at[i]) for (n in (at[i] + 1L):end[i]) {
      if (empty[n]) { if (st == "v") break; next }                                 # text after the codes belongs to a comment, not the item
      k <- kind[n]; x <- X[n]; h <- length(value)
      if (k == "T") { st <- "t"; title <- c(title, x) } else if (k == "U") { st <- "u"; univ <- c(univ, x) } else
      if (k == "V") { st <- "v"
        if (is_code[n]) { value <- c(value, val[n]); text <- c(text, txt[n]) } else if (h) text[h] <- paste(text[h], x) else { value <- ""; text <- x } } else
      if (st == "v") text[h] <- paste(text[h], x) else if (st == "u") univ <- c(univ, x) else
      if (st == "t" && inset[n]) title <- c(title, x) else { st <- "d"; desc <- c(desc, x) }
    }
    text <- gsub("\\s+", " ", trimws(text)); d <- tidy(desc)
    if (!dec[i]) { m <- c(d, text); m <- m[grepl("implied", m, ignore.case = TRUE)]
      if (length(m)) { m <- regmatches(m[1], regexec("(?i)\\b(one|two|three|four|[1-4]) implied", m[1], perl = TRUE))[[1]]
        if (length(m)) dec[i] <- if (tolower(m[2]) %in% names(WORD)) WORD[[tolower(m[2])]] else as.integer(m[2]) } }
    list(census = name[i], begin = begin[i], size = size[i], decimals = as.integer(dec[i]), title = tidy(title), text = d, universe = tidy(univ),
         code = list(list(value = value, text = text)))
  })
  D <- rbindlist(items); D[]
}
clean <- function(x) { x <- tolower(gsub("[^A-Za-z0-9]+", "_", gsub("\\$", "d", x))); x <- gsub("^_|_$", "", x); d <- duplicated(x)
  while (any(d)) { n <- ave(seq_along(x), x, FUN = seq_along); x[d] <- paste0(x[d], "_dup", n[d]); d <- duplicated(x) }; x }

# ---- 3. read fixed-width columns ----
pull <- function(file, D, chr) {
  D <- copy(D)[order(begin)]; got <- list(); left <- seq_len(nrow(D))
  while (length(left)) {                                                     # items that overlap others go in a further pass
    take <- integer(); e <- 0L
    for (i in left) if (D$begin[i] > e) { take <- c(take, i); e <- D$begin[i] + D$size[i] - 1L }
    left <- setdiff(left, take); x <- D[take]; tmp <- w("tmp", paste0(basename(file), "_", Sys.getpid(), ".csv")); cmd <- paste0(tmp, ".sh")
    writeLines(sprintf("%s '%s' | cut -b%s --output-delimiter=, | tr '\\000-\\011\\013-\\037' ' ' > '%s'", if (grepl("gz$", file)) "gzip -dc" else "unzip -p", file,
                       paste0(x$begin, "-", x$begin + x$size - 1L, collapse = ","), tmp), cmd)
    system2(bash, shQuote(cmd))
    got <- c(got, fread(tmp, header = FALSE, sep = ",", col.names = x$name, strip.white = TRUE, na.strings = "", nThread = 4, integer64 = "double",
                        colClasses = list(character = which(x$name %in% chr)), fill = FALSE))
    unlink(c(tmp, cmd))
  }
  setDT(got); got
}

# ---- 4. one module file ----
make_module <- function(i, save = TRUE) {
  F <- FILES[i]; old <- F$panel < 1990
  D <- read_items(w(F$layout), F$from, c("SU-ID", "SU-ROT", "H4-ADDID", "H4-STATE", "PP-ENTRY", "PP-PNUM", "PP-INTVW", "FNLWGT-4", "FINALWGT", "RRP-4", "RRP", "AGE-4", "AGE",
                                             "SEX", "RACE", "ETHNICTY", "MS-4", "MS", "HIGRADE", "GRD-CMPL"))
  if (F$panel == 1989) {                                                    # five months packed in one item: keep the 4th reference month
    one <- c(FINALWGT = 10L, RRP = 1L, AGE = 2L, MS = 1L); for (v in names(one)) D[census == v & begin < 5541, `:=`(begin = begin + 3L * one[[v]], size = one[[v]])]
  }
  len <- as.integer(system2(bash, c("-c", shQuote(sprintf("%s '%s' | head -1 | tr -d '\\r\\n' | wc -c", if (grepl("gz$", F$data)) "gzip -dc" else "unzip -p", w(F$data)))), stdout = TRUE, stderr = FALSE)[1])
  absent <- D[begin + size - 1L > len]; D <- D[begin + size - 1L <= len]
  D[, name := clean(census)]
  idn <- D[census %in% c("SU-ID", "SSUID", "ID", "PP-ENTRY", "ENTRY", "EENTAID", "PP-PNUM", "PNUM", "EPPPNUM", "H4-ADDID", "ADDID", "SHHADID") & begin < 5000, setNames(name, census)]
  d <- pull(w(F$data), D, idn); setcolorder(d, D$name)
  g <- function(...) { v <- intersect(c(...), names(idn)); if (length(v)) d[[idn[[v[1]]]]] }
  su <- g("SU-ID", "SSUID", "ID"); en <- g("PP-ENTRY", "ENTRY", "EENTAID"); pn <- g("PP-PNUM", "PNUM", "EPPPNUM"); ad <- g("H4-ADDID", "ADDID", "SHHADID")
  if (is.null(en) && !is.null(pn)) {                                         # the two 2004 "aoa" files leave out the entry address: take it from the same wave's main file
    M <- FILES[panel == F$panel & wave == F$wave & part == ""]; K <- read_items(w(M$layout))[census %in% c("SSUID", "EENTAID", "EPPPNUM", "SHHADID")][, name := census]
    k <- pull(w(M$data), K, K$name); m <- match(paste(su, pn), paste(k$SSUID, k$EPPPNUM)); stopifnot(!anyNA(m), !anyDuplicated(k[, .(SSUID, EPPPNUM)])); en <- k$EENTAID[m]; ad <- k$SHHADID[m]
  }
  id <- data.table(panel = rep(F$panel, nrow(d)), wave = F$wave)
  if (!is.null(pn)) id[, pid := paste(F$panel, su, en, pn, sep = "_")]
  if (!is.null(ad)) id[, hhid := paste(F$panel, su, ad, sep = "_")]
  if (is.null(pn)) id[, suid := paste(F$panel, su, sep = "_")]
  chk <- vector("list", nrow(D))
  for (r in seq_len(nrow(D))) {
    v <- D$name[r]; x <- d[[v]]; k <- D$code[[r]]; ischr <- is.character(x)
    lab <- if (nzchar(D$title[r])) D$title[r] else D$text[r]; if (!nzchar(lab)) lab <- D$census[r]
    lab <- if (nchar(lab) > 200) paste0(substr(lab, 1, 197), "...") else lab
    if (is.logical(x)) x <- as.integer(x)
    one <- grepl("^-?[0-9]+$", k$value); one <- list(value = as.numeric(k$value[one]), text = k$text[one]); one <- lapply(one, `[`, !duplicated(one$value))
    rng <- k$value[grepl("^-?[0-9]+[-:]-?[0-9]+$", k$value)]
    bad <- NA_real_
    if (!ischr && (length(rng) || any(one$value > 0))) {
      u <- unique(x[!is.na(x)]); ok <- u %in% one$value
      if (length(rng)) { m <- regmatches(rng, regexec("^(-?[0-9]+)[-:](-?[0-9]+)$", rng)); for (z in m) ok <- ok | (u >= as.numeric(z[2]) & u <= as.numeric(z[3])) }
      bad <- if (all(ok)) 0 else mean(x[!is.na(x)] %in% u[!ok])
    }
    chk[[r]] <- list(name = v, character = ischr, missing = mean(is.na(x)), distinct = length(unique(x)), min = if (ischr) NA_real_ else suppressWarnings(as.numeric(min(x, na.rm = TRUE))),
                     max = if (ischr) NA_real_ else suppressWarnings(as.numeric(max(x, na.rm = TRUE))), outside = bad)
    q <- 10^D$decimals[r]; if (!ischr && q > 1) x <- fifelse(x > 0, x / q, as.numeric(x))   # negative values are codes, not amounts
    if (!ischr && length(one$value)) { l <- one$value; if (q > 1) l <- fifelse(l > 0, l / q, l); if (is.integer(x)) { s <- abs(l) < 2^31; one <- lapply(one, `[`, s); l <- as.integer(l[s]) }; names(l) <- substr(one$text, 1, 120)
      x <- structure(x, labels = l, class = c("haven_labelled", "vctrs_vctr", typeof(x))) }
    attr(x, "label") <- lab; set(d, NULL, v, x)
  }
  for (v in intersect(c("panel", "wave", "pid", "hhid", "suid"), names(d))) if (v %in% names(id)) setnames(d, v, paste0(v, "_census"))
  D[, name := names(d)]
  d <- cbind(id, d); setattr(d$panel, "label", "Panel: year the sample started"); setattr(d$wave, "label", "Interview round within the panel")
  if ("pid" %in% names(d)) setattr(d$pid, "label", "Person ID: same as pid in sipp_long_*")
  if ("hhid" %in% names(d)) setattr(d$hhid, "label", "Household ID at interview: same as hhid in sipp_long_*")
  stopifnot(!anyDuplicated(names(d)))
  if (save) { setDF(d); class(d) <- c("tbl_df", "tbl", "data.frame"); saveRDS(d, file.path(mod, F$file), compress = "xz") }
  I <- cbind(file = F$file, panel = F$panel, wave = F$wave, D[, .(var = name, census, begin, size, decimals, title, text, universe)],
             codes = vapply(D$code, \(k) paste(ifelse(nzchar(k$value), paste0(k$value, " = ", k$text), k$text), collapse = "; "), ""), rbindlist(chk)[, !"name"])
  list(items = I, absent = absent[, .(file = F$file, census, begin, size)], rows = nrow(d), dup = if ("pid" %in% names(d)) anyDuplicated(d$pid) else anyDuplicated(d$suid), len = len, pid = if (!save) d$pid)
}

# ---- 5. build everything ----
if (!nzchar(Sys.getenv("SIPP_LIB"))) {
  todo <- FILES[, .(i = .I, mb = file.size(w(layout)))][order(-mb)]           # layout size tracks the number of items: the big ones run two at a time
  run <- function(ids, cores) { cl <- makeCluster(cores); on.exit(stopCluster(cl)); src <- file.path(out, "prepare sipp modules.R"); if (!file.exists(src)) src <- Sys.getenv("SIPP_SRC")
    clusterExport(cl, "src", environment()); clusterEvalQ(cl, { Sys.setenv(SIPP_LIB = "1"); source(src); NULL })
    clusterApplyLB(cl, ids, function(i) { f <- w("tmp", paste0("module_", i, ".rds")); r <- make_module(i); saveRDS(r, f); gc(); f }) }
  big <- todo[mb > 350e3, i]; run(setdiff(todo$i, big), 5); run(big, 2)
}

# ---- 6. index of files, and one list of every item ----
A <- "assets, debts and net worth; home and vehicles"; P <- "pension and retirement plans"; H <- "work schedule; child care; child support agreements; support for nonhousehold members"
B <- "program recipiency history; employment history; work disability history; education and training history"; M <- "marital history; migration history; fertility history; household relationships"
Z <- "selected financial assets; medical expenses and work disability; real estate, shelter costs, dependent care and vehicles"
E1 <- "school enrollment and financing"; R1 <- "annual income and retirement accounts; property and income taxes"; L <- "functional limitations and disability; health status and health care use"
TOPIC <- c(
  `1984_3` = "education, training and work history; health, disability and health care use", `1984_4` = paste0(A, "; housing costs and energy; ", P),
  `1984_5` = "child care; welfare history; child support; job search and reasons for not working; support for nonhousehold members; work-related expenses", `1984_7` = paste0(A, "; ", P),
  `1984_8` = paste0("support for nonhousehold members; work-related expenses; ", M), `1985_3` = A, `1985_4` = paste0("support for nonhousehold members; work-related expenses; ", M),
  `1985_6` = "child care; support for nonhousehold members; job offers; health status and health care use; long-term care; disability of children", `1985_7` = paste0(A, "; ", P),
  `1986_2` = paste0(B, "; family background; ", M), `1986_3` = "child care; support for nonhousehold members; job offers; health status and health care use; long-term care; disability of children",
  `1986_4` = paste0(A, "; ", P), `1986_5` = E1, `1986_6` = "child care; support for nonhousehold members; work-related expenses; shelter costs and energy use", `1986_7` = paste0(A, "; ", P),
  `1987_2` = paste0(B, "; family background; ", M), `1987_3` = "child care; support for nonhousehold members; work-related expenses; shelter costs and energy use", `1987_4` = A, `1987_5` = E1,
  `1987_6` = paste0(H, "; long-term care; disability of children; health status and health care use"), `1987_7` = Z,
  `1988_2` = paste0(B, "; family background; ", M), `1988_3` = paste0(H, "; long-term care; disability of children; health status and health care use"), `1988_4` = Z, `1988_5` = E1,
  `1988_6` = paste0(H, "; home health care; disability of children; health status and health care use; functional activities"),
  `1989_3` = paste0(H, "; home health care; disability of children; health status and health care use; functional activities"),
  `1990_2` = paste0(B, "; family background; ", M), `1990_3` = paste0(H, "; ", L), `1990_4` = paste0(A, "; ", P), `1990_5_e` = E1, `1990_5_r` = R1, `1990_5_ea` = paste(E1, "(short rerelease)"),
  `1990_6` = paste0("time spent outside the work force; child support agreements; support for nonhousehold members; ", L), `1990_7` = Z, `1990_8_e` = E1, `1990_8_ea` = paste(E1, "(short rerelease)"),
  `1991_2` = paste0(B, "; family background; ", M), `1991_3` = paste0(H, "; ", L), `1991_4` = Z, `1991_5_e` = E1, `1991_5_ea` = paste(E1, "(short rerelease)"),
  `1991_6` = "consumer durables; housing, crime, neighborhood and community services; ability to meet basic needs and food adequacy", `1991_7` = paste0(A, "; ", P),
  `1991_8_e` = E1, `1991_8_r` = R1, `1991_8_ea` = paste(E1, "(short rerelease)"),
  `1992_1` = "program recipiency history; employment history", `1992_2` = paste0("work disability history; education and training history; ", M),
  `1992_3` = "consumer durables; housing, crime, neighborhood and community services; ability to meet basic needs and food adequacy", `1992_4` = paste0(A, "; ", P), `1992_5_e` = E1, `1992_5_r` = R1,
  `1992_5_ea` = paste(E1, "(short rerelease)"), `1992_6` = paste0(H, "; ", L), `1992_6_a` = "work schedule (short extract)", `1992_7` = Z, `1992_8_e` = E1, `1992_8_r` = R1,
  `1992_8_ea` = paste(E1, "(short rerelease)"), `1992_9` = paste0(H, "; ", L, ", adults and children"),
  `1993_1` = "program recipiency history; employment history", `1993_2` = paste0("work disability history; education and training history; ", M), `1993_3` = paste0(H, "; ", L),
  `1993_3_a` = "work schedule (short extract)", `1993_4` = Z, `1993_5_e` = E1, `1993_5_r` = R1, `1993_5_ea` = paste(E1, "(short rerelease)"), `1993_6` = paste0(H, "; ", L, ", adults and children"),
  `1993_7` = "assets, debts and net worth; medical expenses and work disability; real estate, shelter costs and vehicles", `1993_8_e` = E1, `1993_8_r` = R1, `1993_8_ea` = paste(E1, "(short rerelease)"),
  `1993_9` = "retirement expectations and pension plans; work schedule; child care; children's well-being; child support agreements; support for nonhousehold members; ability to meet basic needs",
  `2004_3_aoa` = "corrected stock and mutual fund values", `2004_6_aoa` = "corrected stock and mutual fund values and net worth",
  `2001_1_housing` = "public housing application dates (one row per household)")
CODES <- c(CC = "child care", TAX = "taxes", WS = "work schedule", AIR = "annual income and retirement accounts", CS = "child support agreements", ADQ = "functional limitations and disability of adults",
  CDQ = "functional limitations and disability of children", SUP = "support for nonhousehold members", AL = "assets and liabilities", RE = "real estate, shelter costs, dependent care and vehicles", CW = "children's well-being",
  ME = "medical expenses and health care use", RT = "rental property", PV = "work-related expenses", SM = "stocks and mutual funds", BU = "value of business", IE = "interest-earning accounts",
  RC1 = "program recipiency history", RC2 = "program recipiency history", TMR = "program recipiency history", RC = "program recipiency history", REC = "program recipiency history", EM = "employment history", EMP = "employment history",
  ET = "education and training history", FH = "fertility history", MH = "marital history", WD = "work disability history", RL = "household relationships", MG = "migration history", HB = "employer-provided health benefits",
  SE = "school enrollment and financing", PR = "retirement and pension plan coverage", HHC = "informal caregiving", IC = "informal caregiving", WR = "welfare reform", AW = "adult well-being", HIR = "health insurance history",
  AHI = "health insurance history", LNG = "language and English ability", TXR = "tax rebates", ES = "whether asset values were estimated", AEC = "professional certifications, licenses and certificates")
if (!nzchar(Sys.getenv("SIPP_LIB"))) {
  R <- lapply(seq_len(nrow(FILES)), \(i) readRDS(w("tmp", paste0("module_", i, ".rds")))); items <- rbindlist(lapply(R, `[[`, "items"))
  tp <- function(i) { k <- FILES[i, paste0(panel, "_", wave, ifelse(part == "", "", paste0("_", part)))]; if (k %in% names(TOPIC)) return(TOPIC[[k]])
    n <- table(sub("^([A-Z0-9]+):.*", "\\1", R[[i]]$items$title)); n <- sort(n[n >= 4], decreasing = TRUE); t <- unique(CODES[names(n)]); paste(t[!is.na(t)], collapse = "; ") }
  index <- data.table(FILES[, .(file, panel, wave)], topics = vapply(seq_along(R), tp, ""), rows = vapply(R, `[[`, 1L, "rows"), variables = vapply(R, \(r) nrow(r$items), 1L), census_file = basename(FILES$data), census_layout = basename(FILES$layout))
  stopifnot(all(nzchar(index$topics)))
  fwrite(index, file.path(mod, "sipp_module_index.csv"))
  items[, label := fifelse(nzchar(title), title, text)]
  fwrite(items[, .(file, var, census, label, question = fifelse(nzchar(title), text, ""), universe, codes, decimals, min, max, share_missing = round(missing, 4), share_outside_codes = round(outside, 4))],
         file.path(mod, "sipp_module_items.csv.gz"))
  cat(nrow(index), "files,", nrow(items), "items\n"); lost <- rbindlist(lapply(R, `[[`, "absent")); print(lost); print(index[vapply(R, `[[`, 1L, "dup") > 0])
}
