# AP-NORC stacked microdata: append the waves released after the 2014-2025 stack was built
#
#   in : apnorc_long/apnorc_microdata_2014_2025.rds   (1,268,549 rows; built 2026-03-02, no build script kept)
#        ap_norc/<wave>.rds                            (one labelled tibble per public-use file)
#   out: apnorc_long/apnorc_microdata_2014_2026.rds   (the 2014-2025 rows unchanged and in the same order,
#                                                       then 36 new surveys = 54,952 rows)
#
# HOW THE EXISTING STACK IS BUILT (reverse-engineered here; section 3 re-derives and checks it)
# * Unit = an apnorc.org project page (one report) that links a public-use-file (PUF) zip. The catalog,
#   attr(x, "survey_catalog"), lists 521 such pages newest first; survey_idx (chr) is the catalog row
#   (1 = "Younger adults are less engaged...", Aug 2025; 521 = 9/11 study, 2011). Every page gets its own
#   copy of its PUF's respondents, so a PUF behind six reports appears six times: 520 surveys in the data
#   come from 279 distinct PUFs (idx 269, VoteCast 2020 general, is catalogued but has no rows).
#   To pool respondents, keep one survey_idx per puf_url, e.g.
#     x |> group_by(puf_url) |> filter(survey_idx == first(survey_idx)) |> ungroup()
# * Wide: one row per respondent x project; 181 harmonized columns + survey_idx, survey_title,
#   survey_topic, n_respondents (chr, rows in the block) and puf_url.
# * Inclusion: every project page with a PUF link when the catalog was scraped, whatever the study:
#   general-population omnibus polls, AAPI Data, Harris, Pearson, EPIC, USAFacts, MTV, teen, long-term
#   care, Media Insight, VoteCast, ... One data file per zip (e.g. only the general-public file of
#   "Americans and the News Media", only the 2017 file of the democratic-representation zip).
# * Columns: the 181 variable NAMES found in >= 20 catalogued surveys (attr "variable_metadata"), matched on
#   upper-cased names (su_id -> SU_ID). Name only: Q2A in one survey is a different question from Q2A in
#   another; only the AP-NORC standard items (demographics, POLITICS/DEMO/REPUB/INDEP, CUR1, CUR3AB,
#   CURY2*, FAV*, ...) mean the same thing across waves. No new columns are added for new waves.
# * Coding: SU_ID, FINALWT, WEIGHTPOP and STATE are as.numeric(raw) (STATE is a two-letter string in the
#   PUFs, so it is NA everywhere). Every other column is a factor with one fixed level set, and a
#   respondent's numeric code is looked up in one fixed code -> level dictionary per variable (taken from a
#   reference wave's value labels with the "(n) " prefix dropped); codes not in it become NA. The wave's own
#   value labels are not consulted. Consequences: 99 (DK/skipped/refused) is NA almost everywhere,
#   77 "Don't know enough to say" is a level of the FAV items, EDUCATION 5 (post-grad) is NA, EMPSTATUS
#   keeps only 1 "Employed" and 2 "Not employed" (2 is "self-employed" in current waves; 3-7 are NA), and a
#   wave that codes an item differently gets the reference wave's labels. Columns stored as label text
#   (character) become NA; R factors are read as their level positions.
# * Weights: FINALWT exactly as in the file (no rescaling; files whose weight has another name, e.g.
#   VoteCast's state/national weights or WEIGHT, have FINALWT NA). WEIGHTPOP is kept where present.
# * Rows: catalog order, then the PUF's own row order.
#
# CHECK (section 3): every one of the 279 PUF blocks maps to an ap_norc/ file (attr "wave_files" of the
# output) and 275 reproduce exactly from it: factors identical, numerics within 1e-6 (the weights differ
# in the 15th-16th significant digit, a file-format difference). The other 4 differ because of what the
# zip held when the stack was scraped: idx 95 (AAPI Feb 2024), 107 (Harris Nov 2023) and 117 (AAPI Oct
# 2023) have only SU_ID and FINALWT (every factor NA), and idx 377 (college admissions report) used a
# 1,108-case April 2019 extract without CUR1, CUR3AB, RUS2/3/8 and INS1.
#
# WAVES ADDED (36 project pages scraped from apnorc.org on 2026-12-07; table in section 4): the 32 report
# pages from Aug 2025 to Jul 2026 that link a PUF, plus 4 AAPI Data pages from Mar-Jul 2025 whose PUF links
# were added after the catalog was scraped. Files: apnorc_august/september/october/november/december_2025,
# apnorc_january_2026, apnorc_june_2026, uchicago_harris_apnorc_september_2025, epic_2025,
# media_insight_project_2026_codebook and the AAPI Data February/March/April/June 2025 files. The four AAPI
# 2025 files store every item as label text ("(1) 18 to 29"), so under the stack's rules they contribute
# only SU_ID and FINALWT, like the March 2024 AAPI file already in the stack (idx 88). Set
# PARSE_CHARACTER_CODES <- TRUE to read the code from the "(n)" prefix instead (departs from the old rows).
# New survey_idx 522-557, newest first like the catalog (522 = Jul 2026, 557 = AAPI Feb 2025).
# survey_topic for new pages is the topic in the page's breadcrumb; the old catalog's topic agrees with
# that breadcrumb for only 27 of the 53 pages both cover, so its source can't be recovered exactly.
# The label check in section 5 lists codes the dictionary labels differently from the new file itself:
# RELIG codes 4+ in Aug-Dec 2025 and the UChicago file (AP-NORC renumbered RELIG), AGEGRP in Media Insight
# 2026 (its code 1 is 13-17 and comes out "18 to 29"), DJT3 in Jan 2026 (a different question), and
# EDUCATION 4 / EMPSTATUS 1-2 as in every recent wave. The old rows have the same kind of mismatches.
#
# NOT ADDED
# * apnorc.org pages since Aug 2025 that link only crosstab "Banner" zips (no microdata).
# * ap_votecast_2020_general(_1224).rds: catalogued as idx 269 but left out of the original build;
#   ap_votecast_2020_ga_runoff.rds: not linked from any project page.
# * october_2020_ap_norc_poll_puf.rds: same respondents and answers as oct_2020_omnibus.rds (idx 293-294),
#   an earlier release without SU_ID/FINALWT, not linked from any page.
# * perceptions_of_college_admissions_practices_puf_march_2019.rds (1,009 cases): what that project's zip
#   holds now; the stack already has the project (idx 377) with the 1,108-case file it held then.
# * apnorc_demrep_puf_2015.rds, americans_and_the_news_media_puf_journalist.rds and the lower-wage
#   workforce employer file: second files in zips the stack already covers with one file.
#
# Run: Rscript "apnorc_long/append waves 2025-2026.R" [repo folder]   (about 2 minutes, 4 GB RAM)
# Next update: list_apnorc_projects(after = "<date>") (end of section 2) lists new project pages and
# their PUF files; put the ones with a file in ap_norc/ into `new_projects`, point old_file/new_file at
# the newest stack and the next file name, and set CHECK_OLD <- FALSE to reuse its "code_dictionary" and
# "wave_files" attributes.

