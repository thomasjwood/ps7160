# National Household Education Surveys (NHES), NCES public-use files 1999-2019
# Source: https://nces.ed.gov/nhes/dataproducts.asp
#   Rscript "prepare nhes.R" <folder with NCES's zips, .sps setups and codebook pdfs> <output folder> [file keys, e.g. 2019_pfi]   (keys can run in parallel; then once with "combine")
#   nhes_<year>_<survey>.rds  one row per sampled child or adult: all of NCES's variables, variable and value labels
#   nhes_files.csv            rows, columns, weight, weighted total, source zip
#   codebooks/                NCES codebooks
# 2016 and 2019: NCES's SPSS files. 1999-2012: fixed-width ASCII read with the column positions, variable labels and
# value labels in NCES's SPSS setup programs.
# Codes are left as NCES has them: -1 is a valid skip / inapplicable, other negative codes are nonresponse (see value labels).
# Replicate weights are kept, so standard errors can be computed (jackknife; see each codebook and user's manual).
suppressPackageStartupMessages({library(haven); library(data.table); library(readr); library(stringr)})
a <- commandArgs(TRUE); src <- a[1]; out <- a[2]; dir.create(file.path(out, "codebooks"), FALSE, TRUE)
if (length(a) > 2 && a[3] == "combine") { f <- list.files(out, "^files_.*csv$", full.names = TRUE); r <- rbindlist(lapply(f, fread)); setorder(r, file); fwrite(r, file.path(out, "nhes_files.csv")); unlink(f); quit(save = "no") }
FILES <- fread("key,zip,sps,weight,codebook
1999_parent,parent99.zip,parent99.sps,FPWT,
1999_youth,youth99.zip,youth99.sps,FYWT,
1999_adult,adult99.zip,adult99.sps,FAWT,
2001_ecpp,ECPP2001.zip,ECPP2001.sps,FEWT,NHES_2001_ECPP_Codebook.pdf
2001_aspa,ASPA2001.zip,ASPA2001.sps,FSWT,NHES_2001_ASPA_Codebook_1.pdf;NHES_2001_ASPA_Codebook_2.pdf
2001_aell,AELL2001.zip,AELL2001.sps,FAWT,NHES_2001_AELL_Codebook.pdf
2003_pfi,pfiasc.zip,pfi2003.sps,FPWT,NHES_2003_PFI_Codebook.pdf
2003_aewr,aewrasc.zip,AEWR2003.sps,FAWT,NHES_2003_AEWR_Codebook.pdf
2005_ecpp,ecpp05asc.zip,ecpp05.sps,FEWT,NHES_2005_ECPP_Codebook.pdf
2005_aspa,aspa05asc.zip,aspa05.sps,FSWT,NHES_2005_ASPA_Codebook.pdf
2005_ae,ae05asc.zip,ae05.sps,FAWT,NHES_2005_AE_Codebook.pdf
2007_sr,SR07Asc.zip,sr07.sps,FRWT,NHES_2007_SR_Codebook.pdf
2007_pfi,PFI07Asc.zip,pfi07.sps,FPWT,NHES_2007_PFI_Codebook.pdf
2012_ecpp,2012ECPPascii.zip,2012ECPPspssSetup.zip,FEWT,NHES_2012_ecpp_codebook.pdf
2012_pfi,2012PFIascii.zip,2012PFIspssSetup.zip,FPWT,NHES_2012_pfi_codebook.pdf
2016_ecpp,2016_ecpp_pu_pert_sav.zip,,FEWT,2016_cbook_ecpp_pu.pdf
2016_pfi,2016_pfi_pu_pert_sav.zip,,FPWT,2016_cbook_pfi_pu.pdf
2016_ates,2016_ates_pu_pert_sav.zip,,FAWT,2016_cbook_ates_pu.pdf
2019_ecpp,2019_ecpp_pu_pert_sav.zip,,FEWT,2019_cbook_ecpp_pu.pdf
2019_pfi,2019_pfi_pu_pert_sav.zip,,FPWT,2019_cbook_pfi_pu.pdf")
if (length(a) > 2) FILES <- FILES[key %in% strsplit(a[3], ",")[[1]]]

setup <- function(f) {                                      # SPSS setup program -> positions, variable labels, value labels
  L <- str_replace_all(iconv(readLines(f, warn = FALSE, encoding = "latin1"), "latin1", "UTF-8", sub = " "), "\t", " ")
  at <- c(grep("^ *DATA LIST", L)[1], grep("^ *VARIABLE LABELS?", L)[1], grep("^ *VALUE LABELS", L)[1], grep("^ *(SAVE|EXECUTE|FORMATS|MISSING)", L)); at <- c(at[1:3], min(at[at > at[3]]))
  p <- str_match(L[at[1]:at[2]], "^\\s*(\\w+)\\s+(\\d+)\\s*-\\s*(\\d+)\\s*(\\(\\s*A\\d*\\s*\\)|\\(\\d+\\))?"); p <- p[!is.na(p[, 1]), ]
  l <- str_match(L[at[2]:at[3]], "^\\s*(\\w+)\\s+[\"'](.*)[\"']\\s*\\.?\\s*$"); l <- l[!is.na(l[, 1]), ]
  v <- L[at[3]:at[4]]; who <- str_match(v, "^\\s*(?:VALUE LABELS)?\\s*/\\s*(\\w+)")[, 2]; who <- c(NA, who[!is.na(who)])[cumsum(!is.na(who)) + 1]
  k <- str_match(v, "^\\s*(\"[^\"]*\"|'[^']*'|-?[\\d.]+)\\s+[\"'](.*)[\"']\\s*\\.?\\s*$"); ok <- !is.na(k[, 1])
  unread <- v[!ok & grepl("[\"']", v)]; if (length(unread)) cat("  ", basename(f), "value-label lines not read:", length(unread), head(unread, 2), "\n")
  list(pos = data.table(var = p[, 2], from = as.integer(p[, 3]), to = as.integer(p[, 4]), char = grepl("A", p[, 5]), dec = as.integer(str_extract(p[, 5], "(?<=^\\()\\d+(?=\\))"))),
       lab = setNames(str_squish(l[, 3]), l[, 2]), val = data.table(var = who[ok], code = str_remove_all(k[ok, 2], "[\"']"), label = str_squish(k[ok, 3])))
}
strip <- function(code, label) { p <- paste0(code, " "); y <- ifelse(startsWith(label, p) & nchar(label) > nchar(p), str_squish(substring(label, nchar(p) + 1)), label); y }   # "1 YES" -> "YES"
res <- list()
for (i in seq_len(nrow(FILES))) { f <- FILES[i]; t <- tempfile(); unzip(file.path(src, f$zip), exdir = t, junkpaths = TRUE)
  if (nzchar(f$sps)) {
    sps <- file.path(src, f$sps); if (grepl("zip$", sps)) { unzip(sps, exdir = t, junkpaths = TRUE); sps <- list.files(t, "sps$", full.names = TRUE) }
    S <- setup(sps); P <- S$pos; stopifnot(!anyDuplicated(P$var), all(P$from[-1] == P$to[-nrow(P)] + 1))          # positions leave no gap or overlap
    dat <- list.files(t, "[.]dat$", full.names = TRUE, ignore.case = TRUE); stopifnot(length(dat) == 1)
    x <- read_fwf(dat, fwf_positions(P$from, P$to, P$var), col_types = cols(.default = col_character()), na = c("", "."), progress = FALSE)
    V <- split(S$val, S$val$var)
    for (k in P$var) { v <- x[[k]]; j <- match(k, P$var); lb <- S$lab[k]; l <- V[[k]]
      if (!P$char[j]) { n <- suppressWarnings(as.numeric(v)); if (any(is.na(n) & !is.na(v))) { cat("  ", f$key, k, "kept as text\n") } else { if (!is.na(P$dec[j]) && P$dec[j] > 0) { d <- !is.na(v) & !grepl("[.]", v); n[d] <- n[d] / 10^P$dec[j] }; v <- n } }
      if (!is.null(l)) { l <- unique(l, by = "code"); l$label <- strip(l$code, l$label); l <- l[l$label != l$code]                  # drop labels that only repeat the number
        if (is.numeric(v)) l$code <- suppressWarnings(as.numeric(l$code)); l <- l[!is.na(l$code)]
        if (nrow(l)) { v <- labelled(v, setNames(l$code, l$label)) } }
      attr(v, "label") <- if (is.na(lb)) NULL else unname(lb); x[[k]] <- v }
    x <- tibble::as_tibble(x); attr(x, "spec") <- NULL; nolab <- setdiff(P$var, names(S$lab)); if (length(nolab)) cat("  ", f$key, "no variable label:", length(nolab), head(nolab), "\n")
  } else { x <- read_sav(list.files(t, "sav$", full.names = TRUE), user_na = FALSE)
    for (k in names(x)) { attr(x[[k]], "format.spss") <- NULL; attr(x[[k]], "display_width") <- NULL; l <- attr(x[[k]], "labels"); if (!is.null(l)) { names(l) <- strip(as.character(l), str_squish(names(l))); attr(x[[k]], "labels") <- l } } }
  w <- as.numeric(x[[f$weight]]); stopifnot(length(w) == nrow(x)); for (cb in strsplit(f$codebook, ";")[[1]]) if (nzchar(cb)) file.copy(file.path(src, cb), file.path(out, "codebooks", paste0(if (grepl("NHES", cb)) "" else "NHES_", cb)), overwrite = TRUE)
  o <- file.path(out, sprintf("nhes_%s.rds", f$key)); saveRDS(x, o, compress = "gzip"); unlink(t, recursive = TRUE)
  r <- data.table(file = basename(o), rows = nrow(x), columns = ncol(x), weight = f$weight, weighted_total = round(sum(w)), zero_weight = sum(w == 0), source = f$zip, mb = round(file.size(o) / 1e6, 1)); print(r); res[[i]] <- r }
fwrite(rbindlist(res), file.path(out, sprintf("files_%s.csv", FILES$key[1])))
