# PPIC Statewide Survey: long stacked file of every wave in this folder (210 waves, Apr 1998 - Oct 2026)
#
# Layout follows atp_long: one row per respondent x item answered, with harmonized respondent
# characteristics repeated on every row, then var_name / var_label / value_num / value_chr.
#
#   ppic_long_<years>.rds    the long file in four parts (1998-2007, 2008-2014, 2015-2020, 2021-2026; 29.5M rows),
#                            split so each stays under GitHub's 100 MB limit. Stack with dplyr::bind_rows()
#                            (the factor columns have different levels in each part)
#   ppic_long_respondents.rds one row per respondent: wave, caseid, weight and the harmonized columns
#   ppic_long_vars.rds       one row per wave x variable: name, label, question text, levels, n answering, use in
#                            harmonization, qid (same question across waves) and series
#   ppic_long_series.rds     trend-series crosswalk: one row per series x wave x item, 56 series (SERIES below), e.g.
#                            gov_approve (163 waves), interest_politics (197), ca_direction (146), pres_approve (133)
#   ppic_long_waves.rds      one row per wave: sample, n, weight and the source variable behind every harmonized column
#   ppic_long_recodes.rds    every source level -> harmonized category, by wave and column (n respondents per level)
#
# Source files are the per-wave ppic_<month>_<year>.rds files (haven::read_sav() |> as_factor()), so the
# original SPSS codes are gone; factor levels are in PPIC's code order.
#
# Long rows
#   * every variable except the case id and the weight (which are columns), including the demographic
#     items behind the harmonized columns, so the raw coding is always there
#   * a row exists only where the respondent has a value; items a respondent was not asked (skip patterns,
#     split samples) have no row. Don't know / refused / prefer not to answer are values and do have rows
#   * series: the trend series the item belongs to (NA for most items); filter on it to pull one question across
#     waves. Series are matched on wording and response options and hold one response scale each; office-holder
#     series pool the people in the job (gov_approve: Davis, Schwarzenegger, Brown, Newsom). Checked: one item
#     per wave except 2010_07 offshore_drilling (two split-sample versions), and every wave-to-wave jump of
#     more than 15 points matches a real event (9/11, the 2008 crash, new presidents and governors, COVID,
#     the 2021-22 drought) or a non-statewide sample
#   * qid in ppic_long_vars.rds: one id per question wording after instructions, pronunciation guides, lead-ins
#     and the names of the sitting governor / president are set aside (qid_waves = waves asking it). Broader and
#     unchecked: use it to find recurring items, series for analysis
#   * value_chr: the answer label (whitespace and mis-encoded apostrophes cleaned)
#   * value_num: for factor items, the answer's position among the item's substantive levels in PPIC's order
#     (1 = first listed answer, e.g. "approve", "very liberal", "yes"); NA for don't know / refused /
#     prefer not to answer / skipped and for bare numeric codes without a label. For items whose levels are
#     numbers (age, years at address, number of adults) and numeric variables, value_num is the number
#
# Harmonized columns are matched by question wording, not variable name (PPIC renumbers items every wave:
# d7 is income in some waves and marital status in others). Every source variable is listed in
# ppic_long_waves.rds and every level mapping in ppic_long_recodes.rds. Notes:
#   * caseid: the file's respondent id as text (numeric ids through 2022, Qualtrics-style "R_..." ids after);
#     wave + caseid is unique. Row number where the file has no id (2 cases), "_1" suffix on a repeated id (1)
#   * weight: the file's final weight (ASRWT, an age x sex x region weight, in 2000_08). NA for 5-62
#     respondents in 27 waves from 1999-2005, as in the source files. Some later files carry a second weight
#     (weight2, WT34a); those stay in the long rows as items
#   * sample: 10 waves are not statewide adults (9 regional surveys and the 2010_12 post-election voter
#     survey); filter sample == "Statewide adults" before pooling
#   * county: names or FIPS codes (1999-2001 files); the four 1998 files only have a 4-region code
#     (LA metro / Bay Area / Central Valley / other), so county and region are NA there
#   * region: PPIC's regions, built from county
#   * agecat: from exact age, else the age-category item. The 1998-1999_01 files only have categories in
#     18-29 / 30-34 / ... bins, which don't fit, so age and agecat are NA there
#   * raceth: PPIC's combined race/ethnicity item where there is one, otherwise built from the Hispanic-origin
#     item plus the first race mention (a second, different race mention -> Other/multiracial)
#   * income: PPIC's bins have been the same since 1998; $100k+ pools the later $100-200k and $200k+ bins
#   * partyreg: the party registration item. 31 public files leave that item out but keep the follow-ups,
#     which PPIC asks by registration: strong Democrat of registered Democrats, strong Republican of
#     registered Republicans, "closer to" of decline-to-state voters and of adults who are not registered;
#     other-party registrants get none. There partyreg is rebuilt (partyreg_method == "rebuilt"):
#     strong-Democrat item answered -> Democrat, strong-Republican -> Republican, not registered -> Not
#     registered, registered and "closer to" answered -> Decline-to-state; other-party registrants stay NA.
#     Checked on 10 waves that have the party item: the rule agrees with it for 92-97% of respondents; in
#     rebuilt waves Decline-to-state also takes in the ~2% of registered voters who don't know their party.
#     5 waves have no party item (partyreg_method "none": partyreg NA, registered kept), including 2024_07,
#     which has the follow-ups but no registration item to tell decline-to-state from unregistered adults.
#     1999_09 has one code for other party and independent: those are NA
#   * pid_lean / pid7: registered voters only. PPIC asks "closer to" of unregistered adults in most waves but
#     not all (not in Mar-Jul 2006), so leaners come from decline-to-state voters only; other-party
#     registrants are NA. A wave gets these only if it has every item they need, otherwise they are NA for
#     the whole wave. "Independent" depends on the item's format: about 1-2% where it pushes for a lean
#     ("As of today do you lean more to..."; several April/July waves), 7-16% elsewhere
#   * citizen: Yes for the US-born, the citizenship item for the foreign-born; NA for the whole wave when the
#     file has no citizenship item (about 60 waves)
#   * child18: wording varies: parent/guardian of a child 18 or under (2012+), child 18 or under in the
#     household (2003-2011), children in school (1998-2001); see child18_src
#   * mode: the interview-version variable where there is one (2008+), otherwise "Phone" for waves with
#     interviewer-volunteered [VOL] codes and "Online" for waves with "prefer not to answer" codes. Mode
#     matters: online waves have more "middle of the road", more homeowners and fewer under-$20k incomes
#   * WAVE_NA below: harmonized columns a file can't support are NA for that wave (language 2024_10, educ
#     2017_11); see the waves table note
#
# Fixes to the source files, applied before anything else (and so in the long rows too):
#   * value labels missing, swapped or shifted by one in the public file (LABEL_FIX): language of interview
#     in 9 waves, identified from who answered in each code (Spanish interviews are 91-100% Latino and hold
#     almost no Asian or Black respondents), and the 2007_12 parent item (code 0 = no: 0 is mostly 55+, yes
#     mostly 25-44, 38% yes as in the neighbouring waves)
#   * rows that are empty in every column are dropped (1,642 in 2022_09, which has 1,705 respondents)
suppressPackageStartupMessages({library(dplyr); library(purrr); library(data.table)})
dir  <- "C:/Users/thoma/Documents/GitHub/ps7160/ppic"
args <- commandArgs(TRUE)
stage <- if (length(args) >= 1) args[1] else "all"     # "meta" = respondent file + metadata only
out   <- if (length(args) >= 2) args[2] else dir

# waves ------------------------------------------------------------------------------------------
mon <- c(jan = 1, feb = 2, mar = 3, apr = 4, may = 5, jun = 6, jul = 7, aug = 8, sep = 9, oct = 10, nov = 11, dec = 12)
files <- list.files(dir, "^ppic_.*\\d{4}.*[.]rds$")
files <- files[!grepl("^ppic_long", files)]
waves <- tibble(file = files, s = sub("^ppic_|[.]rds$", "", files)) |>
  mutate(year = as.integer(sub(".*?(\\d{4}).*", "\\1", s)),
         month = unname(mon[substr(sub("_?\\d{4}_?", "", s), 1, 3)]),
         wave = sprintf("%d_%02d", year, month), wave_date = as.Date(sprintf("%d-%02d-01", year, month))) |>
  select(-s) |> arrange(year, month)
