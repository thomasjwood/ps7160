# append waves 156-169.R
#
# Appends Pew ATP waves 156-159 and 161-169 (W160 is not public) to the stacked
# file in atp_long/ as a new part, atp_long_W156_to_W169.rds, and rewrites
# atp_metadata.rds with the new waves' variables added (existing rows unchanged).
# The three existing parts (W1-W69, W70-W107, W108-W155) are read but never written.
#
# Run from the repo root:  Rscript "atp_long/append waves 156-169.R"
#
# There was no build script for the original stack. The rules below were
# reverse-engineered from the existing parts and metadata and checked by
# rebuilding waves 125, 140, 146, 149, 151, 153, 154 and 155 from atp/*.sav:
# all eight came out identical() to the stacked rows (the check at the bottom
# of this script repeats it for W154 and W155).
#
# ---- Inferred rules --------------------------------------------------------
# METADATA (atp_metadata.rds): one row per variable per wave file:
#   wave (int), var_name, var_label (SPSS variable label, named by var_name),
#   var_class (class(x)[1], named), n_value_labels (number of value labels,
#   named int), var_name_upper = toupper(var_name),
#   var_name_norm = var_name_upper minus a trailing "_W<digits>".
#   Rows sorted by wave, var_name (C locale).
#
# WHICH ITEMS ARE STACKED: a variable is stacked when its var_name_norm occurs
#   in >= 5 distinct waves of the metadata, except F_* and CR_* variables and
#   the admin variables DEVICE_TYPE, FORM, INTERVIEW_START, INTERVIEW_END, LANG,
#   LANGUAGE, NEW_DEVICE_TYPE, QKEY, WEIGHT, XPANEL, XTABLET. (This reproduces
#   the existing item list exactly.) On top of that a small hand-made crosswalk
#   appends renamed variants (e.g. VOTEGEN24_W153 -> VOTEGEN, UNDROPPL ->
#   UNIONDROP, CONFa_W42 -> CONF_A, GROUP_TRUST_b_* -> GROUP_TRUST_B). Of the
#   crosswalk sources, only VOTEGEN24 occurs in W156-W169 (in W156).
#
# LAYOUT (long, one row per respondent x stacked variable, NAs kept):
#   wave, caseid, weight, 22 F_ columns, var_name, var_label, value_num, value_chr
#   - caseid  = as.character(QKEY). W157 has no QKEY; its own RESPID is used
#               (these IDs do not link to other waves).
#   - weight  = the first column (file order) whose name contains "weight"
#               (case-insensitive). Usually WEIGHT_W<n>, but e.g. W153 used
#               WEIGHT_W78_W153; here W156 gets WEIGHT_W78_W156 and W159 gets
#               WEIGHT_W159_VALIDATEDVOTE under the same rule.
#   - F_ columns: as.character(as_factor(x)) of the same-named column; NA when
#               the wave file has no such column.
#   - var_name = var_name_norm; value_num = numeric value.
#   - Row order: stacked columns in file column order, then crosswalk blocks;
#               respondents in file order within each block.
#
# LABELS (harmonised per stacked item, "max rows" rule):
#   var_label: among all metadata rows for the item, group by the exact raw SPSS
#     label, weight each wave by its number of respondents, take the label with
#     the most rows, then strip a leading "NAME. " prefix when NAME is all caps
#     or ends in _W<digits> (regex ^([A-Z0-9_]+|[A-Za-z0-9_]+_W[0-9]+)[.] *).
#     Crosswalk rows keep their own (cleaned) label.
#   value_chr: per item and value, the non-missing (cleaned) value label with
#     the most rows across waves; NA when no wave labels that value. Value-label
#     cleaning strips a leading "1 - " / "1 " and maps "Refused",
#     "Don't know/Refused", "Don't know/Refused/Web blank", "Refused/Web blank"
#     to "Refused". Crosswalk rows keep their own (cleaned) value labels.
#   Refused codes: a row whose label is "Refused" gets value_num 99 (e.g. 999
#     "Refused" on thermometers, 5 "Refused" on PARTY in W16).
#
# HOW THE NEW PART APPLIES THEM:
#   - The >= 5-wave count is redone on the updated metadata (W1-W155 + new
#     waves). That adds items whose 5th appearance is in W156-W169; their
#     earlier appearances are NOT in the existing parts (which are not edited).
#   - Items already in the stack keep the var_label and value labels they have
#     in the existing parts, so each var_name has one label set across parts.
#     Newly stacked items (and GROUP_TRUST_B, which only had per-wave labels)
#     get labels from the max-rows rule over all waves W1-W169.
#   - W60 ("W60_Jun20.sav" = "black faith all respondents.sav") and the half
#     waves (8.5, 14.5, 24.5, 48.5, 63.5) are not added; see the report notes at
#     the end of this file.
# ----------------------------------------------------------------------------