suppressMessages({
  library(dplyr); library(tidyr); library(purrr); library(tibble); library(haven)
})

# 0. paths and switches --------------------------------------------------------------------------------
args  <- commandArgs(trailingOnly = TRUE)
repo  <- if (length(args) >= 1) args[1] else "C:/Users/thoma/Documents/GitHub/ps7160"
apdir <- file.path(repo, "ap_norc")
out   <- file.path(repo, "apnorc_long")
old_file <- file.path(out, "apnorc_microdata_2014_2025.rds")
new_file <- file.path(out, "apnorc_microdata_2014_2026.rds")
CHECK_OLD <- TRUE                # re-derive the code dictionary and rebuild every existing PUF block
PARSE_CHARACTER_CODES <- FALSE   # FALSE = the stack's rule (text columns -> NA)

# 1. the existing stack --------------------------------------------------------------------------------
old <- readRDS(old_file)
meta_cols <- c("survey_idx", "survey_title", "survey_topic", "n_respondents", "puf_url")
hcols    <- setdiff(names(old), meta_cols)
num_cols <- hcols[vapply(old[hcols], is.numeric, logical(1))]          # SU_ID FINALWT STATE WEIGHTPOP
fac_cols <- setdiff(hcols, num_cols)
catalog  <- attr(old, "survey_catalog")
message(sprintf("old stack: %s rows, %d surveys, %d PUFs", format(nrow(old), big.mark = ","),
                n_distinct(old$survey_idx), n_distinct(old$puf_url)))

