# Survey of Income and Program Participation (SIPP), Census Bureau: every core wave of every panel, 1984 to 2025, in ONE set
# of columns. One row per person per month, June 1983 - December 2024. Public domain (U.S. federal data).
#   https://www.census.gov/programs-surveys/sipp/data/datasets.html
#
#   sipp_long_<panels>.rds         all months. The files share columns, types and labels, so dplyr::bind_rows() stacks any of them
#   sipp_december_1983_2024.rds    the whole span in one file: every person, December of each year only
#   sipp_long_codebook.csv         each column: label, codes, months covered, and the Census variable behind it in each era
#   sipp_long_sources.csv          every Census file used (data and record layouts)
# Run "prepare sipp.R" first: it makes the 2018-2025 inputs.
#
# How to weight
# * Use weight * pool_adj. It sums to about the national population in every month. weight alone does not: a panel's first and
#   last months hold only 1-3 of its 4 rotation groups, and panels overlap (most of October 1984 - December 1994, and 2013),
#   so it can add up to a quarter of the country or to three times it.
# * Checked against 66 monthly rates Census published from SIPP for 1983-2024 (poverty, SNAP, Medicaid, Medicare, SSI, AFDC/TANF,
#   Social Security, WIC, unemployment insurance): 62 are within half a point.
# * No replicate or longitudinal weights and no imputation flags are kept. Census has already imputed missing answers.
#
# What is not here
# * No data exist for March-September 2000 and January-April 2008 (between panels). Only one rotation group covers December 2007.
# * 1992 panel, wave 10: Census published no core file. Its rows come from the longitudinal file (three of the
#   four rotation groups), with weight 0 because no monthly weights exist, so they only help when following people over time.
# * The topical modules of 1984-2008 (wealth, disability, child care ...) are in modules/, unmatched across years; join by pid. net_worth here starts in 2013.
# * Panels before 2018 have only these columns. Hours, occupation, class of worker and everything else on the wave files were not
#   matched across eras; for 2018-2025 many of them are in sipp_full_*.
#
# What changed over time (compare across these lines with care)
# * 1996: new interview, and household relationship, income and insurance questions reworded. 2014: one yearly interview about 12 months
#   replaced one every 4 months; amounts and program receipt shift. The 1996 files are Census's later longitudinally edited release.
# * race: "Asian" includes Pacific Islanders through the 2001 panel; from 2004 people can pick several races, and those are in "Other".
# * educ before 1996 comes from highest grade finished (4 years of college = bachelor's); later from the degree itself.
# * state: before 2004 Census combined small states; those groups have codes 101-106, and the groups differ by panel.
# * tanf: from 1996 wave 9 through the 2008 panel, adults whose payments covered only their children are not counted.
# * private_ins includes military coverage throughout. ssi is federal SSI for adults until the 2008 panel, any SSI after.
# * snap_amt and tanf_amt sit on the record of the person who holds the benefit; sum within hhid for a household.
# * earnings, income, educ, marital, emp_status, ssi, socsec, ui are NA under age 15.
# * Money is in dollars of the month, not adjusted for inflation. Top-codes differ by panel.
suppressPackageStartupMessages({library(data.table); library(haven); library(parallel)})
work <- Sys.getenv("SIPP_WORK", file.path(dirname(tempdir()), "sipp_work"))
out  <- Sys.getenv("SIPP_OUT", "C:/Users/thoma/Documents/GitHub/ps7160/sipp")
bash <- "C:/Program Files/Git/bin/bash.exe"
w <- function(...) file.path(work, ...)
for (d in c("old/core", "old/lay", "old/tmp", "old/fst")) dir.create(w(d), showWarnings = FALSE, recursive = TRUE)

# ---- 1. layouts: name -> size and start byte ----
# "D NAME size [begin]" lines; without a begin column the position runs on. Three definition lines in the Census
# files lack their "D" (1985 w4 H3-TENUR, 1987 w2-4 and w7 WICCOV2), hence the looser second pattern.
layout_of <- function(p, k) {
  if (p <= 1989) sprintf("%d_w%d", p, k) else if (p == 1990) c("1990_w1", "1990_w2")[1 + (k > 1)] else
  if (p == 1991) sprintf("%d_w%d", p, k) else c(`1996` = "1996_all", `1992` = "1992_all", `1993` = "1993_all", `2001` = "2001_all",
    `2004` = "2004_all", `2008` = "2008_old2")[[as.character(p)]]
}
read_ddf <- function(f) {
  L <- readLines(f, warn = FALSE, encoding = "latin1"); L <- gsub("\r", "", iconv(L, "latin1", "ASCII", sub = " "))
  rx <- "^(?:D\\s+(\\S+)\\s+(\\d+)(?:\\s+(\\d+))?|:?\\s?([A-Z][A-Z0-9$-]+)\\s+(\\d{1,2})\\s+(\\d{4})\\s*$).*"
  L <- L[grepl(rx, L, perl = TRUE)]; g <- function(i) sub(rx, paste0("\\", i), L, perl = TRUE)
  n <- paste0(g(1), g(4)); s <- as.integer(paste0(g(2), g(5))); b <- suppressWarnings(as.integer(paste0(g(3), g(6)))); pos <- 1L
  for (i in seq_along(b)) { if (is.na(b[i])) b[i] <- pos; pos <- b[i] + s[i] }
  s[grepl("^I20AMT[1-4]$", n)] <- 6L                                       # printed as 5 in three 1984 layouts, 6 in the data
  unique(data.table(var = n, size = s, begin = b), by = "var")
}
# spec: named character, output = source, source "NAME" or "NAME[i,width]" for the i-th answer packed in one field
pull_fixed <- function(file, ddf, spec, ids) {
  src <- sub("\\[.*", "", spec); ix <- match(src, ddf$var)
  if (anyNA(ix)) stop(basename(file), " lacks ", paste(src[is.na(ix)], collapse = " "))
  b <- ddf$begin[ix]; s <- ddf$size[ix]; pk <- grepl("\\[", spec)
  i <- as.integer(sub(".*\\[(\\d+),.*", "\\1", spec[pk])); wd <- as.integer(sub(".*,(\\d+)\\]", "\\1", spec[pk]))
  b[pk] <- b[pk] + (i - 1L) * wd; s[pk] <- wd
  o <- order(b); stopifnot(!anyDuplicated(b), all(b[o][-1] >= (b + s)[o][-length(b)]))
  tmp <- w("old/tmp", paste0(basename(file), "_", Sys.getpid(), ".csv")); on.exit(unlink(tmp))
  system2(bash, c("-c", shQuote(sprintf("%s '%s' | cut -b%s --output-delimiter=, > '%s'", if (grepl("gz$", file)) "gzip -dc" else "unzip -p",
                                        file, paste0(b[o], "-", (b + s - 1L)[o], collapse = ","), tmp))))
  d <- fread(tmp, header = FALSE, col.names = names(spec)[o], colClasses = list(character = which(names(spec)[o] %in% ids)), strip.white = TRUE)
  ch <- setdiff(names(d)[vapply(d, is.character, NA)], ids); if (length(ch)) stop(basename(file), " text in ", paste(ch, collapse = " "))
  lg <- names(d)[vapply(d, is.logical, NA)]; if (length(lg)) d[, (lg) := lapply(.SD, as.integer), .SDcols = lg]
  d
}