suppressPackageStartupMessages({
  library(dplyr)
  library(haven)
  library(tibble)
})
stopifnot(dir.exists("atp"), dir.exists("atp_long"))

NEW_WAVES  <- c(156:159, 161:169)
OUT_STEM   <- "atp_long/atp_long_W156_to_W169"
MAX_BYTES  <- 95e6   # keep each part under GitHub's 100 MB limit
OLD_PARTS  <- c("atp_long/atp_long_W1_to_W69.rds",
                "atp_long/atp_long_W70_to_W107.rds",
                "atp_long/atp_long_W108_to_W155.rds")

F_COLS <- c("F_PARTY_FINAL", "F_PARTYLN_FINAL", "F_PARTYSUM_FINAL", "F_IDEO", "F_AGECAT",
            "F_GENDER", "F_SEX", "F_RACECMB", "F_RACETHNMOD", "F_HISP", "F_EDUCCAT",
            "F_EDUCCAT2", "F_INC_SDT1", "F_RELIG", "F_ATTEND", "F_BORN", "F_REG",
            "F_MARITAL", "F_CITIZEN", "F_CREGION", "F_CDIVISION", "F_METRO")
EXCL <- c("DEVICE_TYPE", "FORM", "INTERVIEW_START", "INTERVIEW_END", "LANG", "LANGUAGE",
          "NEW_DEVICE_TYPE", "QKEY", "WEIGHT", "XPANEL", "XTABLET")
CROSSWALK <- tribble(~wave, ~source,          ~var_name,
                     156L,  "VOTEGEN24_W156", "VOTEGEN")

# ---- helpers ---------------------------------------------------------------
wave_file <- function(w) {
  f <- sprintf("atp/ATP W%d.sav", w)
  if (!file.exists(f)) f <- sprintf("atp/ATP W%d .sav", w)   # "ATP W108 .sav"
  f
}
norm_name <- function(x) sub("_W[0-9]+$", "", toupper(x))
clean_var_label <- function(l) sub("^([A-Z0-9_]+|[A-Za-z0-9_]+_W[0-9]+)[.] *", "", l)
is_refused <- function(l) !is.na(l) & grepl("^((Don.t know|DK) ?/ ?)?Refused( ?/ ?Web blank)?$", l)
clean_val_label <- function(l) {
  l <- sub("^[0-9]+ (- )?(?=[^0-9 ])", "", l, perl = TRUE)
  ifelse(is_refused(l), "Refused", l)
}

# read_sav, falling back to windows-1252 and repairing UTF-8 byte sequences
fix_utf8 <- function(x) {
  if (!is.character(x)) return(x)
  y <- iconv(x, from = "UTF-8", to = "windows-1252")
  ok <- !is.na(y) & validUTF8(y)
  x[ok] <- y[ok]
  Encoding(x[ok]) <- "UTF-8"
  x
}
read_wave <- function(f, ...) {
  tryCatch(read_sav(f, ...), error = function(e) {
    s <- read_sav(f, encoding = "windows-1252", ...)
    for (j in seq_along(s)) {
      a <- attributes(s[[j]])
      if (!is.null(a$label))  attr(s[[j]], "label") <- fix_utf8(a$label)
      if (!is.null(a$labels)) names(attr(s[[j]], "labels")) <- fix_utf8(names(a$labels))
      if (is.character(s[[j]])) s[[j]][] <- fix_utf8(s[[j]])
    }
    s
  })
}

wave_meta <- function(s, w) {
  vn  <- names(s)
  lab <- vapply(s, function(z) {
    l <- attr(z, "label", exact = TRUE)
    if (is.null(l)) NA_character_ else as.character(l)
  }, "")
  cls <- vapply(s, function(z) class(z)[1], "")
  nvl <- vapply(s, function(z) length(attr(z, "labels", exact = TRUE)), 1L)
  names(lab) <- vn; names(cls) <- vn; names(nvl) <- vn
  tibble(wave = as.integer(w), var_name = vn, var_label = lab, var_class = cls,
         n_value_labels = nvl, var_name_upper = toupper(vn), var_name_norm = norm_name(vn))
}

