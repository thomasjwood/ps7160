# Yale Youth Poll: Fall 2024, Spring 2025, Fall 2025, Spring 2026. Registered voters nationwide with an oversample of young voters
# Source: Yale Dataverse, doi:10.60600/YU/GGSZBD (Fall 2024), NB31JO (Spring 2025), DUHYAX (Fall 2025), WXIIS6 (Spring 2026). CC0.
#   Rscript "prepare yale youth poll.R" <folder with the four zips> <output folder>
#   yyp_<year>_<season>.rds   one row per respondent, labelled: variable label = question wording, value labels = answers
#   yyp_items.csv             poll, variable, wording, answer codes, n answering
# LEFT OUT ON PURPOSE: Yale's release has IP addresses, latitude/longitude, Qualtrics response IDs and Prolific worker, study and session IDs
# (Spring 2025 has all of them). Also left out: the end-of-survey comments, times of day, people who did not consent, and answer display order
# except where it is needed for analysis: the _do_ columns of the maxdiff questions (nonmissing = that item was shown) and the _split_ columns (version asked).
# Spring 2025 does not say which statements or items its maxdiff questions showed; the other three polls do.
# `respondent` is a row number. `repeat_participant` marks later interviews by a Prolific ID already in the file (Fall 2024, Spring 2025).
# Weights: only Fall 2025 comes with one. The others are rebuilt here from Yale's own weighting notebooks, step by step, and checked against
# the figures those notebooks print. weight: all registered voters. weight_u30: people under 30, Fall 2024 and Spring 2025, Yale's separate weighting.
# In Fall 2025 and Spring 2026 Yale's youth results are the under-35s with the ordinary weight. NA = not a registered voter, not in Yale's results.
# Names: Yale's, in lower case with underscores; names that start with a year get an x in front (x2024_recalled_vote).
suppressPackageStartupMessages({library(haven); library(data.table); library(readxl); library(stringr)})
a <- commandArgs(TRUE); src <- a[1]; out <- a[2]; dir.create(file.path(out, "codebooks"), FALSE, TRUE)
get <- function(id) { t <- file.path(tempdir(), id); unzip(file.path(src, sprintf("doi-10.60600-yu-%s.zip", id)), exdir = t); t }
rd <- function(f) fread(f, colClasses = "character", na.strings = c("", "NA", "nan"), encoding = "UTF-8")
sq <- \(s) { s <- str_replace_all(s, c("\u00a0" = " ", "<[^<>]{1,200}>" = " ", "&nbsp;" = " ", "&amp;" = "&")); str_squish(str_replace_all(s, "\\$\\{e://Field/([A-Za-z0-9_]+)\\}", "[text in \\1]")) }
nm <- function(x) { x <- tolower(str_replace_all(sq(x), "[^A-Za-z0-9]+", "_")); x <- str_remove(x, "_$"); str_replace(str_replace(x, "^a(?=20\\d\\d_)", ""), "^(?=\\d)", "x") }
num <- \(v) suppressWarnings(as.numeric(v))
hold <- function(ok, what) { cat(if (all(ok)) "  PASS " else "  FAIL ", what, "\n", sep = ""); if (!all(ok)) quit(status = 1) }

# Yale's 2024-25 raking: every category of a variable at once, 50 rounds, then clip at .3 and 1/.3 of the mean
rake1 <- function(d, targets, start) { w <- rep(1, nrow(d)); for (s in start) w[d$race %in% s[[1]] & d$pid %in% s[[2]]] <- s[[3]]
  for (i in 1:50) { big <- 0; for (v in names(targets)) { k <- d[[v]]; p <- tapply(w, k, sum) / sum(tapply(w, k, sum)); t <- targets[[v]]; f <- setNames(rep(1, length(p)), names(p)); j <- intersect(names(t), names(p)); f[j] <- ifelse(p[j] == 0, 1, t[j] / p[j])
    n <- w * unname(f[k]); big <- max(big, abs(n - w)); w <- n }; if (big < 1e-2) break }
  m <- mean(w); w <- pmin(pmax(w, .3 * m), m / .3); w * length(w) / sum(w) }