# ---- 2. one set of columns ----
yes  <- function(x) as.integer(!is.na(x) & x == 1L)                      # 0 / -1 / 2 / blank = no
grp  <- function(x, ...) { m <- list(...); r <- rep(NA_integer_, length(x)); for (i in seq_along(m)) r[x %in% m[[i]]] <- i; r }
edu_grade <- function(h, done) { b <- h * 2L + (done == 1L)               # highest grade attended + finished it?
  fcase(b < 25L, 1L, b == 25L | b == 42L, 2L, b < 49L, 3L, default = 4L) }  # 12 done or 21 not done = HS; 24 done = BA
st_old <- function(st, p) {                                              # combined states get codes of their own
  if (p == 1984) fcase(st == 90L, 101L, st == 91L, 102L, st > 0L, st) else
  if (p <= 1993) fcase(st == 61L, 103L, st == 62L, 104L, st == 63L, 105L, st > 0L, st) else
  if (p <= 2001) fcase(st == 61L, 103L, st == 62L, 106L, st > 0L, st) else st }
finish <- function(d) {
  d[, date := as.IDate(sprintf("%d-%02d-01", year, month))]
  kid <- d$age < 15L
  for (v in c("ssi", "socsec", "ui")) set(d, which(kid), v, NA_integer_)
  for (v in c("educ", "marital", "emp_status", "union", "earnings", "income", "ssi_amt", "socsec_amt", "ui_amt")) if (v %in% names(d)) set(d, which(kid), v, NA)
  for (v in c("marital", "emp_status")) set(d, which(d[[v]] < 1L), v, NA_integer_)
  d[, insured := pmax(private_ins, medicaid, medicare)]
  if (!"hh_under18" %in% names(d)) d[, hh_under18 := sum(age < 18L), by = .(hhid, date)]
  for (v in COLS) if (!v %in% names(d)) set(d, NULL, v, NA)
  d[, ..COLS]
}
COLS <- strsplit("panel wave rotation refmonth date year month pid hhid weight age sex race hispanic educ marital relate born_us citizen
  state metro tenure group_quarters hh_size hh_under18 fam_size emp_status union earnings income fam_income hh_income fam_poverty
  fam_inc_pov hh_inc_pov snap snap_amt tanf tanf_amt wic ssi ssi_amt socsec socsec_amt ui ui_amt private_ins medicaid medicare insured
  net_worth hh_net_worth", "\\s+")[[1]]

old_codes <- function(d, p) d[, `:=`(panel = p, race = grp(race, 1L, 2L, 4L, 3L), hispanic = as.integer(eth %in% 14:20),
  educ = edu_grade(hg, gc), relate = grp(rrp, 1:2, 3L, 4L, 5L, 6:7), state = st_old(state, p), tenure = fifelse(tenure > 0L, tenure, NA_integer_),
  group_quarters = fifelse(lq > 0L, as.integer(lq >= 8L), NA_integer_), union = fcase(union == 1L, 1L, union == 2L, 0L),
  fam_poverty = fam_poverty / 12, hh_poverty = hh_poverty / 12, weight = weight / 1e4, year = 1900L + year)]
benefits <- function(d) { b <- c("snap", "tanf", "wic", "ssi", "socsec", "ui", "private_ins", "medicaid", "medicare")
  d[, (b) := lapply(.SD, yes), .SDcols = b]
  for (v in paste0(c("snap", "tanf", "ssi", "socsec", "ui"), "_amt")) set(d, which(is.na(d[[v]]) | d[[v]] < 0L), v, 0L)   # -9 or blank = none
  for (v in c("fam_poverty", "hh_poverty")) set(d, which(d[[v]] <= 0), v, NA_real_)
  d[, `:=`(fam_inc_pov = round(fam_income / fam_poverty, 2), hh_inc_pov = round(hh_income / hh_poverty, 2), fam_poverty = round(fam_poverty))] }

# 1984-1989 panels: one record per person per wave with four months side by side
era_a <- function(p, k, f) {
  D <- read_ddf(w("old/lay", paste0(layout_of(p, k), ".ddf"))); o89 <- p == 1989
  once <- c(suid = "SU-ID", rotation = "SU-ROT", entry = "PP-ENTRY", pnum = "PP-PNUM", sex = "SEX", race = "RACE", eth = "ETHNICTY", hg = "HIGRADE", gc = "GRD-CMPL",
            if ("WS1-2044" %in% D$var) c(union = "WS1-2044"))
  mon <- c(addid = "H%d-ADDID", month = "H%d-MONTH", year = "H%d-YEAR", hh_size = "H%d-NP", state = "H%d-STATE", tenure = "H%d-TENUR", lq = "H%d-LVQTR",
           hh_poverty = "H%d-POV$", hh_income = "H%dTOTINC", fam_poverty = "F%d-POV$", fam_income = "F%dTOTINC", fam_size = "F%dNUMPER",
           weight = if (o89) "FINALWGT[%d,10]" else "FNLWGT-%d", rrp = if (o89) "RRP[%d,1]" else "RRP-%d", age = if (o89) "AGE[%d,2]" else "AGE-%d",
           marital = if (o89) "MS[%d,1]" else "MS-%d", income = "PPTOTIN%d", earnings = "PP-EARN%d", emp_status = "ESR-%d", snap = "FOODSTP%d", tanf = "AFDC%d",
           wic = "WICCOV%d", medicaid = if (o89) "CAIDMTH%d" else "CAIDCOV%d", medicare = "CARECOV%d", private_ins = "HIMNTH%d",
           socsec = if (o89) "I01RECIP[%d,1]" else "I01REC%d", socsec_amt = "I01AMT%d", ssi = "I03REC%d", ssi_amt = "I03AMT%d", ui = "I05REC%d", ui_amt = "I05AMT%d",
           tanf_amt = "I20AMT%d", snap_amt = "I27AMT%d")
  sp <- c(once, unlist(lapply(1:4, \(m) setNames(sprintf(mon, m), paste0(names(mon), "..", m)))))
  d <- pull_fixed(f, D, sp, c("suid", "entry", "pnum", paste0("addid..", 1:4)))
  d <- rbindlist(lapply(1:4, \(m) { x <- d[, c(names(once), paste0(names(mon), "..", m)), with = FALSE]; setnames(x, sub("\\.\\..*", "", names(x))); x[, refmonth := m] }))
  if (!"union" %in% names(d)) d[, union := NA_integer_]
  n0 <- nrow(d); d <- d[rrp > 0L & month > 0L]                             # not in the sample that month
  d[, `:=`(wave = k, pid = paste(p, suid, entry, pnum, sep = "_"), hhid = paste(p, suid, addid, sep = "_"))]
  list(d = finish(benefits(old_codes(d, p))), dropped = n0 - nrow(d))
}
# 1990-1993 panels: one record per person per month
era_b <- function(p, k, f) {
  sp <- c(suid = "SUID", rotation = "ROT", addid = "ADDID", entry = "ENTRY", pnum = "PNUM", wave = "WAVE", refmonth = "REFMTH", month = "MONTH", year = "YEAR",
          hh_size = "HNP", state = "HSTATE", tenure = "HTENURE", lq = "HLVQTR", hh_poverty = "HPOV", hh_income = "HTOTINC", fam_poverty = "FPOV", fam_income = "FTOTINC",
          fam_size = "FNP", weight = "FNLWGT", rrp = "RRP", age = "AGE", sex = "SEX", race = "RACE", eth = "ETHNCTY", marital = "MS", hg = "HIGRADE", gc = "GRDCMPL",
          income = "TOTINC", earnings = "EARN", emp_status = "ESR", union = "WS12044", snap = "FOODSTP", tanf = "AFDC", wic = "WICCOV", medicaid = "CAIDCOV",
          medicare = "CARECOV", private_ins = "HIIND", socsec = "R01A", socsec_amt = "S01AMTA", ssi = "R03", ssi_amt = "S03AMT", ui = "R05", ui_amt = "S05AMT",
          tanf_amt = "S20AMT", snap_amt = "S27AMT")
  d <- pull_fixed(f, read_ddf(w("old/lay", paste0(layout_of(p, k), ".ddf"))), sp, c("suid", "addid", "entry", "pnum"))
  n0 <- nrow(d); d <- d[rrp > 0L]
  d[, `:=`(pid = paste(p, suid, entry, pnum, sep = "_"), hhid = paste(p, suid, addid, sep = "_"))]
  list(d = finish(benefits(old_codes(d, p))), dropped = n0 - nrow(d))
}
# 1996-2008 panels: one record per person per month
era_c <- function(p, k, f) {
  D <- read_ddf(w("old/lay", paste0(layout_of(p, k), ".ddf"))); has <- function(v) v %in% D$var
  sp <- c(suid = "SSUID", rotation = "SROTATON", addid = "SHHADID", entry = "EENTAID", pnum = "EPPPNUM", wave = "SWAVE", refmonth = "SREFMON", month = "RHCALMN",
          year = "RHCALYR", hh_size = "EHHNUMPP", state = "TFIPSST", tenure = "ETENURE", hh_poverty = if (p == 1996) "THPOV" else "RHPOV", hh_income = "THTOTINC",
          fam_poverty = if (p == 1996) "TFPOV" else "RFPOV", fam_income = "TFTOTINC", fam_size = "EFNP", weight = "WPFINWGT", rrp = "ERRP", age = "TAGE", sex = "ESEX",
          race = "ERACE", eth = "EORIGIN", marital = "EMS", ed = "EEDUCATE", income = "TPTOTINC", earnings = "TPEARN", emp_status = "RMESR", union = "EUNION1",
          snap = "RCUTYP27", tanf = "RCUTYP20", wic = "RCUTYP25", medicaid = "RCUTYP57", medicare = "ECRMTH", private_ins = "RCUTYP58", socsec = "ER01A",
          socsec_amt = "T01AMTA", ssi = "ER03A", ssi_amt = "T03AMTA", ui = "ER05", ui_amt = "T05AMT", tanf_amt = "T20AMT", snap_amt = "T27AMT",
          if (p == 1996) c(lq = "ELIVQRT"), if (p >= 2004) c(metro = "TMETRO", born_us = "EBORNUS", citizen = "ECITIZEN"))
  d <- pull_fixed(f, D, sp, c("suid", "addid", "entry", "pnum"))
  d[, `:=`(panel = p, race = if (p >= 2004) race else grp(race, 1L, 2L, 4L, 3L), hispanic = if (p >= 2004) as.integer(eth == 1L) else as.integer(eth %in% 20:28),
           educ = fcase(ed < 31L, NA_integer_, ed <= 38L, 1L, ed == 39L, 2L, ed <= 43L, 3L, default = 4L), relate = grp(rrp, 1:2, 3L, 4L, 5:8, 9:13),
           state = st_old(state, p), union = fcase(union == 1L, 1L, union == 2L, 0L), weight = weight / 1e4,
           pid = paste(p, suid, entry, pnum, sep = "_"), hhid = paste(p, suid, addid, sep = "_"))]
  if (p == 1996) d[, `:=`(group_quarters = as.integer(lq >= 8L), fam_poverty = fam_poverty / 12, hh_poverty = hh_poverty / 12)]
  if (p >= 2004) d[, `:=`(metro = fcase(metro == 1L, 1L, metro == 2L, 0L), born_us = yes(born_us), citizen = yes(citizen))]
  list(d = finish(benefits(d)), dropped = 0L)
}

# 1992 panel, wave 10: Census never released a core file, only the panel's 40-month longitudinal file. Months 37-40 are wave 10.
# That file has no monthly weights, so weight = 0 here (the 1993 panel covers the same months). No household threshold, union or family size.
era_lgt <- function(f) {
  M <- 37:40; D <- read_ddf(w("old/lay/1992_lgt.ddf"))
  once <- c(suid = "PP-ID", rotation = "ROT", entry = "PP-ENTRY", pnum = "PP-PNUM", sex = "SEX", race = "RACE", eth = "ETHNICTY", state = "GEO-STE[10,2]", hg = "HIGRADE[10,2]",
            gc = "GRD-CMPL[10,1]", setNames(paste0("G1SRC", 1:10), paste0("src", 1:10)))
  wd <- c(addid = 3, rrp = 1, age = 2, marital = 1, lq = 2, tenure = 1, income = 8, earnings = 7, fam_income = 8, hh_income = 8, fam_poverty = 5, emp_status = 1, medicare = 1,
          medicaid = 1, wic = 1, tanf = 1, snap = 1, mil = 1, own = 1, oth = 1, setNames(rep(5, 10), paste0("amt", 1:10)))
  nm <- c(addid = "HH-ADDID", rrp = "RRP", age = "AGE", marital = "MS", lq = "LIVQTR", tenure = "TENURE", income = "PP-INC", earnings = "PP-EARN", fam_income = "FF-INC", hh_income = "HH-INC",
          fam_poverty = "FF-POV$", emp_status = "ESR", medicare = "CARECOV", medicaid = "CAIDCOV", wic = "WICCOV", tanf = "AFDC", snap = "FOODSTMP", mil = "CHAMP", own = "HIOWNCOV", oth = "HI-OTCOV",
          setNames(paste0("G1-AMT", 1:10), paste0("amt", 1:10)))
  sp <- c(once, unlist(lapply(M, \(m) setNames(sprintf("%s[%d,%d]", nm, m, as.integer(wd)), paste0(names(nm), "..", m)))))
  d <- pull_fixed(f, D, sp, c("suid", "entry", "pnum", paste0("addid..", M)))
  d <- rbindlist(lapply(M, \(m) { x <- d[, c(names(once), paste0(names(nm), "..", m)), with = FALSE]; setnames(x, sub("\\.\\..*", "", names(x))); x[, refmonth := m - 36L] }))
  d <- d[rrp > 0L]
  amt <- function(code) { r <- integer(nrow(d)); for (i in 1:10) { h <- d[[paste0("src", i)]] == code; r <- r + fifelse(h, d[[paste0("amt", i)]], 0L) }; r }
  for (x in list(c("socsec", 1L), c("ssi", 3L), c("ui", 5L), c("tanf", 20L), c("snap", 27L))) set(d, NULL, paste0(x[1], "_amt"), amt(as.integer(x[2])))
  d[, `:=`(socsec = as.integer(socsec_amt > 0L), ssi = as.integer(ssi_amt > 0L), ui = as.integer(ui_amt > 0L), private_ins = as.integer(mil == 1L | own == 1L | oth == 1L),
           union = 0L, weight = 0, hh_poverty = NA_real_, wave = 10L)]
  t0 <- unique(fst::read_fst(w("old/fst/1992_w09.fst"), c("rotation", "refmonth", "date"), as.data.table = TRUE))   # wave 10 = four months after wave 9
  d[t0, date := i.date, on = .(rotation, refmonth)]
  d[, month := month(date) + 4L][, year := year(date) + (month > 12L) - 1900L][month > 12L, month := month - 12L]
  d[, `:=`(entry = sprintf("%02d", as.integer(entry)), addid = sprintf("%02d", as.integer(addid)), pnum = sprintf("%03d", as.integer(pnum)))]   # core-file format
  d[, `:=`(pid = paste(1992, suid, entry, pnum, sep = "_"), hhid = paste(1992, suid, addid, sep = "_"))]
  d[, hh_size := .N, by = .(hhid, year, month)]
  list(d = finish(benefits(old_codes(d, 1992L)))[, union := NA_integer_], dropped = 0L)
}
# 2014 panel (one csv per wave) and the 2018-2025 files (as kept by "prepare sipp.R"): twelve months per person
NEW <- strsplit("SSUID PNUM SPANEL SWAVE MONTHCODE ERESIDENCEID WPFINWGT TAGE_EHC ESEX ERACE EORIGIN EEDUC EMS_EHC ERELRPE EBORNUS ECITIZEN TEHC_ST TEHC_METRO EEHC_TEN TLIVQTR
  RHNUMPER RHNUMU18 RFPERSONS RMESR EJB1_UNION TPEARN TPTOTINC TFTOTINC THTOTINC RFPOV TFINCPOV THINCPOV RSNAP_MNYN TSNAP_AMT RTANF_MNYN TTANF_AMT RWIC_MNYN RSSI_MNYN TSSI_AMT ESSSMNYN TSSSAMT
  EUC1MNYN TUC1AMT RPRIMTH EMLMTH EMDMTH ECRMTH TNETWORTH THNETWORTH", "\\s+")[[1]]
era_d <- function(p, k, f = NULL) {
  if (p == 2014) {
    old <- c(RSNAP_MNYN = "RFSYN", TSNAP_AMT = "TFS_AMT", RTANF_MNYN = "RTANFYN", RWIC_MNYN = "RWICYN")
    h <- strsplit(readLines(unz(f, sprintf("pu2014w%d.csv", k)), 1), "|", fixed = TRUE)[[1]]
    want <- setdiff(NEW, "RSSI_MNYN"); want <- ifelse(want %in% names(old), old[want], want); ix <- sort(match(want, h)); stopifnot(length(ix) == length(want), !anyNA(ix))
    tmp <- w("old/tmp", sprintf("2014_w%d.psv", k)); on.exit(unlink(tmp))
    system2(bash, c("-c", shQuote(sprintf("unzip -p '%s' | cut -d'|' -f%s > '%s'", f, paste(ix, collapse = ","), tmp))))
    d <- fread(tmp, sep = "|", na.strings = "", colClasses = list(character = c("SSUID", "ERESIDENCEID")))
    setnames(d, old, names(old)); d[, RSSI_MNYN := as.integer(!is.na(TSSI_AMT) & TSSI_AMT > 0)]; yr <- 2012L + k
  } else { d <- setDT(fst::read_fst(w("fst", sprintf("pu%d.fst", p)), columns = NEW)); yr <- p - 1L }
  setnames(d, NEW, tolower(NEW))
  r <- d[, .(panel = as.integer(spanel), wave = as.integer(swave), rotation = NA_integer_, refmonth = monthcode, year = yr, month = monthcode, pid = paste(spanel, ssuid, pnum, sep = "_"),
    hhid = paste(spanel, ssuid, eresidenceid, sep = "_"), weight = fcoalesce(as.numeric(wpfinwgt), 0), age = tage_ehc, sex = esex, race = erace, hispanic = as.integer(eorigin == 1L),
    educ = fcase(eeduc <= 38L, 1L, eeduc == 39L, 2L, eeduc <= 42L, 3L, eeduc >= 43L, 4L), marital = ems_ehc, relate = grp(erelrpe, 1:2, c(3L, 5L), 7L, 8:14, c(4L, 6L, 15:18)),
    born_us = as.integer(ebornus == 1L), citizen = as.integer(ecitizen == 1L), state = as.integer(tehc_st), metro = fcase(tehc_metro == 1L, 1L, tehc_metro == 2L, 0L), tenure = eehc_ten,
    group_quarters = if (p >= 2019) as.integer(tlivqtr == 3L) else NA_integer_, hh_size = rhnumper, hh_under18 = rhnumu18, fam_size = rfpersons, emp_status = rmesr,
    union = fcase(ejb1_union == 1L, 1L, ejb1_union == 2L, 0L), earnings = fcoalesce(as.integer(tpearn), 0L), income = fcoalesce(as.integer(tptotinc), 0L), fam_income = tftotinc, hh_income = thtotinc, fam_poverty = rfpov,
    fam_inc_pov = round(tfincpov, 2), hh_inc_pov = round(thincpov, 2), snap = yes(rsnap_mnyn), snap_amt = tsnap_amt, tanf = yes(rtanf_mnyn), tanf_amt = ttanf_amt, wic = yes(rwic_mnyn), ssi = yes(rssi_mnyn),
    ssi_amt = tssi_amt, socsec = yes(esssmnyn), socsec_amt = tsssamt, ui = yes(euc1mnyn), ui_amt = tuc1amt, private_ins = pmax(yes(rprimth), yes(emlmth)), medicaid = yes(emdmth), medicare = yes(ecrmth),
    net_worth = tnetworth, hh_net_worth = thnetworth)]
  for (v in grep("_amt$", names(r), value = TRUE)) set(r, which(is.na(r[[v]])), v, 0L)
  list(d = finish(r), dropped = 0L)
}

# ---- 3. download and harmonize every wave ----
src <- fread(file.path(out, "sipp_long_sources.csv"))                      # file kept here, path at Census
base <- "https://www2.census.gov/programs-surveys/sipp/data/datasets/"
get <- function(f, path) for (i in 1:6) { if (file.exists(f)) return(invisible())
  tryCatch(download.file(paste0(base, path), paste0(f, ".part"), mode = "wb", quiet = TRUE), error = \(e) Sys.sleep(5 * 2^i), warning = \(e) Sys.sleep(5 * 2^i))
  if (file.exists(paste0(f, ".part"))) file.rename(paste0(f, ".part"), f) }
waves <- rbind(src[grepl("^core/\\d{4}_w", file), .(p = as.integer(substr(file, 6, 9)), k = as.integer(sub(".*_w(\\d+)\\..*", "\\1", file)), file)], data.table(p = 2018:2025, k = 1L, file = ""))
one <- function(i) {
  p <- waves$p[i]; k <- waves$k[i]; f <- w("old", waves$file[i]); o <- w("old/fst", if (p >= 2018) sprintf("%d.fst", p) else sprintf("%d_w%02d.fst", p, k))
  if (file.exists(o)) return(NULL); setDTthreads(2)
  r <- if (p <= 1989) era_a(p, k, f) else if (p <= 1993) era_b(p, k, f) else if (p <= 2008) era_c(p, k, f) else era_d(p, k, f)
  setorder(r$d, pid, date); fst::write_fst(r$d, o, compress = 40); fwrite(data.table(p, k, n = nrow(r$d), dropped = r$dropped), w("old/tmp", paste0("log_", basename(o), ".csv"))); invisible(gc()); NULL
}
if (!interactive() && !nzchar(Sys.getenv("SIPP_LIB"))) {
  for (i in seq_len(nrow(src))) get(w("old", src$file[i]), src$path[i])
  cl <- makeCluster(as.integer(Sys.getenv("SIPP_CORES", "4"))); clusterExport(cl, setdiff(ls(), "cl")); clusterEvalQ(cl, {library(data.table); library(haven)})
  invisible(parLapplyLB(cl, order(waves$p %/% 1), one, chunk.size = 1)); stopCluster(cl)
  o <- w("old/fst/1992_w10.fst"); if (!file.exists(o)) fst::write_fst(era_lgt(w("old/core/1992_lgt10.zip"))$d, o, compress = 40)
}

# ---- 4. labels ----
yn <- c(No = 0L, Yes = 1L)
fips <- c(Alabama = 1L, Alaska = 2L, Arizona = 4L, Arkansas = 5L, California = 6L, Colorado = 8L, Connecticut = 9L, Delaware = 10L, `District of Columbia` = 11L, Florida = 12L, Georgia = 13L,
  Hawaii = 15L, Idaho = 16L, Illinois = 17L, Indiana = 18L, Iowa = 19L, Kansas = 20L, Kentucky = 21L, Louisiana = 22L, Maine = 23L, Maryland = 24L, Massachusetts = 25L, Michigan = 26L, Minnesota = 27L,
  Mississippi = 28L, Missouri = 29L, Montana = 30L, Nebraska = 31L, Nevada = 32L, `New Hampshire` = 33L, `New Jersey` = 34L, `New Mexico` = 35L, `New York` = 36L, `North Carolina` = 37L,
  `North Dakota` = 38L, Ohio = 39L, Oklahoma = 40L, Oregon = 41L, Pennsylvania = 42L, `Rhode Island` = 44L, `South Carolina` = 45L, `South Dakota` = 46L, Tennessee = 47L, Texas = 48L, Utah = 49L,
  Vermont = 50L, Virginia = 51L, Washington = 53L, `West Virginia` = 54L, Wisconsin = 55L, Wyoming = 56L, `Puerto Rico and Island Areas` = 60L, `Foreign country` = 61L,
  `ID, NM, SD or WY` = 101L, `MS or WV` = 102L, `ME or VT` = 103L, `IA, ND or SD` = 104L, `AK, ID, MT or WY` = 105L, `ND, SD or WY` = 106L)
LAB <- list(
  panel = list("SIPP panel (year the sample was first interviewed)"), wave = list("Interview wave within the panel"),
  rotation = list("Rotation group: a quarter of the sample, interviewed in the same month (1984-2008 panels)"), refmonth = list("Reference month within the wave (1-4 through the 2008 panel, 1-12 after)"),
  date = list("Month described (first day)"), year = list("Calendar year described"), month = list("Calendar month described"),
  pid = list("Person ID, constant across all waves of a panel"), hhid = list("Household ID (sample unit and address); same value = same household that month"),
  weight = list("Person weight for the month (Census). 0 = no weight for that month"),
  pool_adj = list("Multiply weight by this when panels or months are combined: evens out overlapping panels and missing rotation groups"),
  age = list("Age in the month, years (top-coded at 85-90 depending on the panel)"), sex = list("Sex", c(Male = 1L, Female = 2L)),
  race = list("Race. Asian includes Pacific Islanders before the 2004 panel; Other includes multiracial from 2004", c(White = 1L, Black = 2L, Asian = 3L, Other = 4L)), hispanic = list("Hispanic origin", yn),
  educ = list("Highest education, ages 15+", c(`Less than high school` = 1L, `High school` = 2L, `Some college or associate degree` = 3L, `Bachelor's degree or more` = 4L)),
  marital = list("Marital status, ages 15+", c(`Married, spouse present` = 1L, `Married, spouse absent` = 2L, Widowed = 3L, Divorced = 4L, Separated = 5L, `Never married` = 6L)),
  relate = list("Relationship to householder", c(Householder = 1L, Spouse = 2L, Child = 3L, `Other relative` = 4L, `Nonrelative (incl. unmarried partner, foster child)` = 5L)),
  born_us = list("Born in the United States (2004 panel on)", yn), citizen = list("U.S. citizen (2004 panel on)", yn), state = list("State of residence (FIPS); codes above 100 are states Census combined", fips),
  metro = list("Lives in a metropolitan area (2004 panel on)", yn), tenure = list("Home: owned or rented", c(`Owned or being bought` = 1L, Rented = 2L, `Occupied without rent` = 3L)),
  group_quarters = list("Lives in group quarters (1984-1996 panels, 2019 file on)", yn), hh_size = list("People in the household"), hh_under18 = list("People under 18 in the household"),
  fam_size = list("People in the family"),
  emp_status = list("Employment status in the month, ages 15+", c(`Job all month, worked all weeks` = 1L, `Job all month, missed weeks, no layoff` = 2L, `Job all month, missed weeks, layoff` = 3L,
    `Job part of month, no layoff or looking` = 4L, `Job part of month, some layoff or looking` = 5L, `No job, looking or on layoff all month` = 6L, `No job, looking or on layoff part of month` = 7L,
    `No job, not looking or on layoff` = 8L)),
  union = list("Union or employee-association member, first job (asked of employees; not asked in the 1984 panel or 1985 wave 2)", yn),
  earnings = list("Person's earnings in the month, dollars (ages 15+)"), income = list("Person's total income in the month, dollars (ages 15+)"), fam_income = list("Family income in the month, dollars"),
  hh_income = list("Household income in the month, dollars"), fam_poverty = list("Family poverty threshold, monthly dollars"), fam_inc_pov = list("Family income / poverty threshold, monthly (below 1 = poor)"),
  hh_inc_pov = list("Household income / poverty threshold, monthly (below 1 = poor)"), snap = list("Covered by food stamps / SNAP", yn),
  snap_amt = list("Food stamps / SNAP, dollars in the month, on the record of the person who holds the benefit"), tanf = list("Covered by AFDC / TANF cash assistance", yn),
  tanf_amt = list("AFDC / TANF, dollars in the month, on the record of the person who holds the benefit"), wic = list("Covered by WIC", yn), ssi = list("Received Supplemental Security Income, ages 15+", yn),
  ssi_amt = list("Supplemental Security Income, dollars in the month"), socsec = list("Received Social Security for self, ages 15+", yn), socsec_amt = list("Social Security for self, dollars in the month"),
  ui = list("Received regular unemployment insurance, ages 15+", yn), ui_amt = list("Regular unemployment insurance, dollars in the month"),
  private_ins = list("Private or military health insurance", yn), medicaid = list("Medicaid", yn), medicare = list("Medicare", yn), insured = list("Any health insurance (private, military, Medicaid or Medicare)", yn),
  net_worth = list("Person's net worth at the end of the year, dollars (2013 on)"), hh_net_worth = list("Household net worth at the end of the year, dollars (2013 on)"))
OUT <- append(COLS, "pool_adj", which(COLS == "weight")); stopifnot(setequal(names(LAB), OUT))

# ---- 5. pooling factor and files ----
# Each rotation group stands for a quarter of the nation. A month with R groups in the field (across panels) needs weight x 4 / R; the 2014 panel on
# has no rotation groups and each month is complete, so it counts as 4.
if (!interactive() && !nzchar(Sys.getenv("SIPP_LIB"))) {
F <- list.files(w("old/fst"), full.names = TRUE); stopifnot(length(F) == nrow(waves) + 1)
rg <- unique(rbindlist(lapply(F, \(f) { x <- fst::read_fst(f, c("panel", "rotation", "date", "weight"), as.data.table = TRUE)[weight > 0]
  unique(x[, .(date, unit = fifelse(is.na(rotation), "all", paste(panel, rotation)), n = fifelse(is.na(rotation), 4L, 1L))]) })))
padj <- rg[, .(pool_adj = 4 / sum(n)), by = date]
yr <- as.integer(substr(basename(F), 1, 4))
parts <- list(`1984_1986` = 1984:1986, `1987_1989` = 1987:1989, `1990_1991` = 1990:1991, `1992_1993` = 1992:1993, `1996` = 1996, `2001` = 2001, `2004` = 2004, `2008` = 2008, `2014` = 2014, `2018_2025` = 2018:2025)
build <- function(ff, name, december = FALSE) {
  keep <- if (december) lapply(ff, \(f) which(fst::read_fst(f, "month")[[1]] == 12L)) else vector("list", length(ff))
  col <- function(v) {
    x <- lapply(seq_along(ff), \(i) { r <- fst::read_fst(ff[i], if (v == "pool_adj") "date" else v)[[1]]; if (december) r[keep[[i]]] else r })
    if (v == "date") return(structure(as.Date(unlist(x, use.names = FALSE), origin = "1970-01-01"), label = LAB$date[[1]]))
    if (v == "pool_adj") return(structure(padj$pool_adj[match(unlist(x), as.integer(padj$date))], label = LAB$pool_adj[[1]]))
    x <- unlist(x, use.names = FALSE); if (!is.character(x) && !v %in% c("weight", "fam_inc_pov", "hh_inc_pov")) x <- as.integer(round(x))
    if (length(LAB[[v]]) > 1) labelled(x, LAB[[v]][[2]], LAB[[v]][[1]]) else structure(x, label = LAB[[v]][[1]])
  }
  d <- tibble::new_tibble(lapply(setNames(OUT, OUT), col), nrow = if (december) sum(lengths(keep)) else sum(vapply(ff, \(f) fst::metadata_fst(f)$nrOfRows, 1)))
  o <- file.path(out, paste0(name, ".rds")); saveRDS(d, o); cat(name, dim(d), format(object.size(d), "GB"), round(file.size(o) / 2^20, 1), "MB\n"); invisible(gc())
}
for (n in names(parts)) build(F[yr %in% parts[[n]]], paste0("sipp_long_", n))
build(F, "sipp_december_1983_2024", december = TRUE)

# ---- 6. codebook ----
# Census variable by era: 1984-89 | 1990-93 | 1996-2008 | 2014-2025 (the 2014 panel's names differ slightly, see era_d)
SRC <- fread(text = "
column|p1984_1989|p1990_1993|p1996_2008|p2014_2025
wave|file|WAVE|SWAVE|SWAVE
rotation|SU-ROT|ROT|SROTATON|
refmonth|month 1-4|REFMTH|SREFMON|MONTHCODE
date|H#-MONTH, H#-YEAR|MONTH, YEAR|RHCALMN, RHCALYR|MONTHCODE, file year - 1
pid|SU-ID, PP-ENTRY, PP-PNUM|SUID, ENTRY, PNUM|SSUID, EENTAID, EPPPNUM|SPANEL, SSUID, PNUM
hhid|SU-ID, H#-ADDID|SUID, ADDID|SSUID, SHHADID|SPANEL, SSUID, ERESIDENCEID
weight|FNLWGT-# (1989: FINALWGT)|FNLWGT|WPFINWGT|WPFINWGT
age|AGE-#|AGE|TAGE|TAGE_EHC
sex|SEX|SEX|ESEX|ESEX
race|RACE|RACE|ERACE|ERACE
hispanic|ETHNICTY|ETHNCTY|EORIGIN|EORIGIN
educ|HIGRADE, GRD-CMPL|HIGRADE, GRDCMPL|EEDUCATE|EEDUC
marital|MS-#|MS|EMS|EMS_EHC
relate|RRP-#|RRP|ERRP|ERELRPE
born_us|||EBORNUS (2004 on)|EBORNUS
citizen|||ECITIZEN (2004 on)|ECITIZEN
state|H#-STATE|HSTATE|TFIPSST|TEHC_ST
metro|||TMETRO (2004 on)|TEHC_METRO
tenure|H#-TENUR|HTENURE|ETENURE|EEHC_TEN
group_quarters|H#-LVQTR 8+|HLVQTR 8+|ELIVQRT 8+ (1996)|TLIVQTR 3 (2019 file on)
hh_size|H#-NP|HNP|EHHNUMPP|RHNUMPER
hh_under18|counted from age|counted from age|counted from age|RHNUMU18
fam_size|F#NUMPER|FNP|EFNP|RFPERSONS
emp_status|ESR-#|ESR|RMESR|RMESR
union|WS1-2044|WS12044|EUNION1|EJB1_UNION
earnings|PP-EARN#|EARN|TPEARN|TPEARN
income|PPTOTIN#|TOTINC|TPTOTINC|TPTOTINC
fam_income|F#TOTINC|FTOTINC|TFTOTINC|TFTOTINC
hh_income|H#TOTINC|HTOTINC|THTOTINC|THTOTINC
fam_poverty|F#-POV$ / 12|FPOV / 12|TFPOV / 12 (1996), RFPOV|RFPOV
fam_inc_pov|fam_income / fam_poverty|same|same|TFINCPOV
hh_inc_pov|hh_income / (H#-POV$ / 12)|HPOV|THPOV / 12 (1996), RHPOV|THINCPOV
snap|FOODSTP#|FOODSTP|RCUTYP27|RSNAP_MNYN
snap_amt|I27AMT#|S27AMT|T27AMT|TSNAP_AMT
tanf|AFDC#|AFDC|RCUTYP20|RTANF_MNYN
tanf_amt|I20AMT#|S20AMT|T20AMT|TTANF_AMT
wic|WICCOV#|WICCOV|RCUTYP25|RWIC_MNYN
ssi|I03REC#|R03|ER03A|RSSI_MNYN (2014: TSSI_AMT > 0)
ssi_amt|I03AMT#|S03AMT|T03AMTA|TSSI_AMT
socsec|I01REC#|R01A|ER01A|ESSSMNYN
socsec_amt|I01AMT#|S01AMTA|T01AMTA|TSSSAMT
ui|I05REC#|R05|ER05|EUC1MNYN
ui_amt|I05AMT#|S05AMT|T05AMT|TUC1AMT
private_ins|HIMNTH#|HIIND|RCUTYP58|RPRIMTH or EMLMTH
medicaid|CAIDCOV#|CAIDCOV|RCUTYP57|EMDMTH
medicare|CARECOV#|CARECOV|ECRMTH|ECRMTH
net_worth||||TNETWORTH
hh_net_worth||||THNETWORTH", sep = "|", header = TRUE)
cv <- rbindlist(lapply(OUT, \(v) { m <- unlist(lapply(F, \(f) { x <- fst::read_fst(f, unique(c("date", setdiff(v, "pool_adj")))); if (v == "pool_adj") range(x$date) else if (any(k <- !is.na(x[[v]]))) range(x$date[k]) }))
  data.table(column = v, first_month = format(as.Date(min(m), origin = "1970-01-01"), "%Y-%m"), last_month = format(as.Date(max(m), origin = "1970-01-01"), "%Y-%m")) }))
cb <- data.table(column = OUT, label = vapply(LAB[OUT], \(l) l[[1]], ""), codes = vapply(LAB[OUT], \(l) if (length(l) > 1) paste(l[[2]], names(l[[2]]), sep = " = ", collapse = "; ") else "", ""))
fwrite(SRC[cv[cb, on = "column"], on = "column"][, .(column, label, codes, first_month, last_month, p1984_1989, p1990_1993, p1996_2008, p2014_2025)], file.path(out, "sipp_long_codebook.csv"))
}