num_value <- function(x) suppressWarnings(as.numeric(zap_labels(x)))
own_label <- function(x) {                       # the wave's own label for each row
  v <- num_value(x)
  if (inherits(x, "haven_labelled")) {
    lb <- attr(x, "labels", exact = TRUE)
    if (is.null(lb)) return(rep(NA_character_, length(v)))
    names(lb)[match(v, suppressWarnings(as.numeric(unname(lb))))]
  } else ifelse(is.na(v), NA_character_, as.character(v))
}

# max-rows var_label rule: meta rows of one item + respondents per wave
canon_label <- function(meta_rows, n_by_wave) {
  meta_rows %>%
    filter(!is.na(var_label)) %>%
    mutate(rows = unname(n_by_wave[as.character(wave)])) %>%
    group_by(var_name_norm, var_label = unname(var_label)) %>%
    summarise(rows = sum(rows, na.rm = TRUE), w1 = min(wave), .groups = "drop") %>%
    group_by(var_name_norm) %>%
    arrange(desc(rows), w1, .by_group = TRUE) %>%
    slice(1) %>%
    ungroup() %>%
    transmute(var_name = var_name_norm, var_label = clean_var_label(var_label))
}

# long block for one source column. vdict: var_name, value_num, value_chr
long_block <- function(s, col, target, ids, wt, demo, var_label, vdict = NULL) {
  x   <- s[[col]]
  v   <- num_value(x)
  lab <- clean_val_label(own_label(x))
  if (!is.null(vdict)) {
    d   <- vdict[vdict$var_name == target, ]
    hit <- match(v, d$value_num)
    lab <- ifelse(is.na(hit), lab, d$value_chr[hit])
  }
  vnum <- ifelse(!is.na(lab) & lab == "Refused", 99, v)
  bind_cols(tibble(wave = NA_integer_, caseid = ids, weight = wt), demo,
            tibble(var_name = target, var_label = unname(var_label), value_num = vnum, value_chr = lab))
}

build_wave <- function(s, w, items, labels, vdict, crosswalk) {
  nm   <- names(s)
  idc  <- if ("QKEY" %in% nm) "QKEY" else grep("^RESPID", nm, value = TRUE)[1]
  ids  <- as.character(zap_labels(s[[idc]]))
  wcol <- grep("weight", nm, ignore.case = TRUE, value = TRUE)[1]
  wt   <- if (is.na(wcol)) rep(NA_real_, nrow(s)) else as.numeric(zap_labels(s[[wcol]]))
  demo <- as_tibble(setNames(lapply(F_COLS, function(fv)
    if (fv %in% nm) as.character(as_factor(s[[fv]])) else rep(NA_character_, nrow(s))), F_COLS))
  blocks <- list()
  for (cc in nm[norm_name(nm) %in% items]) {
    v <- norm_name(cc)
    blocks[[length(blocks) + 1]] <- long_block(s, cc, v, ids, wt, demo, labels[v], vdict)
  }
  for (k in which(crosswalk$wave == w)) {
    src <- crosswalk$source[k]
    blocks[[length(blocks) + 1]] <- long_block(s, src, crosswalk$var_name[k], ids, wt, demo,
                                               clean_var_label(attr(s[[src]], "label", exact = TRUE)))
  }
  out <- bind_rows(blocks)
  out$wave <- as.integer(w)
  attr(out, "id_col") <- idc; attr(out, "weight_col") <- wcol
  out
}

# value-label mode over evidence rows (var_name, value_num, label, n)
label_mode <- function(ev) {
  ev %>%
    filter(!is.na(label), !is.na(value_num)) %>%
    group_by(var_name, value_num, label) %>%
    summarise(n = sum(n), w1 = min(wave), .groups = "drop") %>%
    group_by(var_name, value_num) %>%
    arrange(desc(n), w1, .by_group = TRUE) %>%
    slice(1) %>%
    ungroup() %>%
    select(var_name, value_num, value_chr = label)
}
evidence <- function(s, w, cols) {
  bind_rows(lapply(cols, function(cc) {
    tibble(var_name = norm_name(cc), value_num = num_value(s[[cc]]),
           label = clean_val_label(own_label(s[[cc]]))) %>%
      count(var_name, value_num, label) %>% mutate(wave = w)
  }))
}