stopifnot(nrow(waves) == 210, !anyDuplicated(waves$wave), !anyNA(waves$month))

# regional surveys (county spread in the file plus question wording; the rest are statewide adults)
special <- c("1999_11" = "Central Valley", "2001_03" = "Central Valley", "2003_04" = "Central Valley",
             "2006_06" = "Central Valley", "2000_07" = "San Diego County", "2001_09" = "Orange County",
             "2003_12" = "Orange County", "2003_03" = "Los Angeles County", "2005_03" = "Los Angeles County",
             "2010_12" = "Statewide voters (post-election)")
whole_county <- c("2000_07" = "San Diego", "2001_09" = "Orange")      # files without a county variable

# value labels missing or shifted in the public files: wave -> variable -> c(level in file = correct label).
# Levels that end up with the same name are merged (the file's own empty "Spanish" level and the relabeled code)
LABEL_FIX <- list(
  "1999_09" = list(LANGUAGE = c("9" = "Spanish")),                          # 143 interviews, 100% Latino
  "1999_12" = list(LANGUAGE = c("10" = "English", "20" = "Spanish")),
  "2000_01" = list(LANGUAGE = c("10" = "English", "20" = "Spanish")),
  "2000_08" = list(LANGUAGE = c("2" = "English", "8" = "Spanish")),
  "2000_09" = list(LANGUAGE = c("1" = "English", "2" = "Spanish")),
  "2000_06" = list(LANGUAGE = c("1" = "Spanish", "2" = "English")),         # no labels; 5 Asian + 4 Black in code 1 vs 203 in 2
  "2001_12" = list(LANGUAGE = c("English" = "Spanish", "Spanish" = "English")),   # labels swapped (204 "English" interviews)
  "2007_03" = list(language = c("0" = "English", "English" = "Spanish")),   # labels shifted one code
  "2012_03" = list(language = c("Spanish" = "English", "2" = "Spanish")),   # labels shifted one code
  "2007_12" = list(d4 = c("0" = "no")))
# harmonized columns a wave's public file can't support: left NA for the whole wave (the raw items stay in the long rows)
WAVE_NA <- list(
  "2024_10" = c(language = "language item is English for all 1,646 respondents (13% Spanish in the neighbouring waves)"),
  "2017_11" = c(educ = "education item has no postgraduate answers and 47% some college (32% in the neighbouring waves)"))
read_wave <- function(file, w) {
  x <- readRDS(file.path(dir, file)); note <- NULL
  for (v in names(LABEL_FIX[[w]])) {
    f <- x[[v]]; m <- LABEL_FIX[[w]][[v]]; a <- attr(f, "label")
    if (is.numeric(f)) f <- factor(f)                                   # unlabelled codes (2000_06)
    lv <- trimws(levels(f))
    stopifnot(is.factor(f), all(names(m) %in% lv))
    levels(f) <- ifelse(lv %in% names(m), m[lv], levels(f))
    attr(f, "label") <- a; x[[v]] <- f
    note <- c(note, paste0(v, " relabeled (", paste(names(m), m, sep = " = ", collapse = ", "), ")"))
  }
  filled <- vapply(x, \(v) if (is.character(v)) !is.na(v) & v != "" else !is.na(v), logical(nrow(x)))
  empty <- rowSums(filled) == 0
  if (any(empty)) { x <- x[!empty, ]; note <- c(note, paste(sum(empty), "empty rows dropped")) }
  list(x = x, note = note)
}

# fixed levels of the harmonized columns --------------------------------------------------------------
CO <- c("Alameda", "Alpine", "Amador", "Butte", "Calaveras", "Colusa", "Contra Costa", "Del Norte", "El Dorado",
        "Fresno", "Glenn", "Humboldt", "Imperial", "Inyo", "Kern", "Kings", "Lake", "Lassen", "Los Angeles", "Madera",
        "Marin", "Mariposa", "Mendocino", "Merced", "Modoc", "Mono", "Monterey", "Napa", "Nevada", "Orange", "Placer",
        "Plumas", "Riverside", "Sacramento", "San Benito", "San Bernardino", "San Diego", "San Francisco",
        "San Joaquin", "San Luis Obispo", "San Mateo", "Santa Barbara", "Santa Clara", "Santa Cruz", "Shasta",
        "Sierra", "Siskiyou", "Solano", "Sonoma", "Stanislaus", "Sutter", "Tehama", "Trinity", "Tulare", "Tuolumne",
        "Ventura", "Yolo", "Yuba")                                   # alphabetical = FIPS 001, 003, ..., 115
stopifnot(length(CO) == 58)
REGION <- c(setNames(rep("Central Valley", 19), c("Butte", "Colusa", "El Dorado", "Fresno", "Glenn", "Kern", "Kings",
              "Madera", "Merced", "Placer", "Sacramento", "San Joaquin", "Shasta", "Stanislaus", "Sutter", "Tehama",
              "Tulare", "Yolo", "Yuba")),
            setNames(rep("SF Bay Area", 9), c("Alameda", "Contra Costa", "Marin", "Napa", "San Francisco", "San Mateo",
              "Santa Clara", "Solano", "Sonoma")),
            "Los Angeles" = "Los Angeles", "Orange" = "Orange/San Diego", "San Diego" = "Orange/San Diego",
            "Riverside" = "Inland Empire", "San Bernardino" = "Inland Empire")
LEV <- list(
  sample   = c("Statewide adults", "Statewide voters (post-election)", "Central Valley", "Los Angeles County",
               "Orange County", "San Diego County"),
  mode     = c("Phone", "Phone (landline)", "Phone (cell)", "Online"),
  language = c("English", "Spanish", "Other"),
  region   = c("Central Valley", "SF Bay Area", "Los Angeles", "Orange/San Diego", "Inland Empire", "Other"),
  county   = CO,
  gender   = c("Male", "Female", "Other"),
  agecat   = c("18-24", "25-34", "35-44", "45-54", "55-64", "65+"),
  raceth   = c("Latino", "White", "Black", "Asian", "Other/multiracial"),
  educ     = c("HS or less", "Some college", "College graduate", "Postgraduate"),
  income   = c("Under $20k", "$20k-40k", "$40k-60k", "$60k-80k", "$80k-100k", "$100k+"),
  usborn   = c("Yes", "No"),
  citizen  = c("Yes", "No"),
  homeown  = c("Own", "Rent", "Other"),
  employed = c("Employed", "Not employed"),
  marital  = c("Married", "Living with partner", "Divorced/separated", "Widowed", "Never married"),
  child18  = c("Yes", "No"),
  registered = c("Yes", "No"),
  partyreg = c("Democrat", "Decline-to-state/independent", "Other party", "Republican", "Not registered"),
  pid_lean = c("Democrat", "Lean Democrat", "Independent", "Lean Republican", "Republican"),
  pid7     = c("Strong Democrat", "Not very strong Democrat", "Lean Democrat", "Independent", "Lean Republican",
               "Not very strong Republican", "Strong Republican"),
  ideology = c("Very liberal", "Somewhat liberal", "Middle of the road", "Somewhat conservative", "Very conservative"),
  likevote = c("Likely voter", "Not likely voter"))
HCOLS <- c("sample", "mode", "language", "region", "county", "gender", "age", "agecat", "raceth", "educ", "income",
           "usborn", "citizen", "homeown", "employed", "marital", "child18", "registered", "partyreg", "pid_lean",
           "pid7", "ideology", "likevote")