# Yale's 2025-26 raking: one category after another, 50 rounds, then adjustments by age and party
rake2 <- function(d, targets, w = rep(1, nrow(d))) { for (i in 1:50) { big <- 0; for (v in names(targets)) for (k in names(targets[[v]])) { m <- d[[v]] %in% k; p <- sum(w[m]) / sum(w); if (p > 0) { w[m] <- w[m] * targets[[v]][[k]] / p; big <- max(big, abs(p - targets[[v]][[k]])) } }; if (big < 1e-6) break }; w * length(w) / sum(w) }
tune <- function(w, age, party, vote) { f <- rep(1, length(w)); A <- list(list(1:2, .90, 1.10), list(3, 1.05, .95), list(4, 1.15, .85), list(5, .90, 1.10), list(6, 1.05, .95))
  for (r in A) { m <- age %in% r[[1]]; f[m & party %in% "Democrat"] <- r[[2]]; f[m & party %in% "Republican"] <- r[[3]] }; f <- f * ifelse(vote %in% "Other", .75, 1) * ifelse(party %in% "Other", .5, 1); w * f }
T <- \(...) { x <- c(...); setNames(as.list(x), seq_along(x)) }
bin <- \(age) as.character(cut(age, c(18, 22, 29, 34, 44, 64, Inf), 1:6, right = TRUE, include.lowest = TRUE))

items <- list()
finish <- function(d, poll, text, labs, weights, first, keep_text = character()) {       # d: data.table of character columns; text: name -> wording; labs: name -> c(label = code)
  for (k in names(d)) { v <- d[[k]]; l <- labs[[k]]; n <- num(v); tx <- if (k %in% names(text)) sq(text[[k]]) else NULL
    if (!is.null(l) && any(is.na(n) & !is.na(v))) l <- NULL; if (!is.null(l) || (!all(is.na(v)) && !any(is.na(n) & !is.na(v)) && !k %in% keep_text)) v <- n
    if (!is.null(l)) { l <- l[order(l)]; names(l) <- sq(names(l)); odd <- setdiff(na.omit(v), l); if (length(odd)) cat("   ", poll, k, "codes without a label:", head(odd, 8), "\n"); v <- labelled(v, l) }
    if (!is.null(tx) && !is.na(tx) && nzchar(tx)) attr(v, "label") <- tx else cat("   ", poll, "no wording:", k, "\n"); set(d, j = k, value = v) }
  x <- tibble::as_tibble(c(first, d, weights)); for (k in names(own)) if (k %in% names(x)) attr(x[[k]], "label") <- own[[k]]
  f <- file.path(out, sprintf("yyp_%s.rds", poll)); saveRDS(x, f, compress = "gzip")
  items[[poll]] <<- rbindlist(lapply(names(x), \(k) data.table(poll = poll, variable = k, wording = paste0("", attr(x[[k]], "label")), answers = { l <- attr(x[[k]], "labels"); if (is.null(l)) "" else paste(l, "=", names(l), collapse = "; ") }, n = sum(!is.na(x[[k]])))))
  cat(poll, "rows", nrow(x), "columns", ncol(x), "weighted", sum(!is.na(x$weight)), round(file.size(f) / 1e6, 2), "MB\n"); x }
W30 <- "Yale's weight for people under 30 (rebuilt from Yale's notebook)"; WALL <- "Weight, registered voters (rebuilt from Yale's notebook)"; own <- list(respondent = "Row number in Yale's file", repeat_participant = "Prolific ID appears earlier in the file", weight = WALL, weight_u30 = W30)

