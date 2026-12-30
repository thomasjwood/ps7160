# Financial Accounts of the United States (Federal Reserve Board, Z.1): every household series, stacked long.
# One row per series per period, 1945-2026:Q3, with the series' metadata on the row. Release of December 10, 2026. Public domain.
#   https://www.federalreserve.gov/releases/z1/
#
#   z1_household_long.rds       the data
#   z1_household_codebook.csv   one row per series: the same metadata plus Fed codes, dates covered and guide link
#
# What counts as a household series
# * every series the Fed files under "Households and nonprofit organizations" (code 15) or "Households" (19)
# * any other line printed in the Fed's household tables (S1M.*, S14.b), such as the nonprofit lines and the
#   mutual fund and pension holdings behind "directly and indirectly held" equities
# * the two household financial soundness indicators
# Not here: nonprofit-only series outside those tables, the personal-sector table (S1P) and all other sectors.
#
# Reading it
# * The Fed's main sector is households PLUS nonprofits; `who` says which one a series covers. The balance sheet of households
#   alone starts in 1987. The Fed's household and nonprofit lines do not add exactly to the combined ones (2025 net worth: 183.7 against 182.5 trillion).
# * freq: the same series comes quarterly and annual. Filter to one, or every number counts twice.
#   Quarterly series have only fourth quarters before 1952.
# * measure: levels are end-of-period. "flow, annual rate" (FA) is already annualized, so never sum its quarters;
#   "flow" (FU) sums to the year.
# * value is in the units given by `unit`: millions of current dollars, or percent. Not adjusted for inflation or population.
suppressPackageStartupMessages({library(data.table); library(xml2)})
work <- Sys.getenv("Z1_WORK", file.path(dirname(tempdir()), "z1_work"))
out  <- Sys.getenv("Z1_OUT", "C:/Users/thoma/Documents/GitHub/ps7160/fedres_z1")
w <- function(...) file.path(work, ...)
for (d in c("dl", "csv", "tab", "guide2")) dir.create(w(d), showWarnings = FALSE, recursive = TRUE)
base <- "https://www.federalreserve.gov/releases/z1/"
options(timeout = 600)

# ---- 1. the whole release, and the dictionaries of its published tables ----
get <- function(url, f, to) {
  if (!file.exists(w("dl", f))) download.file(paste0(base, url, f), w("dl", f), mode = "wb", quiet = TRUE)
  if (!length(list.files(w(to)))) system2("unzip", c("-q", "-o", shQuote(w("dl", f)), "-d", shQuote(w(to))))   # utils::unzip cannot write files this big
}
get("data/", "FRB_Z1_csv.zip", "csv"); get("current/", "z1_csv_files.zip", "tab")
z <- fread(w("csv", "Z1.csv"), encoding = "UTF-8"); z[, series := sub("Z1/Z1/", "", series_name, fixed = TRUE)]
dict <- rbindlist(lapply(list.files(w("tab", "data_dictionary"), full.names = TRUE), \(f) {
  p <- strsplit(readLines(f, warn = FALSE, encoding = "UTF-8"), "\t", fixed = TRUE)
  data.table(file = sub("\\.txt$", "", basename(f)), series = sapply(p, `[`, 1), line = sapply(p, \(x) x[length(x) - 2]), table = sapply(p, \(x) x[length(x) - 1]))
}))
dict[, `:=`(core = sub("[.].*", "", series), table = fifelse(grepl("^M3", file), sub("_.*", "", file), sub(" .*", "", table)))]

# ---- 2. household series, both frequencies of each ----
hh_tables <- dict[grepl("^(S1M|S14)", file), unique(core)]
z[, core := substr(series, 1, 11)]
z <- z[substr(core, 3, 4) %in% c("15", "19") | core %in% hh_tables | core %in% c("FL010000336", "FL010000346")]
stopifnot(!anyDuplicated(z, by = c("series", "date")), !anyNA(z$value))

# ---- 3. metadata, one row per series ----
m <- z[, .(first = min(date), last = max(date), n = .N), by = .(series, core, description = trimws(gsub("\\s+", " ", long_description)), sector = series_sector,
  instrument = series_instrument, series_type, freq = tolower(frequency), unit_raw = unit, unit_mult)]