# text helpers ---------------------------------------------------------------------------------------
clean_txt <- function(s) {
  s <- enc2utf8(as.character(s))
  bad <- !is.na(s) & !validUTF8(s)
  if (any(bad)) s[bad] <- iconv(s[bad], "CP1252", "UTF-8", sub = " ")
  s <- gsub("n\uFFFDt\\b", "n't", s, perl = TRUE)                  # don<?>t -> don't
  s <- gsub("[\u2018\u2019\u0092]", "'", s, perl = TRUE)
  s <- gsub("[\u201C\u201D\u0093\u0094]", "\"", s, perl = TRUE)
  s <- gsub("[\uFFFD\u00A0\t\r\n]+", " ", s, perl = TRUE)
  trimws(gsub(" {2,}", " ", s))
}
key <- function(s) {                                                 # normalized text for matching
  s <- tolower(clean_txt(s))
  s <- gsub("\\[vol\\]|\\(vol\\)|\\(volunteered\\)|\\bvol\\]|~", " ", s, perl = TRUE)
  s <- gsub("<", " under ", gsub(">", " over ", s, fixed = TRUE), fixed = TRUE)   # "< $20K", "> 65"
  s <- gsub("\\s+", " ", s)
  gsub("^(?:(?!-[0-9])[[:space:][:punct:]])+|[[:space:],;.:?]+$", "", s, perl = TRUE)   # keep "-1"
}
NONSUB <- "don'?t know|dont know|do not know|refus|prefer not|^dk\\b|dk/r|no answer|^skipped|^-1$|^missing|^$"
lab  <- function(v) { a <- attr(v, "label"); if (is.null(a)) "" else clean_txt(a) }
qtext <- function(l) {                                               # label without the question number
  l <- sub("^\\[[^]]*\\]\\s*", "", l)                               # "[asked only of Democrats] Q50B. ..."
  trimws(sub("^(q|d|s)?\\d+[a-z]?(/\\s*(q|d)?\\d+[a-z]?)*\\s*[.:)\\-]+\\s*", "", l, ignore.case = TRUE, perl = TRUE))
}

# metadata table for one wave
wave_meta <- function(x) {
  tibble(var = names(x), pos = seq_along(x), label = map_chr(x, lab),
         class = map_chr(x, \(v) class(v)[1]),
         levels = map_chr(x, \(v) if (is.factor(v)) paste(clean_txt(levels(v)), collapse = " | ") else NA_character_),
         nvalid = map_int(x, \(v) if (is.character(v)) sum(!is.na(v) & v != "") else sum(!is.na(v)))) |>
    mutate(lkey = key(label), levkey = key(coalesce(levels, "")))
}
# first variable (in file order) matching a name or label pattern
pick <- function(M, lab = NULL, name = NULL, excl = NULL, levs = NULL, all = FALSE) {
  ok <- rep(FALSE, nrow(M))
  if (!is.null(name)) ok <- ok | grepl(name, M$var, ignore.case = TRUE, perl = TRUE)
  if (!is.null(lab))  ok <- ok | grepl(lab, M$lkey, perl = TRUE)
  if (!is.null(excl)) ok <- ok & !grepl(excl, M$lkey, perl = TRUE)
  if (!is.null(levs)) ok <- ok & (grepl(levs, M$levkey, perl = TRUE) | M$class != "factor")
  ok <- ok & M$nvalid > 0
  if (all) return(M$var[ok])
  if (any(ok)) M$var[ok][1] else NA_character_
}

# map a source variable onto categories: rules = c(category = "regex on key(level)", ...), first hit wins.
# numeric sources use num = c("code" = "category"). Returns the harmonized character vector with the
# level map attached for the recode table.
RECODES <- list()
map_var <- function(x, var, rules = NULL, num = NULL, concept, wave, na_extra = NULL) {
  if (is.na(var)) return(NULL)
  v <- x[[var]]
  if (is.numeric(v) && !is.null(num)) {
    lv <- as.character(sort(unique(na.omit(v)))); cat <- unname(num[lv])
    res <- unname(num[as.character(v)])
    shown <- paste("code", lv)
  } else {
    if (is.numeric(v)) v <- factor(v)
    lv <- if (is.factor(v)) levels(v) else sort(unique(na.omit(as.character(v))))
    k <- key(lv); cat <- rep(NA_character_, length(lv))
    for (i in seq_along(lv)) {
      hit <- which(vapply(rules, \(r) grepl(r, k[i], perl = TRUE), logical(1)))
      if (length(hit)) cat[i] <- names(rules)[hit[1]]
    }
    res <- cat[match(as.character(v), lv)]
    shown <- clean_txt(lv)
  }
  n <- tabulate(match(as.character(x[[var]]), lv), length(lv))
  smallcode <- grepl("^(code )?-?[0-9]+$", key(shown)) & n < 0.03 * sum(n)   # bare don't-know codes (8, 9, 97)
  RECODES[[length(RECODES) + 1]] <<- tibble(wave = wave, column = concept, source_var = var, source_level = shown,
                                            harmonized = cat, n = n,
                                            unmapped = is.na(cat) & !grepl(paste(c(NONSUB, na_extra), collapse = "|"), key(shown), perl = TRUE) &
                                              n > 0 & !smallcode)
  res
}
fct <- function(v, col) factor(v, levels = LEV[[col]])