# 2. functions -----------------------------------------------------------------------------------------
read_wave <- function(file) {                      # upper-case names, first of any duplicated name
  raw <- as_tibble(readRDS(file.path(apdir, file)))
  names(raw) <- toupper(names(raw))
  raw[, !duplicated(names(raw)), drop = FALSE]
}
wave_codes <- function(raw) {                      # numeric codes of the harmonized columns a file has
  v <- intersect(hcols, names(raw))
  new_tibble(lapply(set_names(v), function(k) {
    z <- raw[[k]]
    if (PARSE_CHARACTER_CODES && is.character(z)) z <- sub("^[(](-?[0-9]+)[)].*$", "\\1", z)
    suppressWarnings(as.numeric(zap_labels(z)))
  }), nrow = nrow(raw))
}
harmonize <- function(codes, dict) {               # codes -> a block with every stack column, in order
  h <- new_tibble(lapply(set_names(names(codes)), function(k) {
    if (k %in% num_cols) return(codes[[k]])
    d <- dict[dict$var == k, ]
    factor(d$level[match(codes[[k]], d$code)], levels = levels(old[[k]]))
  }), nrow = nrow(codes))
  bind_rows(old[0, hcols], h)
}
clean_label <- function(s) trimws(sub("^[(][^)]*[)] *", "", s))

