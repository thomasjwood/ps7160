# NTIA Computer and Internet Use Supplements to the CPS (now the NTIA Internet Use Survey), 18 surveys, Nov 1994-Nov 2025
# Source: https://www.ntia.gov/page/download-ntia-internet-use-survey-datasets (the <mon><yy>-cps.rds files, technical documentation, ntia-analyze-table.csv)
# Labels: the Census API's variable dictionaries, https://api.census.gov/data/<year>/cps/internet/<mon>/variables.json (basic-month items: .../cps/basic/<mon>/, and the October files' school enrollment items: .../cps/school/oct/; Nov 1994's voting items: .../cps/voting/nov/)
#   Rscript "prepare ntia.R" <folder with NTIA's files> <folder with the json files> <output folder> [surveys, e.g. nov23,nov25]
#   ntia_<yyyy>_<mm>.rds   one row per person record: every basic CPS and supplement item, variable and value labels, names in upper case as in cps_voting
#   ntia_items_<survey>.csv  variable, label, codes; combined into ntia_items.csv by the last lines (run with "combine" as 4th argument)
#   ntia_check_<survey>.csv  items whose weighted total equals a figure in NTIA's published trend table; combined into ntia_check.csv
# Left out: the 2 x 161 (3 x 161 in some years) replicate weights, in NTIA's files. Codes are as released: -1 not in universe, -2 don't know, -3 refused, -9 no response.
# Weights are already in persons/households: HWHHWGT households (one row per household: PERRP reference person, HRHTYPE 1-8), PWSSWGT persons,
# PWPRMWGT the randomly chosen respondent (2015 on; items on what people do online), 
# July 2013: use PWSUPWGT (persons) and HWSUPWGT (households) instead, that supplement's own nonresponse weights. NTIA's universe is people 3 or older outside the armed forces.
# The 2025 supplement has no Census dictionary yet: labels come from 2023's, except the items that 2025 changed (NEW25), which come from the 2025 documentation.
suppressPackageStartupMessages({library(haven); library(data.table); library(jsonlite); library(stringr)})
a <- commandArgs(TRUE); src <- a[1]; api <- a[2]; out <- a[3]; dir.create(file.path(out, "codebooks"), FALSE, TRUE)
SV <- data.table(id = c("nov94","oct97","dec98","aug00","sep01","oct03","oct07","oct09","oct10","jul11","oct12","jul13","jul15","nov17","nov19","nov21","nov23","nov25"))
SV[, `:=`(mon = substr(id, 1, 3), yr = as.integer(substr(id, 4, 5)))][, yr := yr + ifelse(yr > 90, 1900L, 2000L)][, mm := match(mon, tolower(month.abb))]
if (length(a) > 3 && a[4] == "combine") {
  for (w in c("items", "check")) { f <- sprintf("%s/ntia_%s_%s.csv", out, w, SV$id); stopifnot(all(file.exists(f))); fwrite(rbindlist(lapply(f, fread, colClasses = "character")), sprintf("%s/ntia_%s.csv", out, w)); unlink(f) }
  quit(save = "no") }
if (length(a) > 3) SV <- SV[id %in% strsplit(a[4], ",")[[1]]]

yes <- c("Not in universe" = -1, "Yes" = 1, "No" = 2); why <- c("Can't afford it", "Not worth the cost", "Can use it elsewhere", "Not available in area", "No computing device, or device inadequate or broken",
  "Online privacy or cybersecurity concerns", "Personal safety concerns", "Household moved or is in the process of moving", "Don't need it or not interested", "Other")
NEW25 <- c(list(HEHOMTE1 = list("Access Internet at home: service through a cable or wire (cable, fiber, DSL)", yes), HEHOMTE2 = list("Access Internet at home: satellite", yes),
  HEHOMTE3 = list("Access Internet at home: other wireless service (not satellite)", yes), HEHOMTE4 = list("Access Internet at home: some other service", yes),
  HEPRINOH = list("Most important reason for no Internet use at home (2025 order of answers)", c("Not in universe" = -1, setNames(1:10, why)))),
  setNames(lapply(1:10, \(i) list(paste("No Internet use at home:", why[i]), yes)), paste0("HENOHM", 1:10)))
HAND <- c(PEAGE = "Age", PRTAGE = "Age", PWSUPWGT = "Supplement weight (persons)", HWSUPWGT = "Supplement weight (households)", QSTNUM = "Unique household identifier within the file", OCCURNUM = "Unique person identifier within the household",
  PEN2WHO = "Uses the Internet at home", ES17G = "Internet use outside the home, job-related tasks",        # from the technical documentation
  PESTYPE = "School enrollment-2-year or 4-year college or university", PXSTYPE = "School enrollment-allocation flag for PESTYPE")
ALIAS <- c(PEPUBLSH = "PEPUBLISH", PXPUBLSH = "PXPUBLISH", PESSCHOL = "PESCHOOL", PXSSCHOL = "PXSCHOOL")       # spelled differently in Census's dictionary
dict <- function(f) { if (!file.exists(f)) return(NULL); v <- tryCatch(fromJSON(f, simplifyVector = FALSE)$variables, error = \(e) NULL); if (is.null(v)) return(NULL); setNames(v, toupper(names(v))) }
lab_of <- function(e) { it <- e$values$item; if (is.null(it)) return(NULL); n <- suppressWarnings(as.numeric(names(it))); l <- str_squish(unlist(it)); k <- !is.na(n) & nzchar(l); n <- n[k]; l <- l[k]; o <- order(n); setNames(n[o], l[o]) }