## Fall 2024 ------------------------------------------------------------------------------------------------------------------
p <- get("ggszbd"); d <- rd(file.path(p, "data_yyp_F24.csv")); q <- rd(file.path(p, "qualtrics_id_mappings_to_columns_F24.csv"))[1]; text <- setNames(as.list(unlist(q)), nm(names(q)))
names(text) <- str_replace(names(text), "gerrymandering_def_$", "gerrymandering_def"); miss <- setdiff(names(d), names(text)); 
alias <- c(threat_max_diff_1 = "threat_maxdiff_1", threat_max_diff_2 = "threat_maxdiff_2", reform_max_diff_1 = "reform_maxdiff_1", reform_max_diff_2 = "reform_maxdiff_2", q_straightlining_count = "q_straightliningcount", q_straightlining_percentage = "q_straightliningpercentage", q_straightlining_questions = "q_straightliningquestions", recorded_date = "recordeddate")
for (k in names(alias)) text[[k]] <- text[[alias[[k]]]]
S5 <- c("Strongly agree", "Agree", "Neither agree nor disagree", "Disagree", "Strongly disagree"); FAV <- c("Strongly favorable", "Somewhat favorable", "Somewhat unfavorable", "Strongly unfavorable", "Haven't heard of them or don't have an opinion")
IDE <- c("Very conservative" = 1, "Somewhat conservative" = 2, "Moderate" = 3, "Somewhat liberal" = 4, "Very liberal" = 5, "Not sure" = 7); SUP <- c("Strongly support", "Somewhat support", "Somewhat oppose", "Strongly oppose", "Not sure")
PTY <- c("The Democratic Party", "The Republican Party", "Both parties equally", "Neither party", "Not sure"); CTL <- c("The Democratic Party", "The Republican Party", "Neither party", "Don't know"); CAND <- c("Democrat Kamala Harris", "Republican Donald Trump", "Green Party candidate Jill Stein", "Libertarian candidate Chase Oliver", "Independent candidate Cornel West")
n1 <- \(x) setNames(seq_along(x), x); L <- list(finished = c("Did not finish" = 0, "Finished" = 1), consent_age = n1(c("Yes", "No")), age = n1(c("18-21", "22-29", "30-44", "45-64", "65+")), gender = n1(c("Man", "Woman", "Other")),
  rv_screen = c("Yes, I am registered to vote" = 1, "No, I am not registered to vote" = 4, "Not sure" = 5), race = n1(c("White", "Black", "Hispanic", "Asian", "Other")),
  education = n1(c("Some high school or less", "High school diploma or GED", "Some college, but no degree", "Associates or technical degree", "Bachelor's degree", "Graduate or professional degree", "Prefer not to say")),
  income = n1(c("Less than $25,000", "$25,000-$49,999", "$50,000-$74,999", "$75,000-$99,999", "$100,000-$149,999", "$150,000 or more", "Prefer not to say")),
  party_id = n1(c("The Democratic Party", "The Republican Party", "Independent (also known as no party affiliation in some states)")), pid_lean = n1(c("The Democratic Party", "The Republican Party", "Neither")),
  x2020_vote = n1(c("Joe Biden", "Donald Trump", "Other", "Did not vote", "Was not old enough to vote")), x2024_horserace = c(n1(CAND), "Not sure" = 6, "Someone else" = 7, "Would not vote" = 8), x2024_horserace_push = c(n1(CAND), "Someone else" = 6),
  senate_control = n1(CTL), house_control = n1(CTL), scotus_control = n1(CTL),
  scotus_appointments = n1(c("Presidents nominate judges, who must then be confirmed by a simple majority vote in the Senate before taking office", "Presidents appoint judges, with no input from the Senate or House", "The House and Senate vote to appoint judges by a two-thirds supermajority, with no input from the president", "Don't know")),
  scotus_bias = n1(c("Rules on legal merits without concern for party politics", "Rules to advantage one party or ideological group", "Don't know")),
  money_vs_ideology = n1(c("Activist groups pushing extreme ideological agendas", "Wealthy donors influencing policies for their benefit", "Neither of these", "Don't know")), npv = n1(c("Switch to national popular vote", "Continue with the Electoral College", "Don't know")))