# harmonize one wave ---------------------------------------------------------------------------------
harmonize <- function(x, w) {
  M <- wave_meta(x); n <- nrow(x); src <- list(); note <- list()
  G <- function(var) if (is.na(var)) rep(NA, n) else x[[var]]
  H <- tibble(.rows = n)

  # case id and weight
  idv <- pick(M, name = "^(id|caseid|respid|resp_id|responseid|record)$")
  if (is.na(idv)) idv <- pick(M, lab = "case ?id|respondent number|response id")
  v <- if (is.na(idv)) seq_len(n) else x[[idv]]
  id <- if (is.numeric(v)) ifelse(is.na(v), NA, format(v, scientific = FALSE, trim = TRUE)) else trimws(as.character(v))
  bad <- is.na(id) | id == ""
  if (any(bad)) { note$caseid <- paste(sum(bad), "missing file id(s): row number used"); id[bad] <- paste0("row", which(bad)) }
  if (anyDuplicated(id)) { note$caseid2 <- paste(sum(duplicated(id)), "duplicated file id(s): suffixed _1"); id <- make.unique(id, sep = "_") }
  wv <- pick(M, name = "^weight$")
  if (is.na(wv)) wv <- pick(M, lab = "final weight|\\bweight$")                # 2000_08: ASRWT, age x sex x region weight
  src$id_var <- idv; src$weight_var <- wv
  src$other_weights <- paste(setdiff(pick(M, name = "wt|weight", all = TRUE), wv), collapse = ", ")
  weight <- if (is.na(wv)) rep(1, n) else as.numeric(x[[wv]])

  # sample, mode, language
  H$sample <- fct(rep(if (w %in% names(special)) special[[w]] else "Statewide adults", n), "sample")
  vv <- pick(M, name = "^version$", lab = "^interview version$")
  n_pna <- sum(grepl("prefer not to answer|~refused~", M$levkey[M$class == "factor"]))     # items with web-style codes
  n_vol <- sum(grepl("\\[vol|\\(vol", M$levels[M$class == "factor"], ignore.case = TRUE))  # items with interviewer codes
  wave_mode <- if (n_pna > 3 * n_vol) "Online" else "Phone"      # a few online files keep 2-4 leftover [VOL] labels
  md <- map_var(x, vv, c("Phone (landline)" = "landline", "Phone (cell)" = "cell", "Online" = "online|web"),
                num = c("1" = "Phone (landline)", "2" = "Phone (cell)", "3" = "Online"), "mode", w)
  H$mode <- fct(if (is.null(md)) rep(wave_mode, n) else coalesce(md, wave_mode), "mode")
  src$mode_src <- if (is.na(vv)) paste0("wave (", wave_mode, ")") else vv
  lg <- pick(M, name = "^language$", lab = "language (of )?interview|record language|enter language")
  H$language <- fct(map_var(x, lg, c(English = "^engl?i?sh|^englsh", Spanish = "^spanish",
                                      Other = "chinese|cantonese|mandarin|madarin|korean|vietnam|tagalog|other"),
                            num = c("1" = "English", "2" = "Spanish"), "language", w) %||% rep(NA, n), "language")
  src$language_src <- lg

  # county and region
  cv <- pick(M, name = "^(county|ncounty)$", lab = "in which california county")
  cty <- rep(NA_character_, n)
  if (!is.na(cv)) {
    v <- x[[cv]]
    if (is.numeric(v)) {
      fips <- sort(unique(na.omit(v))); ok <- fips %% 2 == 1 & fips <= 115
      num <- setNames(ifelse(ok, CO[(fips + 1) / 2], NA), fips)
      cty <- map_var(x, cv, num = num, concept = "county", wave = w)
    } else {
      rules <- setNames(paste0("^", key(CO), "( county)?$"), CO)
      rules[c("Tuolumne", "Riverside")] <- c("^tuol[ou]mne( county)?$", "^rivers(ide|respe)( county)?$")   # file spellings
      cty <- map_var(x, cv, rules, concept = "county", wave = w,
                     na_extra = "^la metro$|^bay area$|^central valley$|^other$|out of state|not in california|^none")
    }
  }
  if (w %in% names(whole_county)) { cty <- rep(whole_county[[w]], n); cv <- "(whole sample)" }
  H$county <- fct(cty, "county")
  H$region <- fct(ifelse(is.na(cty), NA, coalesce(unname(REGION[cty]), "Other")), "region")
  src$county_src <- cv

  # gender
  gv <- pick(M, name = "^(gender|sex|gend)$")
  if (is.na(gv)) gv <- pick(M, lab = "^gender$|^sex$|^respondent gender$|record (respondent'?s? )?gender|gender by observation|what is your gender|are you male or female",
                            excl = "record your gender")
  H$gender <- fct(map_var(x, gv, c(Male = "^male|^man$|^men$", Female = "^female|^woman|^women",
                                    Other = "other|non.?binary|transgender|some other way"),
                          num = c("1" = "Male", "2" = "Female"), "gender", w) %||% rep(NA, n), "gender")
  src$gender_src <- gv

  # age
  agec <- pick(M, lab = "what is your age|^age$|^age categor|between the ages|^age \\(", name = "^age", all = TRUE,
               excl = "how long|child|youngest|oldest")
  is_exact <- map_lgl(agec, \(a) { v <- x[[a]]; if (is.numeric(v)) TRUE else if (is.factor(v))
    mean(grepl("^[0-9]+$", key(levels(v)))) > 0.5 else FALSE })
  ex <- agec[is_exact][1]; ct <- agec[!is_exact][1]
  age <- rep(NA_real_, n)
  if (!is.na(ex)) {
    v <- x[[ex]]
    age <- if (is.numeric(v)) as.numeric(v) else suppressWarnings(as.numeric(sub("^([0-9]+).*", "\\1", key(as.character(v)))))
    age[!is.na(age) & (age < 18 | age > 99)] <- NA
    RECODES[[length(RECODES) + 1]] <<- tibble(wave = w, column = "age", source_var = ex, source_level = "(exact age, 18-99 kept)",
                                              harmonized = NA_character_, n = sum(!is.na(age)), unmapped = FALSE)
  }
  ac <- map_var(x, ct, c("18-24" = "^18 ?(to|-) ?24", "25-34" = "^(25|30) ?(to|-) ?34", "35-44" = "^35 ?(to|-) ?(44|454)",
                         "45-54" = "^45 ?(to|-) ?(54|564)", "55-64" = "^55 ?(to|-) ?64",
                         "65+" = "^65|^over 6[56]|65 or older|65\\+|^66"), concept = "agecat", wave = w,
                na_extra = "^18 ?(to|-) ?29$")
  if (!is.null(ac) && any(grepl("^18 ?(to|-) ?29", key(levels(x[[ct]]))))) {       # 1998-1999_01 bins don't fit
    ac <- NULL; note$agecat <- "agecat NA: age asked in 18-29 / 30-34 / ... bins" }
  agecut <- as.character(cut(age, c(17, 24, 34, 44, 54, 64, 120), labels = LEV$agecat))
  H$age <- age
  H$agecat <- fct(coalesce(agecut, ac %||% rep(NA_character_, n)), "agecat")
  src$age_src <- paste(na.omit(c(ex, ct)), collapse = " + ")

  # race / ethnicity
  race_rules <- c(White = "white|caucasian|caucasion", Black = "black|african", Asian = "asian|pacific|hawaiian",
                  "Other/multiracial" = "^other|other \\(|other$|multi|mulit|american indian|alaska|native american|mixed|two or more",
                  Latino = "hispanic|latino")
  comp <- M |> filter(class == "factor", nvalid > 0, grepl("asian", levkey), grepl("white|caucasian|caucasion", levkey),
                      grepl("hispanic|latino", levkey),
                      grepl("race|ethnic", lkey) | grepl("^(race|raceth|d\\d+com|qd\\d+_1)$", var, ignore.case = TRUE),
                      !grepl("mention #2|_2$|02$", paste(lkey, var)), !grepl("racial background", lkey)) |> pull(var)
  comp <- c(comp[grepl("com$|^race$", comp, ignore.case = TRUE)], comp)[1]
  if (!is.na(comp)) {
    num_race <- if (tolower(comp) == "race") c("5" = "Other/multiracial", "6" = "Other/multiracial") else NULL
    rr <- map_var(x, comp, c(race_rules, if (!is.null(num_race)) c("Other/multiracial" = "^[56]$")), concept = "raceth", wave = w)
    src$raceth_src <- comp
  } else {
    hv <- pick(M, lab = "hispanic,? latino,? or spanish origin|of hispanic or latino origin|are you hispanic|are you latino")
    r1 <- pick(M, lab = "racial background|describe your race", levs = "white")
    r2v <- pick(M, lab = "racial background|describe your race", levs = "white", all = TRUE)
    r2 <- r2v[grepl("_?2$|02$", r2v)][1]; if (!is.na(r2) && identical(r2, r1)) r2 <- NA
    hisp <- map_var(x, hv, c(No = "^no|not hispanic", Yes = "^yes|hispanic|latino"), num = c("1" = "Yes", "2" = "No"),
                    concept = "raceth (Hispanic origin)", wave = w)
    rc1 <- map_var(x, r1, race_rules, concept = "raceth (race, 1st mention)", wave = w)
    rc2 <- if (is.na(r2)) NULL else map_var(x, r2, race_rules, concept = "raceth (race, 2nd mention)", wave = w)
    rr <- rep(NA_character_, n)
    if (!is.null(rc1)) {
      rr <- rc1
      if (!is.null(rc2)) rr[!is.na(rc2) & !is.na(rc1) & rc2 != rc1 & rc2 != "Latino" & rc1 != "Latino"] <- "Other/multiracial"
    }
    if (!is.null(hisp)) { rr[hisp %in% "Yes"] <- "Latino"; rr[is.na(rr) & hisp %in% "No"] <- NA }
    src$raceth_src <- paste(na.omit(c(hv, r1, r2)), collapse = " + ")
    if (!nzchar(src$raceth_src)) src$raceth_src <- NA
  }
  H$raceth <- fct(rr %||% rep(NA, n), "raceth")

  # education
  ev <- pick(M, lab = "last grade of school|^education$|highest level of (school|education)|^educ$",
             excl = "child|parent|mother|father|way\\)|direction|spending|problem", levs = "college")
  H$educ <- fct(map_var(x, ev, c("HS or less" = "high school|less than hs|^hs|some hs|^less than|grade school|^some high",
                                  "Some college" = "some college|trade|vocational|associate|technical",
                                  "College graduate" = "^college grad|^college$|bachelor|4.year",
                                  "Postgraduate" = "post|graduate degree|master|doctor"),
                        num = c("1" = "HS or less", "2" = "HS or less", "3" = "Some college", "4" = "College graduate",
                                "5" = "Postgraduate"), "educ", w, na_extra = "^other") %||% rep(NA, n), "educ")
  src$educ_src <- ev

  # income
  iv <- M |> filter(nvalid > 0, (class == "factor" & grepl("20,000|20k", levkey) & grepl("40,000|40k|39,999", levkey) &
                                   !grepl("(?<!before )\\btax|percent|afford|\\brent\\b|mortgage|\\bcost", lkey, perl = TRUE)) |
                      (class != "factor" & grepl("^income$|household income", lkey))) |> pull(var)
  iv <- iv[1]
  H$income <- fct(map_var(x, iv, c("Under $20k" = "^under \\$?20|^less than \\$?20",
                                    "$20k-40k" = "^\\$?20,?000|^\\$?20k", "$40k-60k" = "^\\$?40,?000|^\\$?40k",
                                    "$60k-80k" = "^\\$?60,?000|^\\$?60k", "$80k-100k" = "^\\$?80,?000|^\\$?80k",
                                    "$100k+" = "^\\$?100|^over \\$?100|^\\$?200"),
                          num = c("1" = "Under $20k", "2" = "$20k-40k", "3" = "$40k-60k", "4" = "$60k-80k",
                                  "5" = "$80k-100k", "6" = "$100k+", "7" = "$100k+"), "income", w) %||% rep(NA, n), "income")
  src$income_src <- iv

  # nativity and citizenship
  bv <- pick(M, lab = "born in the (u\\.?s|united states)|^born in u|^nativity$|^u\\.?s\\.? native$", excl = "parents|mother|father|country|immigra|support|oppose|children")
  cz <- pick(M, lab = "u\\.?s\\.? ?citizen,? or not|^are you a (u\\.?s\\.? )?citizen")
  born <- map_var(x, bv, c(No = "^no|not citizen", Yes = "^yes"), num = c("1" = "Yes", "2" = "No"), "usborn", w)
  H$usborn <- fct(born %||% rep(NA, n), "usborn")
  czb <- if (is.na(bv)) NULL else {     # born-in-US items that also ask citizenship ("No, citizen" / "Not citizen")
    k <- key(as.character(x[[bv]]))
    ifelse(grepl("^no(t born)?,? (u\\.?s\\.? )?citizen", k), "Yes", ifelse(grepl("not (a )?(u\\.?s\\.? )?citizen", k), "No", NA))
  }
  czi <- map_var(x, cz, c(Yes = "^yes|^no(t born)?,? (u\\.?s\\.? )?citizen", No = "^no|not a"),   # "not born, U.S. citizen" = Yes
                 num = c("1" = "Yes", "2" = "No"), "citizen", w)
  cit <- ifelse(H$usborn %in% "Yes", "Yes", NA)
  fb <- H$usborn %in% "No"
  if (!is.null(czb)) cit[fb] <- czb[fb]
  if (!is.null(czi)) cit[fb & is.na(cit)] <- czi[fb & is.na(cit)]
  src$usborn_src <- bv; src$citizen_src <- paste(na.omit(unique(c(if (!is.null(czb) && any(!is.na(czb))) bv, cz))), collapse = " + ")
  if (all(is.na(cit[fb]))) { cit <- rep(NA, n); src$citizen_src <- NA }   # no citizenship item: NA, not "Yes" for the US-born only
  H$citizen <- fct(cit, "citizen")

  # homeownership, employment, marital status, children
  ov <- pick(M, lab = "own or rent|^own/rent")
  H$homeown <- fct(map_var(x, ov, c(Own = "^own", Rent = "^rent", Other = "neither|other|live with|rent.free"),
                           num = c("1" = "Own", "2" = "Rent", "3" = "Other"), "homeown", w) %||% rep(NA, n), "homeown")
  src$homeown_src <- ov
  emv <- pick(M, name = "^d5com$")
  if (is.na(emv)) emv <- pick(M, lab = "current work status|^employment$", excl = "student, homemaker")
  H$employed <- fct(map_var(x, emv, c("Not employed" = "not.?employed|retired|student|homemaker|unemploy|looking|disab",
                                       Employed = "full.time|part.time|self.employed|work for someone|^both$|employed"),
                            num = c("1" = "Employed", "2" = "Employed", "3" = "Not employed"), "employed", w) %||% rep(NA, n), "employed")
  src$employed_src <- emv
  mv <- pick(M, lab = "are you married, divorced|marital status|^marital")
  H$marital <- fct(map_var(x, mv, c(Married = "^married", "Living with partner" = "living with|partner|civil union|same.sex",
                                     "Divorced/separated" = "divorc|separat", Widowed = "widow|wresp",
                                     "Never married" = "never|single"), concept = "marital", wave = w) %||% rep(NA, n), "marital")
  src$marital_src <- mv
  kv <- pick(M, lab = "parent, stepparent,? or legal guardian of any child")
  if (is.na(kv)) kv <- pick(M, lab = "children (18 or under|under 18|under the age of 18)( currently)? living in your household|any children 18 or under currently living")
  if (is.na(kv)) kv <- pick(M, lab = "^children in public school$|^kids in school$|children in school")
  H$child18 <- fct(map_var(x, kv, c(No = "^no children|^no$|^no,|^no kids|^none", Yes = "^yes|in school|have kids|^public|^private|^both|too young"),
                           num = c("1" = "Yes", "2" = "No"), "child18", w) %||% rep(NA, n), "child18")
  src$child18_src <- kv

  # registration and party -------------------------------------------------------------------------
  partyv <- M |> filter(class == "factor", nvalid > 0, grepl("democrat|\\bdem\\b", levkey), grepl("republican|\\brep\\b", levkey),
                        grepl("registered as (a )?democrat|^party$|^party registration$|^party id$|^voter registration$|registered to vote and others|absolutely certain",
                              lkey) | tolower(var) == "party",
                        !grepl("previously|closer|strong|favorable|join a|main reason|third|controls|which party|trust|candidate|vote for",
                               lkey)) |> pull(var)
  partyv <- partyv[1]
  regv <- pick(M, lab = "absolutely certain that you are registered|registered to vote and others are not|^voter registration$|are you registered to vote|^registered$",
               excl = "how important|support|oppose|automatic|same.day|online|deadline", levs = "^yes|\\| ?yes|registered")
  if (!is.na(partyv) && identical(regv, partyv)) regv <- NA
  reg <- map_var(x, regv, c(No = "^no|not registered", Yes = "^yes|^registered"), num = c("1" = "Yes", "2" = "No"),
                 "registered", w)
  pr <- map_var(x, partyv, c("Not registered" = "not registered|^no$|^no,|^not reg",
                             "Decline-to-state/independent" = "independent|decline|d-to-s|\\bdts\\b|^indep|no party|nonpartisan",
                             "Other party" = "other|another|green|libertarian|peace|reform",
                             Democrat = "democrat|^dem\\b", Republican = "republican|^rep\\b"), concept = "partyreg", wave = w)
  near <- function(vs) {   # the follow-up right after the registration/party item: 2016_10, 2018_03 and 2018_10
    if (length(vs) < 2) return(vs)            # also ask strong D/R in a later party-ID battery of all adults
    anc <- na.omit(c(partyv, regv)); if (!length(anc)) return(vs)
    off <- M$pos[match(vs, M$var)] - max(M$pos[M$var %in% anc])
    if (any(off > 0)) vs[off > 0][which.min(off[off > 0])] else vs[which.min(abs(off))]
  }
  sdv <- near(pick(M, lab = "strong democrat", all = TRUE)); srv <- near(pick(M, lab = "strong republican", all = TRUE))
  clv <- near(pick(M, lab = "closer to the republican party or (the )?democratic|closer to the democratic party or (the )?republican", all = TRUE))
  anyv <- function(vs) if (!length(vs)) rep(FALSE, n) else Reduce(`|`, lapply(vs, \(v) !is.na(x[[v]])))
  firstval <- function(vs) if (!length(vs)) rep(NA_character_, n) else
    do.call(coalesce, lapply(vs, \(v) { s <- key(as.character(x[[v]])); s[s == ""] <- NA; s }))
  if (!is.null(pr)) {
    registered <- if (!is.null(reg)) reg else
      ifelse(pr %in% "Not registered", "No", ifelse(!is.na(pr) | grepl("^yes|^registered", key(as.character(x[[partyv]]))), "Yes", NA))
    pr[is.na(pr) & registered %in% "No"] <- "Not registered"
    if (w == "1999_09") { pr[pr %in% "Other party"] <- NA          # one code for other party and independent
      note$partyreg <- "partyreg: other-party and independent registrants share one code (264, no independents): NA" }
    method <- "item"
  } else if (length(sdv) && length(srv) && length(clv) && !is.null(reg)) {
    pr <- ifelse(anyv(sdv), "Democrat", ifelse(anyv(srv), "Republican", NA))
    registered <- reg
    pr[is.na(pr) & registered %in% "No"] <- "Not registered"            # unregistered adults get "closer to" too
    pr[is.na(pr) & registered %in% "Yes" & anyv(clv)] <- "Decline-to-state/independent"
    method <- "rebuilt"
  } else {           # no party item (2024_07 has the follow-ups but no registration item to tell DTS from unregistered)
    registered <- reg %||% rep(NA_character_, n); pr <- rep(NA_character_, n); method <- "none"
  }
  H$registered <- fct(registered, "registered")
  H$partyreg <- fct(pr, "partyreg")
  src$registered_src <- coalesce(regv, partyv); src$partyreg_src <- partyv; src$partyreg_method <- method
  # leaned party and 7-point party: registered voters, waves with every needed item
  sd <- firstval(sdv); sr <- firstval(srv); cl <- firstval(clv)
  lean <- ifelse(grepl("republican", cl), "Lean Republican", ifelse(grepl("democrat", cl), "Lean Democrat",
            ifelse(grepl("neither|other|independent|don'?t know|dont know", cl), "Independent", NA)))
  ind <- H$partyreg %in% c("Decline-to-state/independent", "Other party")
  if (length(clv) && method %in% c("item", "rebuilt")) {
    pl <- ifelse(H$partyreg %in% "Democrat", "Democrat", ifelse(H$partyreg %in% "Republican", "Republican", ifelse(ind, lean, NA)))
    H$pid_lean <- fct(pl, "pid_lean")
    src$pid_lean_src <- paste(c(coalesce(partyv, "rebuilt partyreg"), clv), collapse = " + ")
  } else { H$pid_lean <- fct(rep(NA, n), "pid_lean"); src$pid_lean_src <- NA }
  if (length(clv) && length(sdv) && length(srv) && method %in% c("item", "rebuilt")) {
    st <- function(s) ifelse(grepl("^strong", s), "strong", ifelse(grepl("not (very|so) strong|^not", s), "weak", NA))
    p7 <- case_when(H$partyreg %in% "Democrat" & st(sd) %in% "strong" ~ "Strong Democrat",
                    H$partyreg %in% "Democrat" & st(sd) %in% "weak" ~ "Not very strong Democrat",
                    H$partyreg %in% "Republican" & st(sr) %in% "strong" ~ "Strong Republican",
                    H$partyreg %in% "Republican" & st(sr) %in% "weak" ~ "Not very strong Republican",
                    ind ~ lean)
    H$pid7 <- fct(p7, "pid7")
    src$pid7_src <- paste(c(coalesce(partyv, "rebuilt partyreg"), sdv, srv, clv), collapse = " + ")
  } else { H$pid7 <- fct(rep(NA, n), "pid7"); src$pid7_src <- NA }
  for (v in unique(c(sdv, srv, clv)))                                # level maps of the follow-ups, for the record
    invisible(map_var(x, v, c(strong = "^strong", "not very strong" = "^not", Republican = "republican",
                              Democratic = "democrat", neither = "neither|other|independent"),
                      concept = "pid follow-up", wave = w))

  # ideology and likely voter
  idl <- pick(M, lab = "consider yourself to be politically|^ideology$|^political orientation$|liberal or conservative|^politically",
              excl = "3-way|party", levs = "very liberal")
  H$ideology <- fct(map_var(x, idl, c("Very liberal" = "^very liberal", "Somewhat liberal" = "^somewhat liberal",
                                       "Middle of the road" = "middle|moderate", "Somewhat conservative" = "^somewhat conservative",
                                       "Very conservative" = "^very conservative"),
                            num = c("1" = "Very liberal", "2" = "Somewhat liberal", "3" = "Middle of the road",
                                    "4" = "Somewhat conservative", "5" = "Very conservative"), "ideology", w) %||% rep(NA, n), "ideology")
  src$ideology_src <- idl
  lv <- pick(M, name = "^likevote$")
  if (is.na(lv)) lv <- pick(M, lab = "^likely voters?\\b")
  lk <- map_var(x, lv, c("Not likely voter" = "not likely", "Likely voter" = "likely"), concept = "likevote", wave = w)
  if (!is.null(lk) && is.factor(x[[lv]]) && nlevels(x[[lv]]) == 1) lk[is.na(lk)] <- "Not likely voter"   # 1-level files: blank = not likely
  H$likevote <- fct(lk %||% rep(NA, n), "likevote")
  src$likevote_src <- lv

  for (cl in names(WAVE_NA[[w]])) {
    H[[cl]] <- fct(rep(NA, n), cl); src[[paste0(cl, "_src")]] <- NA
    note[[cl]] <- paste0(cl, " NA: ", WAVE_NA[[w]][[cl]])
  }
  list(H = H, caseid = id, weight = weight, src = src, note = note, M = M)
}