# ---- 1. metadata -------------------------------------------------------------
meta_old <- readRDS("atp_long/atp_metadata.rds")
stopifnot(!any(NEW_WAVES %in% meta_old$wave))
new_s <- setNames(lapply(NEW_WAVES, function(w) read_wave(wave_file(w))), NEW_WAVES)
meta_new <- bind_rows(Map(wave_meta, new_s, NEW_WAVES)) %>% arrange(wave, var_name)
meta <- bind_rows(meta_old, meta_new)
for (cn in c("var_label", "var_class", "n_value_labels")) names(meta[[cn]]) <- meta$var_name
stopifnot(identical(meta[seq_len(nrow(meta_old)), ], meta_old))

# ---- 2. what the existing parts hold -----------------------------------------
old_val <- list(); old_n <- list()
for (p in OLD_PARTS) {
  d <- readRDS(p)
  old_val[[p]] <- d %>% count(wave, var_name, var_label, value_num, value_chr)
  old_n[[p]]   <- d %>% distinct(wave, caseid) %>% count(wave)
  rm(d); invisible(gc())
}
old_val <- bind_rows(old_val); old_n <- bind_rows(old_n)
old_vocab <- unique(old_val$var_name)

cnt_of <- function(m) m %>% group_by(var_name_norm) %>% summarise(k = n_distinct(wave), .groups = "drop")
stacked <- function(cnt) cnt$var_name_norm[cnt$k >= 5 & !cnt$var_name_norm %in% EXCL &
                                             !grepl("^(F|CR)_", cnt$var_name_norm)]
items_old <- stacked(cnt_of(meta_old))
items_new <- stacked(cnt_of(meta))
stopifnot(all(items_old %in% old_vocab))

# respondents per wave (for the max-rows label rule)
n_by_wave <- setNames(old_n$n, old_n$wave)
for (w in NEW_WAVES) n_by_wave[as.character(w)] <- nrow(new_s[[as.character(w)]])
need_n <- setdiff(unique(meta$wave[meta$var_name_norm %in% items_new]), as.integer(names(n_by_wave)))
for (w in need_n) n_by_wave[as.character(w)] <- nrow(read_wave(wave_file(w), col_select = 1))

# ---- 3. labels -----------------------------------------------------------------
# existing items: the label the rule gives on W1-W155 is the one in the parts
lab_old <- canon_label(meta_old %>% filter(var_name_norm %in% items_old), n_by_wave)
in_parts <- paste(old_val$var_name, old_val$var_label)
stopifnot(all(paste(lab_old$var_name, lab_old$var_label) %in% in_parts))
fresh <- setdiff(items_new, items_old)          # newly stacked items (+ GROUP_TRUST_B)
lab_fresh <- canon_label(meta %>% filter(var_name_norm %in% fresh), n_by_wave)
labels <- c(setNames(lab_old$var_label, lab_old$var_name), setNames(lab_fresh$var_label, lab_fresh$var_name))

# value labels of existing items: harmonised mapping found in the parts (rows
# from the item's own same-named column, with the item's harmonised label)
norm_key <- paste(meta_old$wave, meta_old$var_name_norm)
vd_old <- old_val %>%
  filter(paste(wave, var_name) %in% norm_key | var_name %in% fresh) %>%
  filter(!(var_name %in% lab_old$var_name) | var_label == labels[var_name]) %>%
  distinct(var_name, value_num, value_chr) %>%
  group_by(var_name, value_num) %>% filter(n() == 1, !is.na(value_chr), !is.na(value_num)) %>% ungroup()

# value labels of newly stacked items: max-rows rule over all their waves
ev <- list()
for (w in sort(unique(meta$wave[meta$var_name_norm %in% setdiff(fresh, old_vocab)]))) {
  s <- if (as.character(w) %in% names(new_s)) new_s[[as.character(w)]] else read_wave(wave_file(w))
  cols <- names(s)[norm_name(names(s)) %in% setdiff(fresh, old_vocab)]
  if (length(cols)) ev[[length(ev) + 1]] <- evidence(s, w, cols)
}
vd_fresh <- label_mode(bind_rows(ev))

# remaining values of existing items (not labelled in the parts): rule over the new waves
ev_new <- bind_rows(lapply(NEW_WAVES, function(w) {
  s <- new_s[[as.character(w)]]
  evidence(s, w, names(s)[norm_name(names(s)) %in% intersect(items_new, old_vocab)])
}))
vd_rest <- label_mode(ev_new) %>% anti_join(vd_old, by = c("var_name", "value_num"))
amb <- old_val %>% filter(paste(wave, var_name) %in% norm_key) %>%
  distinct(var_name, value_num, value_chr) %>% count(var_name, value_num) %>% filter(n > 1)