nb <- paste(unlist(lapply(fromJSON <- jsonlite::fromJSON(file.path(p, "weighting_pipeline_F24.ipynb"), simplifyVector = FALSE)$cells, \(z) paste(unlist(z$source), collapse = ""))), collapse = "\n")       # long knowledge answers: from Yale's notebook
for (k in c("gerrymandering_def", "ec_mechanics", "amendment_mechanics", "filibuster")) { b <- str_match(nb, sprintf("(?s)%s_mapping = \\{(.*?)\\n\\}", str_remove(k, "_def")))[1, 2]; m <- str_match_all(b, "(\\d+): (?:'(.*?)'|\"(.*?)\")(?:,|\\n|$)")[[1]]; L[[k]] <- setNames(as.numeric(m[, 2]), ifelse(is.na(m[, 3]), m[, 4], m[, 3])); stopifnot(length(L[[k]]) == 4) }
for (k in names(d)) { r <- if (grepl("^need_for", k)) n1(S5) else if (grepl("^favorab", k)) n1(FAV) else if (grepl("^ideology", k)) IDE else if (grepl("^(social|econ|foreign)_support", k)) n1(SUP) else if (grepl("party_suppor", k)) n1(PTY) else if (grepl("max_diff", k)) n1(c("First statement shown", "Second statement shown")); if (!is.null(r)) L[[k]] <- r }
for (i in 1:2) for (w in c("threat", "reform")) { text[[paste0(w, "_statement", 2 * i - 1)]] <- sprintf("First statement shown in %s_max_diff_%d", w, i); text[[paste0(w, "_statement", 2 * i)]] <- sprintf("Second statement shown in %s_max_diff_%d", w, i) }
rv <- which(d$rv_screen == "1"); g <- d[rv, .(age, race, education, gender, pid = fifelse(party_id %in% "3", fcoalesce(as.character(num(pid_lean) + 2), "5"), party_id))]; for (k in names(g)) set(g, which(is.na(g[[k]])), k, "nan")
# Yale weighted 5,129 people and the public file has 5,128: the shares printed in the notebook show the missing one is a White Democratic woman, 65+, with a graduate degree.
# They are put back for the raking and then dropped, which gives Yale's figures to 12 digits
w <- rake1(rbind(g, list("5", "1", "6", "2", "1")), list(age = c(`1` = .06, `2` = .07, `3` = .23, `4` = .4, `5` = .24), race = c(`1` = .64, `2` = .13, `3` = .15, `4` = .04, `5` = .04), education = c(`1` = .12, `2` = .145, `3` = .225, `4` = .16, `5` = .225, `6` = .125, `7` = 0), gender = c(`1` = .47, `2` = .52, `3` = .01), pid = c(`1` = .34, `2` = .41, `3` = .1025, `4` = .1, `5` = .0225)),
  list(list("2", "1", 1.8), list("2", "2", .2), list("3", "1", .5), list("3", "2", 1.5)))
hold(abs(var(w) - 0.9766807500195618) < 1e-9, "Fall 2024 weights: variance equals the notebook's .97668"); v20 <- tapply(w, c(d$x2020_vote[rv], "1"), sum) / sum(w); w <- head(w, -1); hold(abs(v20 - c(0.44010897866461735, 0.39430441144222333, 0.02399833588768442, 0.10802720561912145, 0.033561068386353234)) < 1e-9, "Fall 2024 weighted 2020 vote equals the notebook's")
u <- which(g$age %in% c("1", "2")); YT <- list(age = c(`1` = .06, `2` = .08), race = c(`1` = .62, `2` = .12, `3` = .17, `4` = .05, `5` = .04), gender = c(`1` = .47, `2` = .52, `3` = .01), pid = c(`1` = .44, `2` = .31, `3` = .13, `4` = .1, `5` = .02)); YS <- list(list("2", "1", 1.7), list("2", "2", .3), list("3", "1", .6), list("3", "2", 1.4))
wu <- rake1(g[u], YT, YS); hold(abs(var(wu) - 0.6847401486652052) < 1e-9, "Fall 2024 under-30 weights: variance equals the notebook's .68474")
Wt <- data.frame(weight = replace(rep(NA_real_, nrow(d)), rv, w), weight_u30 = replace(rep(NA_real_, nrow(d)), rv[u], wu))
first <- data.frame(respondent = seq_len(nrow(d)), repeat_participant = !is.na(d$prolific_pid) & duplicated(d$prolific_pid))
d[, c("response_id", "location_latitude", "location_longitude", "prolific_pid", "study_id", "session_id", "distribution_channel", "user_language", "consent") := NULL]
f24 <- finish(d, "2024_fall", text, L, Wt, first); invisible(file.copy(file.path(p, c("codebook_yyp_F24.pdf", "YYP_instrument_F24.docx")), file.path(out, "codebooks", c("yyp_2024_fall_codebook.pdf", "yyp_2024_fall_questionnaire.docx")), overwrite = TRUE))

pairs <- function(V, B, skip = character()) { r <- list(); for (k in setdiff(names(V), skip)) { v <- num(V[[k]]); b <- B[[k]]; ok <- !is.na(v) & !is.na(b); if (!any(ok) || any(is.na(v) & !is.na(V[[k]])) || all(V[[k]][ok] == b[ok])) next       # code -> answer, from Yale's numeric and labelled files
    u <- unique(data.table(v = v[ok], b = sq(b[ok]))); if (anyDuplicated(u$v)) { cat("   more than one answer for a code:", k, "\n"); u <- unique(u, by = "v") }; r[[k]] <- setNames(u$v, u$b) }; r }