# stage 1: respondents, wave and variable metadata ---------------------------------------------------
R <- list(); W <- list(); V <- list()
for (i in seq_len(nrow(waves))) {
  w <- waves$wave[i]; rw <- read_wave(waves$file[i], w); x <- rw$x
  h <- harmonize(x, w)
  R[[w]] <- tibble(wave = w, wave_date = waves$wave_date[i], caseid = h$caseid, weight = h$weight) |> bind_cols(h$H)
  used <- unlist(h$src[grepl("_src$|_var$", names(h$src))])
  usedv <- map_chr(h$M$var, \(v) { u <- names(used)[map_lgl(used, \(s) !is.na(s) && v %in% strsplit(s, " \\+ ")[[1]])]
                                   if (length(u)) paste(sub("_src$|_var$", "", u), collapse = ", ") else NA_character_ })
  V[[w]] <- h$M |> transmute(wave = w, var_pos = pos, var_name = var, var_label = label, qtext = qtext(label),
                             var_class = class, levels, n_valid = nvalid,
                             in_long = !var %in% c(h$src$id_var, h$src$weight_var), harmonized_as = usedv)
  W[[w]] <- tibble(wave = w, wave_date = waves$wave_date[i], file = waves$file[i], sample = as.character(R[[w]]$sample[1]),
                   n = nrow(x), n_vars = ncol(x), note = paste(c(rw$note, unlist(h$note)), collapse = "; ")) |>
    bind_cols(as_tibble(map(h$src, \(s) if (is.null(s) || length(s) == 0 || identical(s, "")) NA_character_ else as.character(s))))
}
resp <- bind_rows(R) |> mutate(wave = factor(wave, levels = waves$wave))
vars <- bind_rows(V) |> group_by(qtext) |> mutate(qtext_waves = n_distinct(wave)) |> ungroup()
wtab <- bind_rows(W)
recodes <- bind_rows(RECODES)
stopifnot(nrow(resp) == sum(wtab$n))