vd_rest <- vd_rest %>% anti_join(amb, by = c("var_name", "value_num"))   # ambiguous: keep own label
vdict <- bind_rows(vd_old, vd_fresh, vd_rest)
stopifnot(!anyDuplicated(vdict[c("var_name", "value_num")]))

# ---- 4. build the new waves --------------------------------------------------
new_rows <- list()
for (w in NEW_WAVES) {
  b <- build_wave(new_s[[as.character(w)]], w, items_new, labels, vdict, CROSSWALK)
  message(sprintf("W%d: %d rows, %d items, id %s, weight %s", w, nrow(b),
                  length(unique(b$var_name)), attr(b, "id_col"), attr(b, "weight_col")))
  attr(b, "id_col") <- NULL; attr(b, "weight_col") <- NULL
  new_rows[[length(new_rows) + 1]] <- b
}
stack_new <- bind_rows(new_rows)
old3 <- readRDS(OLD_PARTS[3])
template <- old3[0, ]
stopifnot(identical(names(stack_new), names(template)),
          identical(vapply(stack_new, typeof, ""), vapply(template, typeof, "")))

# ---- 5. save (gzip, like the existing parts), splitting if > MAX_BYTES -------
save_parts <- function(x, waves) {
  f <- if (identical(waves, NEW_WAVES)) paste0(OUT_STEM, ".rds") else
    sprintf("atp_long/atp_long_W%d_to_W%d.rds", min(waves), max(waves))
  saveRDS(x %>% filter(wave %in% waves), f, compress = "gzip")
  if (file.size(f) > MAX_BYTES && length(waves) > 1) {
    file.remove(f)
    h <- ceiling(length(waves) / 2)
    c(save_parts(x, waves[1:h]), save_parts(x, waves[-(1:h)]))
  } else f
}
written <- save_parts(stack_new, NEW_WAVES)
saveRDS(meta, "atp_long/atp_metadata.rds", compress = "gzip")
for (f in written) message(sprintf("%s: %.1f MB", f, file.size(f) / 1e6))

# ---- 6. reproduction check: rebuild W154 and W155 with the same code ---------
lab_chk <- setNames(lab_old$var_label, lab_old$var_name)
vd_chk  <- old3 %>% filter(paste(wave, var_name) %in% norm_key, var_name %in% items_old) %>%
  filter(var_label == lab_chk[var_name]) %>% distinct(var_name, value_num, value_chr) %>%
  group_by(var_name, value_num) %>% filter(n() == 1, !is.na(value_chr)) %>% ungroup()
xw_chk  <- tribble(~wave, ~source, ~var_name, 155L, "GROUP_TRUST_b_W155", "GROUP_TRUST_B")
for (w in c(154, 155)) {
  b <- build_wave(read_wave(wave_file(w)), w, items_old, lab_chk, vd_chk, xw_chk)
  attr(b, "id_col") <- NULL; attr(b, "weight_col") <- NULL
  ok <- identical(as.data.frame(b), as.data.frame(old3 %>% filter(wave == w)))
  message(sprintf("rebuild W%d identical to atp_long_W108_to_W155.rds rows: %s", w, ok))
}

# ---- Notes on what was not added ----------------------------------------------
# W60: atp/W60_Jun20.sav and atp/black faith all respondents.sav are the same
#   file (same md5): the multi-panel "Faith Among Black Americans" dataset
#   (SAMPLE variable, CASEID instead of QKEY, MAINWEIGHT/ALTWEIGHT, no _W60
#   suffixes, no F_ variables). Only REG and MARITAL match stacked names, as
#   unsuffixed recodes with "Not answered" codes. No QKEY means no caseid that
#   links to the panel, and no ATP weight or demographics, so it cannot be
#   stacked by these rules.
# Half waves: the wave column is an integer, so 8.5 etc. cannot be stored
#   without a new identifier. Under the existing suffix rule (_W<digits>$) they
#   also contribute no rows: _W24.5-style names are never normalised, and W8.5
#   and W14.5 hold no stacked items at all. (A .5-aware rule would match ECON1,
#   GOVFEEL, POL1DT, POL1DTSTR in W24.5; SATLIFEC in W48.5; COVIDFOL and
#   COVIDTHREAT_A-D in W63.5.) The existing metadata already lists the
#   W8.5, W48.5 and W63.5 variables under waves 8, 48 and 63.