## Spring 2025 ----------------------------------------------------------------------------------------------------------------
p <- get("nb31jo"); d <- rd(file.path(p, "yyp2025_official_values.csv")); b <- rd(file.path(p, "yyp2025_official_labels.csv")); hold(identical(names(d), names(b)) && identical(d$ResponseId, b$ResponseId), "Spring 2025: numeric and labelled files line up")
text <- setNames(as.list(unlist(d[1])), nm(names(d))); d <- d[-(1:2)]; b <- b[-(1:2)]; vote <- b[["2024 vote"]]; setnames(d, nm(names(d))); setnames(b, nm(names(b))); stopifnot(!anyDuplicated(names(d)))
# Yale's notebook lost the last rows of the file: pandas read that block as numbers, so the filter RV_Screen == "1" (text) skipped 131 registered voters,
# 120 of whom had not finished. Their weight is NA here, as in Yale's results: 4,052 people are weighted
rv <- which(d$rv_screen == "1" & seq_len(nrow(d)) <= 4094); g <- d[rv, .(age, race, education, gender, pid = fifelse(party_id %in% "3", fcoalesce(as.character(num(pid_lean) + 2), "5"), party_id))]; for (k in names(g)) set(g, which(is.na(g[[k]])), k, "nan")
w <- rake1(g, list(age = c(`1` = .07, `2` = .05, `3` = .23, `4` = .39, `5` = .26), race = c(`1` = .50, `2` = .18, `3` = .24, `4` = .04, `5` = .04), education = c(`1` = .35, `2` = .105, `3` = .185, `4` = .11, `5` = .175, `6` = .175, `7` = 0), gender = c(`1` = .5, `2` = .49, `3` = .01), pid = c(`1` = .18, `2` = .27, `3` = .15, `4` = .15, `5` = .15)),
  list(list("2", "1", 1.8), list("2", "2", .2), list("3", "1", .5), list("3", "2", 1.5)))
cat("   Spring 2025 n", length(w), "variance", var(w), "notebook 1.4801779\n"); print(tapply(w, vote[rv], sum) / sum(tapply(w, vote[rv], sum)))
hold(abs(var(w) - 1.4801779103129216) < 1e-9, "Spring 2025 weights: variance equals the notebook's 1.48018")
u <- which(g$age %in% c("1", "2")); wu <- rake1(g[u], YT, YS)
Wt <- data.frame(weight = replace(rep(NA_real_, nrow(d)), rv, w), weight_u30 = replace(rep(NA_real_, nrow(d)), rv[u], wu))
first <- data.frame(respondent = seq_len(nrow(d)), repeat_participant = !is.na(d$prolific_pid) & duplicated(d$prolific_pid))
L <- pairs(d, b, c("status", "progress", "duration_in_seconds", "finished")); L$finished <- c("Did not finish" = 0, "Finished" = 1); d[, recorded_date := substr(recordeddate, 1, 10)]; text$recorded_date <- "Recorded date"
yes <- d$consent %in% "2"; d[, grep("^(startdate|enddate|recordeddate|status|ipaddress|progress|responseid|recipient.*|externalreference|location.*|distributionchannel|userlanguage|consent|comments|prolific_pid|study_id|session_id)$", names(d), value = TRUE) := NULL]
cat("   Spring 2025 no consent or test rows dropped:", sum(!yes), "with weight:", sum(!is.na(Wt$weight[!yes])), "\n"); s25 <- finish(d[yes], "2025_spring", text, L, Wt[yes, ], first[yes, ])

cb <- function(f) { x <- as.data.table(suppressMessages(read_excel(f, "Codebook", col_types = "text"))); names(x) <- tolower(names(x)); x[, v := variable[!is.na(variable)][cumsum(!is.na(variable))]]; x[, v := nm(v)]
  list(text = lapply(split(x$description, x$v), \(z) z[1]), labs = Filter(length, lapply(split(x, x$v), \(z) { z <- z[!is.na(num(response)) & !is.na(label)]; if (nrow(z)) setNames(num(z$response), z$label) else NULL }))) }
drop_order <- \(n) grepl("_a?do_\\d+$", n) & (!grepl("maxdiff|_md\\d", n) | grepl("obbba", n))