# question-wording ids: the same question asked in different waves, once interviewer instructions,
# pronunciation guides, lead-ins ("Changing topics,") and the names of the sitting governor / president are set aside
GOVS <- "(governor )?(gray davis|arnold schwarzenegger|jerry brown|gavin newsom)|governor (davis|schwarzenegger|brown|newsom)"
PRES <- "(president )?(george w\\.? ?bush|barack obama|donald trump|joe biden)|president (bush|obama|trump|biden)"
wkey <- function(s) {
  s <- tolower(coalesce(s, ""))
  s <- gsub("\\[[^]]*\\]|\\+[a-z0-9_]+\\+", " ", s, perl = TRUE)                              # [ROTATE], [+q44rd+]
  s <- gsub("\\((read|rotate|probe|if |specify|record|do not|single|interviewer|ask|code)[^)]*\\)", " ", s, perl = TRUE)
  s <- gsub("\\([a-z]+[-.][a-z.-]+\\)", " ", s, perl = TRUE)                                  # (shwarts-in-egg-er)
  s <- gsub(GOVS, " governor_x ", s, perl = TRUE); s <- gsub(PRES, " president_x ", s, perl = TRUE)
  lead <- "^\\W*(on another topic|one another topic|on another issue|on a different topic|changing topics( back to the state)?|turning to the state|next|now|first|and)\\b\\W*"
  repeat { s2 <- sub(lead, "", s, perl = TRUE); if (identical(s2, s)) break; s <- s2 }
  trimws(gsub("[^a-z_]+", " ", s))
}
vars <- vars |> mutate(wording_key = wkey(qtext), qid = ifelse(wording_key == "", NA, match(wording_key, sort(unique(wording_key))))) |>
  group_by(qid) |> mutate(qid_waves = ifelse(is.na(qid), NA, n_distinct(wave))) |> ungroup() |> select(-wording_key)