stopifnot(!anyDuplicated(m$series), nrow(unique(m[, .(unit_raw, unit_mult)])) == 2)
m[, `:=`(
  who = fcase(grepl("^Financial soundness indicator, households", description), "Households", default = sub("\\s*[;:].*", "", description)),
  item = sub("^[^;:]*[;:]\\s*", "", description), unit = fifelse(unit_raw == "Percent", "percent", "millions of dollars"),
  side = fcase(grepl("; asset( \\([^;]*\\))?$", description), "asset", grepl("; liability( \\([^;]*\\))?$", description), "liability"),
  measure_code = substr(series, 1, 2), sector_code = substr(series, 3, 4), instrument_code = substr(series, 5, 9))]
m[, measure := c(FL = "level", LM = "level, market value", LA = "level, seasonally adjusted", FU = "flow", FA = "flow, annual rate", FR = "revaluation",
  FV = "other change in volume", FC = "change in level", FG = "growth rate", PC = "percent change")[measure_code]]
stopifnot(!anyNA(m$measure))
tb <- unique(dict[, .(core, table, line = sub("^Row (.*); Column ", "\\1:", sub("^Line ", "", line)))])[, .(tables = paste(paste0(table, " (", line, ")"), collapse = "; ")), by = core]
m[tb, on = "core", tables := i.tables]

# ---- 4. how the Fed builds each number, from the Financial Accounts Guide ----
# One page per nine-digit code, written for the level where there is one. The site blocks fast requests: keep the pause.
code <- unique(m[, .(core, code = substr(core, 3, 11), r = match(measure_code, c("FL", "LM", "FU", "FA", "FR", "FV", "FC", "PC", "FG", "LA")))])
code <- code[order(code, r), .(guide_series = core[1]), by = code]
guide <- function(s) paste0("https://www.federalreserve.gov/apps/fof/SeriesAnalyzer.aspx?s=", s, "&t=")
page <- function(s) {
  f <- w("guide2", paste0(s, ".html"))
  if (!file.exists(f)) { Sys.sleep(1.5); try(download.file(guide(s), f, quiet = TRUE), silent = TRUE) }
  if (!file.exists(f)) return(list(NA_character_, NA_character_))
  h <- read_html(f); g <- function(id) { x <- xml_text(xml_find_first(h, sprintf("//*[@id='bodyContent_%s']", id))); x <- trimws(gsub("\\s+", " ", x)); if (is.na(x) || !nzchar(x)) NA_character_ else x }
  list(g("lblDataType"), g("lblDataSource"))
}
code[, c("source_type", "source") := rbindlist(lapply(guide_series, page))]
m[, code := substr(core, 3, 11)]; m[code, on = "code", `:=`(source_series = i.guide_series, source_type = i.source_type, source = i.source)]
m[, guide_url := guide(core)]

# ---- 5. stack ----
d <- z[, .(series, date = as.Date(date), value)][m, on = "series"]
d[, `:=`(year = year(date), quarter = fifelse(freq == "quarterly", quarter(date), NA_integer_), freq = factor(freq, c("annual", "quarterly")))]
setorder(d, year, date, freq, series)
lab <- c(year = "Year", quarter = "Quarter (missing on annual rows)", date = "Last day of the period", freq = "Frequency: annual or quarterly. Use one at a time",
  series = "Fed series code; .A annual, .Q quarterly", who = "Whose money: households and nonprofits together, households alone, or another sector",
  item = "What is measured", side = "Asset or liability, where the Fed says", measure = "Level, flow, revaluation, etc.", value = "Value, in the units given by unit",
  unit = "Millions of current dollars, or percent", description = "Fed's full series description", instrument = "Fed's instrument name",
  tables = "Z.1 tables that print the series, with line numbers (row:column in the matrix tables)", series_type = "Fed's series type: input or computed",
  source_series = "Series the source text was written for", source = "How the Fed gets the number: formula or data source (Financial Accounts Guide)")
d <- d[, names(lab), with = FALSE]
for (v in names(lab)) setattr(d[[v]], "label", lab[[v]])
d <- tibble::as_tibble(d); attr(d, "source") <- paste("Federal Reserve Board, Financial Accounts of the United States (Z.1), release of December 10, 2026.", base)
saveRDS(d, file.path(out, "z1_household_long.rds"))   # default gzip: readRDS(url()) cannot read xz
fwrite(m[order(sector_code, instrument_code, series), .(series, who, item, side, measure, freq, unit, first, last, n, description, sector_code, sector, instrument_code, instrument,
  measure_code, series_type, tables, source_series, source_type, source, guide_url)], file.path(out, "z1_household_codebook.csv"))
cat(nrow(d), "rows,", nrow(m), "series,", sum(is.na(m$source)), "without source text,", sum(is.na(m$tables)), "not printed in a table\n")