# apnorc.org project pages (WordPress REST API + each page's HTML) with their PUF zip links.
# Not run by the script; for the next update.
list_apnorc_projects <- function(after = "2026-07-01") {
  api <- "https://apnorc.org/wp-json/wp/v2/project"
  pr <- list(); page <- 1
  repeat {
    u <- sprintf("%s?after=%sT00:00:00&per_page=100&page=%d&_fields=date,link", api, after, page)
    p <- tryCatch(suppressWarnings(jsonlite::fromJSON(u)), error = function(e) NULL)   # past the last page: HTTP 400
    if (!length(p)) break
    pr[[page]] <- tibble(date = substr(p$date, 1, 10), project_url = p$link); page <- page + 1
  }
  pr <- bind_rows(pr)
  info <- map(pr$project_url, function(u) {
    html <- paste(readLines(u, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    title <- xml2::xml_text(xml2::xml_find_first(xml2::read_html(html), "//title"))
    h2 <- gsub("\\/", "/", html, fixed = TRUE)
    tp <- regmatches(h2, regexpr('apnorc[.]org/topics/[^"]*#listItem","name":"[^"]*"', h2))
    list(title = sub(" - AP-NORC$", "", title),
         topic = if (length(tp)) sub('.*"name":"([^"]*)"$', "\\1", tp) else NA_character_,
         puf_url = unique(regmatches(html, gregexpr("https?://apnorc[.]org/wp-content/uploads/[^\"' <>]+?[.]zip", html, perl = TRUE))[[1]]))
  })
  pr |> mutate(title = map_chr(info, "title"), topic = map_chr(info, "topic"), puf_url = map(info, "puf_url")) |>
    unnest_longer(puf_url, keep_empty = TRUE) |>
    mutate(file = if_else(is.na(puf_url), NA_character_, tolower(sub("[.]zip$", ".rds", gsub("-", "_", basename(puf_url))))),
           in_ap_norc = file.exists(file.path(apdir, file)))
}

# 3. code dictionary and wave crosswalk, re-derived from the old stack and checked -------------------------
dict <- attr(old, "code_dictionary"); wave_files <- attr(old, "wave_files")
if (CHECK_OLD || is.null(dict)) {
  files <- list.files(apdir, pattern = "[.]rds$")
  message("reading ", length(files), " ap_norc files")
  fcodes <- list(); flabels <- list(); fn <- integer()
  for (f in files) {
    raw <- readRDS(file.path(apdir, f)); if (!is.data.frame(raw)) next
    raw <- as_tibble(raw); names(raw) <- toupper(names(raw)); raw <- raw[, !duplicated(names(raw))]
    fn[f] <- nrow(raw); fcodes[[f]] <- wave_codes(raw)
    flabels[[f]] <- compact(lapply(set_names(intersect(fac_cols, names(raw))), function(k) attr(raw[[k]], "labels")))
  }
  blocks <- old |> distinct(puf_url, survey_idx) |> mutate(idx = as.integer(survey_idx)) |>
    group_by(puf_url) |> summarise(idx = min(idx), n_projects = n(), .groups = "drop") |> arrange(idx)
  first_rows <- split(seq_len(nrow(old)), old$survey_idx)
  ids_by_puf <- lapply(split(old$survey_idx, old$puf_url), unique)

  # (a) which file is each PUF? Dictionary-free: same n, same numerics, and every code maps to one level
  consistent <- function(stk, cd) {
    sum(vapply(hcols, function(v) {
      s <- stk[[v]]
      if (!v %in% names(cd)) return(all(is.na(s)))
      z <- cd[[v]]
      if (v %in% num_cols) return(isTRUE(all.equal(as.numeric(s), z, tolerance = 1e-6)))
      k <- !is.na(s)
      !anyNA(z[k]) && all(tapply(as.integer(s[k]), z[k], function(a) length(unique(a))) == 1)
    }, logical(1)))
  }
  blocks$file <- NA_character_; blocks$same_as <- NA_character_
  for (i in seq_len(nrow(blocks))) {
    stk <- old[first_rows[[as.character(blocks$idx[i])]], hcols]
    cand <- names(fn)[fn == nrow(stk)]
    if (!length(cand)) next
    sc <- vapply(cand, function(f) consistent(stk, fcodes[[f]]), numeric(1))
    best <- cand[sc == max(sc)]
    blocks$file[i] <- best[1]
    if (length(best) > 1) blocks$same_as[i] <- paste(best[-1], collapse = "; ")
  }
  stopifnot(!anyNA(blocks$file))

  # (b) observed code -> level pairs, then codes for levels no wave in the stack uses, from value labels
  pairs <- map_dfr(seq_len(nrow(blocks)), function(i) {
    stk <- old[first_rows[[as.character(blocks$idx[i])]], ]; cd <- fcodes[[blocks$file[i]]]
    map_dfr(intersect(fac_cols, names(cd)), function(v) {
      k <- !is.na(stk[[v]]); tibble(var = v, code = cd[[v]][k], level = as.character(stk[[v]][k]))
    }) |> distinct()
  }) |> distinct()
  stopifnot(!anyDuplicated(pairs[c("var", "code")]), !anyDuplicated(pairs[c("var", "level")]))
  dict <- map_dfr(fac_cols, function(v) tibble(var = v, level = levels(old[[v]]))) |>
    left_join(pairs, by = c("var", "level"))
  for (v in unique(dict$var[is.na(dict$code)])) {
    lv <- dict$level[dict$var == v]
    for (f in names(flabels)) {
      lab <- flabels[[f]][[v]]; if (is.null(lab)) next
      m <- match(lv, clean_label(names(lab)))
      if (!anyNA(m)) {
        ref <- unname(lab[m]); old_code <- dict$code[dict$var == v]
        stopifnot(all(is.na(old_code) | old_code == ref))
        dict$code[dict$var == v] <- ref; break
      }
    }
  }
  stopifnot(!anyNA(dict$code))
  message(sprintf("code dictionary: %d levels of %d factor columns (%d codes seen in the stack)",
                  nrow(dict), length(fac_cols), nrow(pairs)))

  # (c) rebuild every PUF block from its file and compare
  blocks$bad <- map_chr(seq_len(nrow(blocks)), function(i) {
    stk <- old[first_rows[[as.character(blocks$idx[i])]], hcols]
    h <- harmonize(fcodes[[blocks$file[i]]], dict)
    bad <- hcols[!vapply(hcols, function(v) {
      if (v %in% num_cols) isTRUE(all.equal(as.numeric(stk[[v]]), as.numeric(h[[v]]), tolerance = 1e-6))
      else identical(as.character(stk[[v]]), as.character(h[[v]]))
    }, logical(1))]
    paste(bad, collapse = ",")
  })
  blocks$copies_identical <- vapply(seq_len(nrow(blocks)), function(i) {
    ids <- ids_by_puf[[blocks$puf_url[i]]]
    b0 <- old[first_rows[[ids[1]]], hcols]
    all(vapply(ids[-1], function(j) identical(old[first_rows[[j]], hcols], b0), logical(1)))
  }, logical(1))
  message(sprintf("rebuilt %d PUF blocks: %d exact, every project copy identical to its PUF's first: %s",
                  nrow(blocks), sum(blocks$bad == ""), all(blocks$copies_identical)))
  print(blocks |> filter(bad != "") |> transmute(idx, puf = basename(puf_url), file, bad = substr(bad, 1, 60)))
  stopifnot(sum(blocks$bad == "") >= 275)
  wave_files <- old |> distinct(survey_idx, puf_url) |>
    left_join(blocks |> transmute(puf_url, file, same_file_as = same_as,
                                  rebuilt = if_else(bad == "", "exact", paste("differs:", bad))), by = "puf_url")
  rm(fcodes, flabels); invisible(gc())
}

# 4. new project pages (apnorc.org, scraped 2026-12-07), newest first ------------------------------------
new_projects <- tribble(
  ~date, ~file, ~title, ~topic, ~slug, ~zip,
  "2026-07-10", "apnorc_june_2026_puf.rds", "Most Jewish Americans think antisemitism is a serious problem that has escalated in recent years", "Race, Ethnicity, and Social Inequality", "most-jewish-americans-think-antisemitism-is-a-serious-problem-that-has-escalated-in-recent-years/", "2026/06/APNORC_june_2026_PUF.zip",
  "2026-07-09", "apnorc_june_2026_puf.rds", "Few Jewish adults feel supported by the major political parties or the president", "Race, Ethnicity, and Social Inequality", "few-jewish-adults-feel-supported-by-the-major-political-parties-or-the-president/", "2026/06/APNORC_june_2026_PUF.zip",
  "2026-07-08", "apnorc_june_2026_puf.rds", "Among American Jews, views on Jewish identity and Israel vary by religiosity", "Race, Ethnicity, and Social Inequality", "among-american-jews-views-on-jewish-identity-and-israel-vary-by-religiosity/", "2026/06/APNORC_june_2026_PUF.zip",
  "2026-07-07", "apnorc_june_2026_puf.rds", "Democrats are increasingly supportive of the Palestinians, while support for Israel declines", "Government and International Affairs", "democrats-are-increasingly-supportive-of-the-palestinians-while-support-for-israel-declines/", "2026/06/APNORC_june_2026_PUF.zip",
  "2026-06-19", "apnorc_june_2026_puf.rds", "Trump\u2019s overall approval rating is steady", NA, "trumps-overall-approval-rating-is-steady/", "2026/06/APNORC_june_2026_PUF.zip",
  "2026-04-28", "media_insight_project_2026_codebook.rds", "The Evolving News Landscape: Comparing Media Habits and Trust Between Teens and Adults", "News and Media", "the-evolving-news-landscape-comparing-media-habits-and-trust-between-teens-and-adults/", "2026/04/Media-Insight-Project-2026-Codebook.zip",
  "2026-01-15", "apnorc_january_2026_puf.rds", "The public is concerned about Trump\u2019s policy priorities", "Government and International Affairs", "the-public-is-concerned-about-trumps-policy-priorities/", "2026/01/APNORC_january_2026_PUF.zip",
  "2026-01-14", "apnorc_january_2026_puf.rds", "Fewer want the U.S. to take an active role in global affairs", "Government and International Affairs", "fewer-want-the-u-s-to-take-an-active-role-in-global-affairs/", "2026/01/APNORC_january_2026_PUF.zip",
  "2026-01-08", "apnorc_december_2025_puf.rds", "Crowdfunding contributions tend to be small donations to help others in need", "Culture and Society", "crowdfunding-contributions-tend-to-be-small-donations-to-help-others-in-need/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-12-22", "apnorc_december_2025_puf.rds", "Most adults have donated to charities this year", "Culture and Society", "most-adults-have-donated-to-charities-this-year/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-12-19", "apnorc_december_2025_puf.rds", "2026: The public\u2019s priorities and expectations", "Government and International Affairs", "2026-the-publics-priorities-and-expectations/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-12-17", "apnorc_december_2025_puf.rds", "Gift cards and cash are viewed as more appropriate holiday gifts than second-hand items or regifting", "Culture and Society", "gift-cards-and-cash-are-viewed-as-more-appropriate-holiday-gifts-than-second-hand-items-or-regifting/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-12-12", "apnorc_december_2025_puf.rds", "Affordability concerns are driving holiday belt-tightening", "Culture and Society", "affordability-concerns-are-driving-holiday-belt-tightening/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-12-11", "apnorc_december_2025_puf.rds", "Trump\u2019s approval rating slips on the economy and immigration", "Government and International Affairs", "trumps-approval-rating-slips-on-the-economy-and-immigration/", "2025/12/APNORC_december_2025_PUF.zip",
  "2025-11-12", "apnorc_november_2025_puf.rds", "Trump\u2019s approval rating remains low during government shutdown", "Government and International Affairs", "trumps-approval-rating-remains-low-during-government-shutdown/", "2025/11/APNORC_november_2025_PUF.zip",
  "2025-10-30", "apnorc_october_2025_puf.rds", "Few people support the daylight saving time system, and more want year-round light in the evenings", "Culture and Society", "few-people-support-the-daylight-saving-time-system-and-more-want-year-round-light-in-the-evenings/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-10-28", "apnorc_october_2025_puf.rds", "Most are getting into the Halloween spirit, but the holiday has not fully rebounded post-pandemic", "Culture and Society", "most-are-getting-into-the-halloween-spirit-but-the-holiday-has-not-fully-rebounded-post-pandemic/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-10-23", "epic_2025_puf.rds", "Public attitudes toward climate policy, technology, and the environment", "Environment, Energy, and Resilience", "epic-climate-change-2025/", "2025/10/EPIC-2025-PUF.zip",
  "2025-10-21", "apnorc_october_2025_puf.rds", "Many concerned the cost of health care will keep climbing", "Health Care", "many-concerned-the-cost-of-health-care-will-keep-climbing/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-10-19", "apnorc_october_2025_puf.rds", "Most say their financial situation is holding steady, but it\u2019s tenuous", "Government and International Affairs", "most-say-their-financial-situation-is-holding-steady-but-its-tenuous/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-10-17", "apnorc_october_2025_puf.rds", "Increased approval of Trump\u2019s handling of the Israel-Palestine conflict", "Government and International Affairs", "increased-approval-of-trumps-handling-of-the-israel-palestine-conflict/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-10-16", "apnorc_october_2025_puf.rds", "Most see the federal shutdown as a problem and think there is plenty of blame to go around", "Government and International Affairs", "most-see-the-federal-shutdown-as-a-problem-and-think-there-is-plenty-of-blame-to-go-around/", "2025/10/APNORC_october_2025_PUF.zip",
  "2025-09-27", "apnorc_august_2025_puf.rds", "Closed captioning on? It\u2019s a generational thing", "News and Media", "closed-captioning-on-its-a-generational-thing/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-09-25", "apnorc_august_2025_puf.rds", "More people are enjoying movies from the comfort of home", "Culture and Society", "more-people-are-enjoying-movies-from-the-comfort-of-home/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-09-23", "apnorc_september_2025_puf.rds", "About half of the public believe the level of legal immigration to the U.S. should remain the same", "Government and International Affairs", "about-half-of-the-public-believe-the-number-of-legal-immigrants-to-the-u-s-should-remain-the-same/", "2025/09/APNORC_september_2025_PUF.zip",
  "2025-09-19", "apnorc_september_2025_puf.rds", "Pessimism about the direction of the country is growing among Republicans", "Civil Liberties and Security", "pessimism-about-the-direction-of-the-country-is-growing-among-republicans/", "2025/09/APNORC_september_2025_PUF.zip",
  "2025-09-19", "apnorc_august_2025_puf.rds", "More catch-up with late-night shows through clips than watch the full program", "News and Media", "more-catch-up-with-late-night-shows-through-clips-than-watch-the-full-program/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-09-18", "apnorc_september_2025_puf.rds", "Half believe Israel\u2019s military response in the Gaza Strip has gone too far", "Government and International Affairs", "half-believe-israels-military-response-in-the-gaza-strip-has-gone-too-far/", "2025/09/APNORC_september_2025_PUF.zip",
  "2025-09-16", "apnorc_august_2025_puf.rds", "Half the public are fans of sports, but it\u2019s the 1 in 5 who are super fans adopting sports streaming services", "News and Media", "half-the-public-are-sports-fans-but-its-the-1-in-5-who-are-super-fans-adopting-sports-streaming-services/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-09-11", "apnorc_august_2025_puf.rds", "About half of the public watched most of an award show in the past year", "Culture and Society", "about-half-of-the-public-watched-most-of-an-award-show-in-the-past-year/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-09-08", "uchicago_harris_apnorc_september_2025_puf.rds", "Many believe poverty and homelessness are increasing and feel the government has a responsibility to address the issues", "Government and International Affairs", "many-believe-poverty-and-homelessness-are-increasing-and-feel-the-government-has-a-responsibility-to-address-the-issues/", "2025/09/UChicago_Harris_APNORC_september_2025_PUF.zip",
  "2025-08-27", "apnorc_august_2025_puf.rds", "Most say crime is a major problem in America\u2019s cities, but few support a federal takeover of police departments", "Civil Liberties and Security", "most-say-crime-is-a-major-problem-in-americas-cities-but-few-support-a-federal-takeover-of-police-departments/", "2025/08/APNORC_August_2025_PUF.zip",
  "2025-07-23", "aapi_data_june_2025_puf.rds", "AAPI adults are skeptical of tariffs and have more unfavorable views of Trump than before he took office", "Government and International Affairs", "aapi-adults-are-skeptical-of-tariffs-and-have-more-unfavorable-views-of-trump-than-before-he-took-office/", "2025/07/AAPI-Data-June-2025-PUF.zip",
  "2025-05-21", "aapi_data_ap_norc_april_2025_puf.rds", "AAPI adults are concerned about changes to college landscape and intergenerational progress", "Education", "aapi-adults-are-concerned-about-changes-to-college-landscape-and-intergenerational-progress/", "2025/05/AAPI-Data-AP-NORC-April-2025-PUF.zip",
  "2025-04-08", "march_2025_aapi_data_ap_norc_puf.rds", "Most AAPI Adults Disapprove of Current Trump Administration Priorities and Policies", "Environment, Energy, and Resilience", "most-aapi-adults-disapprove-of-current-trump-administration-priorities-and-policies/", "2025/04/March-2025-AAPI-Data-AP-NORC-PUF.zip",
  "2025-03-11", "aapi_data_ap_norc_february_2025_puf.rds", "Many Think the Government Spends Too Little on Key Policy Areas", "Government and International Affairs", "many-think-the-government-spends-too-little-on-key-policy-areas/", "2025/03/AAPI-Data-AP-NORC-February-2025-PUF.zip"
) |>
  mutate(project_url = paste0("https://apnorc.org/projects/", slug),
         puf_url = paste0("https://apnorc.org/wp-content/uploads/", zip),
         survey_idx = max(catalog$survey_idx) + row_number())
stopifnot(file.exists(file.path(apdir, new_projects$file)), !any(new_projects$project_url %in% catalog$project_url))

# 5. build the new blocks --------------------------------------------------------------------------------
new_raw <- map(set_names(unique(new_projects$file)), read_wave)
new_h   <- map(new_raw, function(raw) harmonize(wave_codes(raw), dict))
new_rows <- map_dfr(seq_len(nrow(new_projects)), function(i) {
  h <- new_h[[new_projects$file[i]]]
  h$survey_idx <- as.character(new_projects$survey_idx[i]); h$survey_title <- new_projects$title[i]
  h$survey_topic <- new_projects$topic[i]; h$n_respondents <- as.character(nrow(h)); h$puf_url <- new_projects$puf_url[i]
  h[names(old)]
})
print(new_projects |> count(file, name = "projects") |>
        mutate(n = map_int(file, ~ nrow(new_h[[.x]])),
               factor_cols_with_data = map_int(file, ~ sum(vapply(new_h[[.x]][fac_cols], function(z) any(!is.na(z)), logical(1))))))

# label check: codes whose label in the new file differs from the level the dictionary gives them. The
# stack ignores each file's own labels, so these are mislabelled in the output exactly as in the old rows
# (Q-numbered items are survey-specific and left out of the check)
fix_enc <- function(s) ifelse(is.na(s) | validUTF8(s), s, iconv(s, "latin1", "UTF-8"))
norm <- function(s) gsub("[^a-z0-9]", "", tolower(s))
lab_check <- map_dfr(names(new_raw), function(f) map_dfr(intersect(fac_cols, names(new_raw[[f]])), function(v) {
  lab <- attr(new_raw[[f]][[v]], "labels"); if (is.null(lab) || grepl("^Q[0-9]", v)) return(NULL)
  d <- dict[dict$var == v, ]; z <- wave_codes(new_raw[[f]][v])[[v]]
  tibble(file = f, var = v, code = d$code, level = d$level,
         own_label = clean_label(fix_enc(names(lab)[match(d$code, lab)])),
         n = vapply(d$code, function(k) sum(z == k, na.rm = TRUE), integer(1)))
})) |> filter(!is.na(own_label), n > 0, norm(own_label) != norm(level))
print(lab_check |> group_by(file, var) |>
        summarise(codes = n(), respondents = sum(n), e.g. = paste0(first(code), " '", substr(first(own_label), 1, 25),
                                                                   "' -> '", substr(first(level), 1, 25), "'"), .groups = "drop"), n = Inf)

x <- bind_rows(old, new_rows)
stopifnot(identical(names(x), names(old)),
          identical(vapply(x, function(z) class(z)[1], ""), vapply(old, function(z) class(z)[1], "")))
for (v in names(old)) stopifnot(identical(x[[v]][seq_len(nrow(old))], old[[v]]))   # old rows unchanged
for (v in fac_cols) stopifnot(identical(levels(x[[v]]), levels(old[[v]])))

# 6. metadata --------------------------------------------------------------------------------------------
vm <- attr(old, "variable_metadata")                # n_surveys: catalogued surveys whose file has the name
has <- map(new_raw, names)
vm$n_surveys <- vm$n_surveys + vapply(vm$variable, function(v) sum(map_lgl(new_projects$file, ~ v %in% has[[.x]])), integer(1))
new_cat <- new_projects |> transmute(title, project_url, topic, puf_url, survey_idx = as.integer(survey_idx))
wave_files <- bind_rows(wave_files,
                        new_projects |> transmute(survey_idx = as.character(survey_idx), puf_url, file,
                                                  same_file_as = NA_character_, rebuilt = "appended 2026-12-07"))
attr(x, "variable_metadata") <- vm
attr(x, "survey_catalog")    <- bind_rows(catalog, new_cat)
attr(x, "source")            <- attr(old, "source")
attr(x, "created")           <- Sys.time()
attr(x, "n_surveys")         <- n_distinct(x$survey_idx)
attr(x, "code_dictionary")   <- dict                # var, level, code: how raw codes map to the factor levels
attr(x, "wave_files")        <- wave_files          # survey_idx -> puf_url -> ap_norc file
attr(x, "build_note")        <- paste("Rows 1-", nrow(old), " are apnorc_microdata_2014_2025.rds unchanged; survey_idx ",
                                      min(new_projects$survey_idx), "-", max(new_projects$survey_idx),
                                      " appended by 'append waves 2025-2026.R' (", Sys.Date(), ").", sep = "")

# 7. save (GitHub limit: 100 MB). xz like the 2014-2025 file (gzip would be about 13 MB) --------------------
saveRDS(x, new_file, compress = "xz")
mb <- file.size(new_file) / 2^20
if (mb >= 100) stop(round(mb, 1), " MB with xz compression: too big for GitHub")
message(sprintf("wrote %s: %s rows (%s new), %d surveys, %.1f MB", basename(new_file), format(nrow(x), big.mark = ","),
                format(nrow(new_rows), big.mark = ","), attr(x, "n_surveys"), mb))