# trend series: recurring questions with the same response scale, matched on wording (txt, on the question
# text or, in the 1998-2001 files, the short variable label), response options (lev) and exclusions (excl).
# First match wins. Ratings on a different scale (1998-2000 excellent-to-poor job ratings) are their own series
SERIES <- tibble::tribble(
  ~series, ~description, ~txt, ~lev, ~excl,
  "gov_rating", "Governor's job performance: excellent, good, fair or poor (Wilson, Davis; 1998-2000)",
    "(davis|wilson|governor).{0,20}job performance|job performance -- (gray )?davis", "exc?ellent", NA,
  "gov_approve", "Approve or disapprove of the way the governor is handling his job (Davis, Schwarzenegger, Brown, Newsom)",
    "handling (his|her) job as governor|^davis (app|approval)$", "approve", NA,
  "gov_approve_env", "Approve of the governor's handling of environmental issues in California",
    "(governor|davis|schwarzenegger|brown|newsom).{0,40}is handling environmental issues in california", "approve", NA,
  "gov_approve_k12", "Approve of the governor's handling of the state's K-12 public education system",
    "(governor|schwarzenegger|brown|newsom).{0,50}handling the state.s (kindergarten|k-12|k–12|k-to-12)", "approve", NA,
  "pres_rating", "President's job performance: excellent, good, fair or poor (Clinton; 1998-2000)",
    "(clinton|bush).{0,10}job performance", "exc?ellent", NA,
  "pres_approve", "Approve or disapprove of the way the president is handling his job (Bush, Obama, Trump, Biden)",
    "handling (his|her) job as president|^bush (app|approval)$", "approve", NA,
  "pres_approve_env", "Approve of the president's handling of environmental issues in the United States",
    "president.{0,25}is handling environmental issues in the united states", "approve", NA,
  "leg_rating", "California Legislature's job performance: excellent, good, fair or poor (1998-2000)",
    "legislature job performance|job performance -- california legislature", "exc?ellent", NA,
  "leg_approve", "Approve or disapprove of the way the California Legislature is handling its job",
    "california legislature is handling its job", "approve", NA,
  "leg_approve_env", "Approve of the California Legislature's handling of environmental issues",
    "california legislature is handling environmental issues", "approve", NA,
  "leg_approve_k12", "Approve of the California Legislature's handling of the state's K-12 public education system",
    "california legislature is handling the state.s (kindergarten|k-12|k–12|k-to-12)", "approve", NA,
  "cong_rating", "Congress's job performance: excellent, good, fair or poor (1998-2000)",
    "congress job performance", "exc?ellent", NA,
  "cong_approve", "Approve or disapprove of the way the US Congress is handling its job",
    "congress is handling its job", "approve", NA,
  "cong_approve_env", "Approve of the US Congress's handling of environmental issues",
    "congress is handling environmental issues", "approve", NA,
  "own_leg_approve", "Approve of the state legislators representing your assembly and state senate districts",
    "state legislators representing your", "approve", NA,
  "own_rep_approve", "Approve of your own representative in the US House",
    "approve or disapprove of the way your own representative to the u\\.?s\\.? house", "approve", NA,
  "sen_feinstein_approve", "Approve of Dianne Feinstein's job as US Senator",
    "feinstein.{0,30}job as (u\\.?s\\.? ?)?senator", "approve", NA,
  "sen_boxer_approve", "Approve of Barbara Boxer's job as US Senator",
    "boxer.{0,30}job as (u\\.?s\\.? ?)?senator", "approve", NA,
  "sen_harris_approve", "Approve of Kamala Harris's job as US Senator",
    "harris.{0,30}job as (u\\.?s\\.? ?)?senator", "approve", NA,
  "sen_padilla_approve", "Approve of Alex Padilla's job as US Senator",
    "padilla.{0,30}job as (u\\.?s\\.? ?)?senator", "approve", NA,
  "sen_schiff_approve", "Approve of Adam Schiff's job as US Senator",
    "schiff.{0,30}job as (u\\.?s\\.? ?)?senator", "approve", NA,
  "ca_direction", "Things in California generally going in the right or wrong direction",
    "things in (the )?california are (generally )?going in the right|^(ca|california|state) (headed in )?right( or |/)wrong direction\\??$|^right/wrong direction\\??$|^ca direction$|^direction$",
    "right", NA,
  "us_direction", "Things in the United States generally going in the right or wrong direction",
    "things in the united states are (generally )?going in the right", "right", NA,
  "ca_econ_12mo", "California economy: good or bad times financially in the next 12 months",
    "economic conditions in california, do you think that during the next 12 months|^good( times)?/bad times( next 12 mos)?\\??$", "good", NA,
  "us_econ_12mo", "US economy: good or bad times financially in the next 12 months",
    "next 12 months the united states will have good times|us will have good times or bad times financially during the next 12 months", "good", NA,
  "mip_ca", "Most important issue facing people in California (open-ended; codes vary by wave)",
    "most important issue facing (the )?people in california|^ca mip$|^mip in ca\\??$|^most important issues?$|^most serious state problem$",
    NA, "county|central valley|region|schools|colleges",
  "interest_politics", "Interest in politics: a great deal, a fair amount, only a little, none",
    "how much interest would you say you have in politics|^interest in politics\\??$|^political interest$", "great deal", NA,
  "vote_freq", "How often you vote: always, nearly always, part of the time, seldom, never",
    "how often would you say you vote|^frequency of vote$|^how often vote\\??$", "always", NA,
  "budget_problem", "State budget situation a big problem, somewhat of a problem, or not a problem",
    "state budget situation in california", "big problem", NA,
  "trust_state", "Trust the state government in Sacramento to do what is right",
    "trust the state government in sacramento (today )?to do (what|that) is right", "most of the time", "when it comes",
  "trust_fed", "Trust the federal government in Washington to do what is right",
    "trust the federal government in washington (today )?to do what is right", "most of the time", "when it comes",
  "state_big_interests", "State government run by a few big interests or for the benefit of all",
    "state government is pretty much run by a few big interests", "big interests", NA,
  "fed_big_interests", "Federal government run by a few big interests or for the benefit of all",
    "federal government is pretty much run by a few big interests", "big interests", NA,
  "state_waste", "People in state government waste a lot, some, or not much of the money paid in taxes",
    "people in (the )?state government waste", "a lot", NA,
  "fed_waste", "People in the federal government waste a lot, some, or not much of the money paid in taxes",
    "people in (the )?federal government waste", "a lot", NA,
  "third_party", "The two parties do an adequate job, or a third major party is needed",
    "do an adequate job.{0,80}third|is a third major party needed", "third party", NA,
  "dem_party_fav", "Favorable or unfavorable impression of the Democratic Party",
    "unfavorable impression of the democratic party", "favorable", NA,
  "rep_party_fav", "Favorable or unfavorable impression of the Republican Party",
    "unfavorable impression of the republican party", "favorable", NA,
  "initiative_satisfied", "Satisfied with the way the initiative process is working in California",
    "satisfied with the way the initiative process", "satisfied", NA,
  "immig_benefit", "Immigrants are a benefit or a burden to California",
    NA, "immigrants (today )?are a benefit to california", NA,
  "samesex_marriage", "Favor or oppose allowing gay and lesbian couples to be legally married",
    "allowing gay and lesbian couples to (be legally married|enter into same.sex marriages)|^do you favor or oppose allowing same.sex marriages", "favor", NA,
  "roe_overturn", "Want the Supreme Court to overturn Roe v. Wade, or not",
    "overturn (the )?roe|roe v(ersus|\\.)? wade", "overturn roe", NA,
  "offshore_drilling", "Favor or oppose allowing more oil drilling off the California coast",
    "allowing more oil drilling off the california coast|^how about more oil drilling off the california coast", "favor", "prohibit",
  "water_supply_problem", "Supply of water a big problem in your part of California",
    "supply of water is a big problem", "big problem", NA,
  "gw_threat", "How serious a threat global warming / climate change is to California's economy and quality of life",
    "how serious of a threat is (global warming|climate change) to the economy and quality of life", "very serious", NA,
  "gw_when", "When the effects of global warming / climate change will begin",
    "when the effects of (global warming|climate change) will begin", "already begun.*within|start happening within", NA,
  "ca_own_climate_policy", "California making its own climate policies, separate from the federal government",
    "california state government making its own policies,? separate from the federal government", "favor", NA,
  "ab32_support", "Favor the state law requiring California to cut greenhouse gas emissions to 1990 levels by 2020 (AB 32)",
    "greenhouse gas emissions (back )?to 1990 levels by (the year )?2020", "favor", NA,
  "sb32_support", "Favor the state law requiring California to cut greenhouse gas emissions 40% below 1990 levels by 2030 (SB 32)",
    "40 percent below 1990 levels by (the year )?2030", "favor", NA,
  "climate_jobs", "California's efforts to reduce global warming / climate change mean more jobs, fewer jobs, or no effect",
    "california doing things to reduce (global warming|climate change) in the future would cause there to be more jobs", "more jobs", NA,
  "ca_climate_leader", "Importance of California acting as a world leader on climate change",
    "important is it to you that california acts as a (world )?leader", "very important", NA,
  "school_grade", "Grade (A-F) for the quality of the public schools in your neighborhood",
    "rate the quality of public schools in your neighborhood", NA, NA,
  "school_funding", "State funding for your local public schools more than enough, just enough, or not enough",
    "state funding for your local public schools is more than enough", "enough", NA,
  "school_bond_local", "Vote yes or no on a local school construction bond",
    "local school district had a bond measure on the ballot to pay for school construction", "yes", NA,
  "parcel_tax_schools", "Vote yes or no on a local parcel tax for the local public schools",
    "increase local parcel taxes to provide more funds for the local public schools", "yes", NA,
  "k12_quality_problem", "Quality of education in California's K-12 public schools a big problem, somewhat, or not much",
    "how much of a problem is the quality of education in california.s (k|kindergarten|tk)", "big problem", NA)