## Fall 2025 ------------------------------------------------------------------------------------------------------------------
p <- get("duhyax"); d <- rd(file.path(p, "verasightfall2025_adjustedvalues_maxdiff.csv")); b <- rd(file.path(p, "verasightfall2025_labels_maxdiff.csv")); r <- rd(file.path(p, "verasightfall2025_adjustedvalues.csv")); wf <- fread(file.path(p, "yypfall25dat_withweights.csv"), select = c("case_id", "weight"))
hold(identical(d$case_id, b$case_id) && identical(d$case_id, r$case_id), "Fall 2025: files line up"); k <- setdiff(names(r), names(d)); cat("   only in the shorter file:", k, "| differing columns:", names(r)[vapply(names(r), \(z) z %in% names(d) && !identical(d[[z]], r[[z]]), NA)], "\n"); C <- cb(file.path(p, "2025-138a_codebook.xlsx"))
setnames(d, nm(names(d))); b <- b[, intersect(names(b), names(b)), with = FALSE]; setnames(b, nm(names(b))); L <- pairs(d, b, c("v1", "age", grep("_do_", names(d), value = TRUE)))
g <- data.table(age = bin(num(d$age)), ces_race = d$ces_race, education = d$education, gender = d$gender, anes_party_id = d$anes_party_id); w25 <- tune(rake2(g, list(age = T(.051, .085, .068, .152, .333, .299), ces_race = T(.72, .11, .10, .04, .03), education = T(.06, .11, .22, .16, .24, .19), gender = T(.47, .52, .01), anes_party_id = T(.345, .315, .15, .13, .06))), num(g$age), b$anes_party_id, b$x2024_recalled_vote)
w0 <- wf$weight[match(d$case_id, wf$case_id)]; ag <- bin(num(d$age)); cat("   published weighted N by age 157 261 212 438 1091 1000 | rebuilt:", round(tapply(w25, ag, sum), 1), "| supplied weight:", round(tapply(w0, ag, sum, na.rm = TRUE), 1), "| correlation", cor(w0, w25, use = "c"), "\n")
hold(round(tapply(w25, ag, sum)) == c(157, 261, 212, 438, 1091, 1000), "Fall 2025: weighted N by age equals Yale's published crosstabs"); hold(cor(w0, w25, use = "c") > .999999, "Fall 2025: Yale's supplied weight is the crosstab weight, rescaled")
first <- data.frame(respondent = seq_len(nrow(d))); Wt <- data.frame(weight = w0); own$weight <- "Weight, registered voters (Yale's own; missing for two people)"
bad <- 0; for (k in c("who_defines_a", "who_defines_b", "who_defines_c", "zionism_def")) { m <- tstrsplit(d[[k]], ",", fixed = TRUE); stopifnot(length(m) == 7)          # tick all that apply: one 0/1 column per answer
  tx <- sq(fcoalesce(b[[k]], "")); for (i in 1:7) { j <- paste0(k, "_", i); v <- num(m[[i]]); one <- names(C$labs[[j]]); L[[j]] <- c("Not selected" = 0, setNames(1, one)); set(d, j = j, value = as.character(v)); bad <- bad + sum((v %in% 1) != str_detect(tx, fixed(sq(one)))) }; d[, (k) := NULL] }
hold(bad == 0, "Fall 2025: tick-all answers agree with Yale's text version in every row"); L$zionism_def_8 <- c("Not selected" = 0, C$labs$zionism_def_8); names(L$ces_race)[L$ces_race == 6] <- "Middle Eastern (counted as Asian in Yale's crosstabs)"
C$text$ces_race <- "Race, one category (Yale's recode of the tick-all race question)"
d[, interview_date := substr(start_date, 1, 10)]; C$text$interview_date <- "Interview date"; d <- d[, setdiff(names(d)[!drop_order(names(d))], c("v1", "", "unnamed_0", "x", "case_id", "start_date", "end_date", "over_18", "consent_q")), with = FALSE]; setcolorder(d, setdiff(names(d), grep("^(who_defines|zionism)", names(d), value = TRUE)))
C$text$sample_type <- "Sample"; f25 <- finish(d, "2025_fall", C$text, L, Wt, first); invisible(file.copy(file.path(p, c("2025-138a_codebook.xlsx", "YYP F25 all ages crosstabs.pdf", "YYP F25 youth only crosstabs.pdf")), file.path(out, "codebooks", c("yyp_2025_fall_codebook.xlsx", "yyp_2025_fall_crosstabs_all.pdf", "yyp_2025_fall_crosstabs_under35.pdf")), overwrite = TRUE))