for (i in seq_len(nrow(SV))) { s <- SV[i]; x <- as.data.frame(readRDS(file.path(src, paste0(s$id, "-cps.rds")))); names(x) <- toupper(names(x))
  x <- x[!grepl("^(PEWGT|HHWGT|REWGT|[A-Z]*REPWGT|[A-Z]*REPWT)\\d+$", names(x))]
  j <- \(kind, y, m) dict(sprintf("%s/%s-%d-%s.json", api, kind, y, m)); D <- c(j("internet", s$yr, s$mon), j("basic", s$yr, s$mon), if (s$mon == "oct") j("school", s$yr, "oct"), if (s$yr == 1994) j("voting", 1994, "nov"), if (s$yr %in% c(2021, 2025)) j("internet", 2023, "nov"))      # 2021's dictionary leaves out the allocation flags
  D <- D[!duplicated(names(D))]; items <- list(); nolab <- character(); odd <- character()
  for (k in names(x)) { v <- x[[k]]; e <- D[[k]]; if (is.null(e) && k %in% names(ALIAS)) e <- D[[ALIAS[[k]]]]
    lb <- if (is.null(e)) NULL else str_squish(e$label); l <- if (is.null(e) || is.character(v)) NULL else lab_of(e)
    if (s$yr == 2025 && k %in% names(NEW25)) { lb <- NEW25[[k]][[1]]; l <- NEW25[[k]][[2]] }
    if (k == "HENOHM5" && s$yr < 2025 && identical(lb, D[["HENOHM6"]]$label)) lb <- "No Internet at home - not available in area"   # Census's dictionary repeats item 6's label here; order from the documentation
    if (is.numeric(v) && length(l)) { u <- unique(v[!is.na(v)]); m <- setdiff(u[u > 0], l); if (length(m) && is.null(e$values$range) && length(l) > 3 && length(m) < length(u) / 2) odd <- c(odd, paste0(k, ":", paste(head(sort(m), 5), collapse = "/"))); v <- labelled(as.numeric(v), l) }
    if (is.null(lb) && k %in% names(HAND)) lb <- HAND[[k]]
    if (is.null(lb)) nolab <- c(nolab, k) else attr(v, "label") <- lb
    x[[k]] <- v
    items[[k]] <- data.table(survey = sprintf("%d-%02d", s$yr, s$mm), variable = k, label = if (is.null(lb)) "" else lb, codes = if (length(l) > 60) sprintf("%d codes, see value labels", length(l)) else paste(l, "=", names(l), collapse = "; ")) }
  if (s$yr == 2025) stopifnot(all(names(NEW25) %in% names(x)))
  o <- sprintf("%s/ntia_%d_%02d.rds", out, s$yr, s$mm); x <- tibble::as_tibble(x); saveRDS(x, o, compress = "gzip"); fwrite(rbindlist(items), sprintf("%s/ntia_items_%s.csv", out, s$id))
  # check: weighted totals against NTIA's published table
  T <- fread(file.path(src, "ntia-analyze-table.csv"), select = c("dataset", "variable", "description", "universe", "usCount")); T <- T[dataset == paste(str_to_title(s$mon), s$yr)]
  # households: reference person, not group quarters
  age <- as.numeric(x[[intersect(c("PRTAGE", "PEAGE"), names(x))[1]]]); num <- \(k) { z <- as.numeric(x[[k]]); z[is.na(z)] <- 0; z }
  ref <- (if (s$yr >= 2020) x$PERRP %in% 40:41 else x$PERRP %in% 1:2) & x$HRHTYPE %in% 1:8; civ <- x$PRPERTYP %in% 1:2 & age >= 3; W <- if (s$id == "jul13") c("PWSUPWGT", "HWSUPWGT") else c("PWSSWGT", "HWHHWGT"); ps <- num(W[1]) * (civ & num(W[1]) > 0); hh <- num(W[2]) * (ref & num(W[2]) > 0)
  tot <- c(isHouseholder = sum(hh), isPerson = sum(ps), isAdult = sum(ps[age >= 15])); pub <- T[match(names(tot), variable), usCount]
  B <- rbindlist(lapply(names(x), \(k) { if (!grepl("^(H[EUR]|P[EUR])", k) || is.character(x[[k]])) return(NULL); z <- as.numeric(x[[k]]) %in% 1; if (!any(z)) return(NULL)
    data.table(variable = k, house = sum(hh[z]), person = sum(ps[z]), adult = sum(ps[z & age >= 15])) }))
  hit <- rbindlist(lapply(seq_len(nrow(T)), \(r) { t <- T[r]; if (!t$universe %in% c("isHouseholder", "isPerson", "isAdult")) return(NULL); w <- c(isHouseholder = "house", isPerson = "person", isAdult = "adult")[[t$universe]]
    h <- B[abs(B[[w]] - t$usCount) < 2]; if (!nrow(h)) return(NULL); data.table(survey = sprintf("%d-%02d", s$yr, s$mm), variable = h$variable, label = vapply(h$variable, \(k) paste0("", attr(x[[k]], "label")), ""), ntia_variable = t$variable, ntia_description = t$description, universe = t$universe, count = t$usCount) }))
  hit <- rbind(data.table(survey = sprintf("%d-%02d", s$yr, s$mm), variable = "(universe)", label = "", ntia_variable = names(tot), ntia_description = "computed total", universe = "", count = round(tot)), hit); fwrite(hit, sprintf("%s/ntia_check_%s.csv", out, s$id))
  cat(sprintf("%s rows %d cols %d %.1f MB | household, person, adult totals minus NTIA's: %s | items equal to a published total: %d | no label: %s | unlisted codes: %s\n", s$id, nrow(x), ncol(x), file.size(o) / 1e6, paste(round(tot - pub), collapse = " "), nrow(hit) - 3, paste(nolab, collapse = " "), paste(odd, collapse = " ")))
  rm(x); invisible(gc()) }