mk <- tolower(coalesce(na_if(vars$qtext, ""), vars$var_label, "")); lk <- tolower(coalesce(vars$levels, ""))
vars$series <- NA_character_
for (i in seq_len(nrow(SERIES))) {
  s <- SERIES[i, ]
  hit <- is.na(vars$series) & vars$in_long & vars$n_valid > 0 & vars$var_class == "factor" &
    (is.na(s$txt) | grepl(s$txt, mk, perl = TRUE)) & (is.na(s$lev) | grepl(s$lev, lk, perl = TRUE)) &
    (is.na(s$excl) | !grepl(s$excl, mk, perl = TRUE))
  vars$series[hit] <- s$series
}
series_tab <- vars |> filter(!is.na(series)) |> left_join(select(SERIES, series, description), by = "series") |>
  left_join(select(waves, wave, wave_date), by = "wave") |> group_by(series, wave) |> mutate(n_in_wave = n()) |> ungroup() |>
  transmute(series = factor(series, levels = SERIES$series), description, wave, wave_date, var_name, var_label, levels,
            n_valid, n_in_wave) |> arrange(series, wave)
vars <- vars |> mutate(series = factor(series, levels = SERIES$series))

saveRDS(resp, file.path(out, "ppic_long_respondents.rds"))
saveRDS(vars, file.path(out, "ppic_long_vars.rds"))
saveRDS(series_tab, file.path(out, "ppic_long_series.rds"))
saveRDS(wtab, file.path(out, "ppic_long_waves.rds"))
saveRDS(recodes, file.path(out, "ppic_long_recodes.rds"))
cat("respondents:", nrow(resp), "| waves:", nrow(wtab), "| variables:", nrow(vars),
    "| unmapped source levels:", sum(recodes$unmapped), "\n")
if (stage == "meta") quit(save = "no")

# stage 2: long file ---------------------------------------------------------------------------------
item_long <- function(v) {          # value_num / value_chr for one variable, rows with a value only
  if (is.factor(v)) {
    lv <- clean_txt(levels(v)); k <- key(lv); codes <- as.integer(v); keep <- which(!is.na(codes))
    nonsub <- grepl(NONSUB, k, perl = TRUE)
    isnum <- grepl("^-?[0-9]+(\\.[0-9]+)?$", k) & !nonsub
    numlead <- grepl("^-?[0-9]", k) & !nonsub                       # "0 not at all likely", "97 or older"
    labsub <- !nonsub & !isnum
    # bare numbers between two labelled answers are unlabelled scale points: VERY LOW | 2 | 3 | 4 | VERY HIGH
    i <- seq_along(lv); r <- if (any(labsub)) range(which(labsub)) else c(Inf, -Inf)
    inner <- isnum & i > r[1] & i < r[2]
    if (sum(isnum) >= 3 && (all(numlead | nonsub) || ((!any(inner) || sum(isnum) > 9) && mean(isnum | nonsub) > 0.5))) {
      num <- ifelse(numlead, suppressWarnings(as.numeric(sub("^(-?[0-9]+(\\.[0-9]+)?).*", "\\1", k))), NA)   # age, counts, 0-10
    } else {
      sub_ok <- labsub | inner                                     # trailing bare codes (97, 998) stay NA
      num <- rep(NA_real_, length(lv)); num[sub_ok] <- seq_len(sum(sub_ok))
    }
    list(keep = keep, num = num[codes[keep]], chr = lv[codes[keep]])
  } else if (is.numeric(v)) {
    keep <- which(!is.na(v)); list(keep = keep, num = as.numeric(v[keep]), chr = rep(NA_character_, length(keep)))
  } else {
    s <- clean_txt(v); keep <- which(!is.na(s) & s != "")
    list(keep = keep, num = suppressWarnings(as.numeric(s[keep])), chr = s[keep])
  }
}
parts <- list(c(1998, 2007), c(2008, 2014), c(2015, 2020), c(2021, 2026))   # 40-70 MB each
setDTthreads(8)
idw <- setNames(wtab$id_var, wtab$wave); wtw <- setNames(wtab$weight_var, wtab$wave)
ser <- setNames(as.character(vars$series), paste(vars$wave, vars$var_name))
for (p in parts) {
  pw <- waves |> filter(year >= p[1], year <= p[2])
  L <- vector("list", nrow(pw))
  for (i in seq_len(nrow(pw))) {
    w <- pw$wave[i]; x <- read_wave(pw$file[i], w)$x
    items <- setdiff(names(x), c(idw[[w]], wtw[[w]]))
    rr <- as.data.table(resp[resp$wave == w, ])
    D <- rbindlist(lapply(items, \(j) {
      iv <- item_long(x[[j]])
      if (!length(iv$keep)) return(NULL)
      data.table(r = iv$keep, var_pos = match(j, names(x)), var_name = j, var_label = lab(x[[j]]),
                 series = unname(ser[paste(w, j)]), value_num = iv$num, value_chr = iv$chr)
    }))
    L[[i]] <- cbind(rr[D$r], D[, !"r"])
  }
  D <- rbindlist(L); rm(L); gc()
  D[var_label == "", var_label := NA_character_]
  D[, `:=`(var_name = factor(var_name), var_label = factor(var_label), value_chr = factor(value_chr),
           series = factor(series, levels = SERIES$series))]
  f <- file.path(out, sprintf("ppic_long_%d_%d.rds", p[1], p[2]))
  saveRDS(as_tibble(D), f)
  cat(basename(f), ":", nrow(D), "rows,", round(file.size(f) / 2^20, 1), "MB\n")
  rm(D); gc()
}