## Spring 2026 ----------------------------------------------------------------------------------------------------------------
p <- get("wxiis6"); d <- rd(file.path(p, "2025-138b_client.csv")); C <- cb(file.path(p, "2025-138b_codebook.xlsx")); setnames(d, nm(names(d))); one <- \(i) d[[paste0("ces_race_", i)]] %in% "1"
race <- rep(NA_character_, nrow(d)); for (i in rev(c(2, 4, 5, 3, 1, 6, 7, 8))) race[one(i)] <- i; race[race %in% "6"] <- "4"; hold(identical(as.integer(table(race)), c(2212L, 433L, 424L, 221L, 49L, 55L, 33L)), "Spring 2026: race counts equal the notebook's")
pid <- d$anes_party_id; j <- pid %in% c("3", "4") & d$pid_leaners %in% c("1", "2"); pid[j] <- d$pid_leaners[j]; pl <- c("Republican", "Democrat", "Independent", "Other")[num(pid)]; ag <- bin(num(d$age)); s <- function(v) if (anyNA(v)) rep("skip", length(v)) else v
g <- data.table(ces_race = race, education = s(d$education), anes_party_id = pid, age_gender = paste0(ag, "_", c("Male", "Female", "Other")[num(d$gender)])); w <- rep(1, nrow(d)); for (z in list(list("2", "1", .2), list("2", "2", 1.8), list("3", "1", 1.5), list("3", "2", .5))) { m <- race %in% z[[1]] & pid %in% z[[2]]; w[m] <- w[m] * z[[3]] }
w <- rake2(g, list(ces_race = list(`1` = .703, `2` = .121, `3` = .093, `4` = .036, `5` = .007, `7` = .030), education = T(.089, .279, .149, .105, .235, .143), anes_party_id = T(.48, .45, .05, .02),
  age_gender = list(`1_Male` = .02234, `1_Female` = .017012, `2_Male` = .037895, `2_Female` = .038445, `3_Male` = .020044, `3_Female` = .020184, `4_Male` = .096043, `4_Female` = .101207, `5_Male` = .164943, `5_Female` = .168198, `6_Male` = .143542, `6_Female` = .159548)), w)
w <- tune(w, num(ag), pl, c("Harris", "Trump", "Other")[num(d$x2024_recalled_vote)]); cap <- 5 * mean(w); big <- sum(w > cap); w <- pmin(w, cap); w <- w * length(w) / sum(w); cat("   Spring 2026 capped", big, "above", round(cap, 2), "min", round(min(w), 2), "max", round(max(w), 2), "| notebook: 26 above 4.91, .02, 5.20 | education missing", sum(is.na(d$education)), "\n")
hold(c(big == 26, round(cap, 2) == 4.91, round(min(w), 2) == .02, round(max(w), 2) == 5.2), "Spring 2026 weights: trimming, minimum and maximum equal the notebook's")
L <- C$labs; for (k in names(L)) if (k %in% names(d) && length(L[[k]]) == 1 && L[[k]] == 1 && all(na.omit(d[[k]]) %in% c("0", "1"))) L[[k]] <- c("Not selected" = 0, L[[k]])
first <- data.frame(respondent = seq_len(nrow(d))); own$weight <- WALL; Wt <- list(ces_race = labelled(num(race), c("White" = 1, "Black or African-American" = 2, "Hispanic or Latino" = 3, "Asian or Asian-American (includes Middle Eastern)" = 4, "Native American" = 5, "Two or more races" = 7, "Other" = 8)), weight = w); own$ces_race <- "Race, one category (Yale's recode of ces_race_1-8, used in the weights)"
d[, interview_date := substr(start_date, 1, 10)]; C$text$interview_date <- "Interview date"; C$text$sample_type <- "Sample"; d <- d[, setdiff(names(d)[!drop_order(names(d))], c("case_id", "start_date", "end_date", "over_18", "consent_q")), with = FALSE]
s26 <- finish(d, "2026_spring", C$text, L, Wt, first); invisible(file.copy(file.path(p, "2025-138b_codebook.xlsx"), file.path(out, "codebooks", "yyp_2026_spring_codebook.xlsx"), overwrite = TRUE))
fwrite(rbindlist(items), file.path(out, "yyp_items.csv"))
