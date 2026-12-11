# IPUMS USA / CPS -- extracts live in the restricted repo

IPUMS terms bar public redistribution, so IPUMS microdata does not belong
in this public repo. What already exists:

- `ps7160-restricted/cps/` -- IPUMS CPS November Voting and Registration
  Supplement, 1976-2024 (all 25 supplements; see that repo's README).
  The public `../cps_voting/` folder holds only the Census-bureau
  Nov 2024 supplement built from the raw file.
- IPUMS USA (decennial censuses 1790-2010; ACS 2000-present, incl. the
  2025 1-year file) is not yet extracted. Source:
  https://usa.ipums.org/usa/ (free account, custom extracts in
  Stata/SPSS/CSV; cite the IPUMS USA version/DOI of the extract used).

To add ACS/decennial extracts later: specify the extract at IPUMS USA,
download it by hand while signed in, and build the `.rds` in
`ps7160-restricted/ipums_usa/` (build script + extract spec committed
there, microdata never in this repo). Good fits for teaching: a recent
ACS 1-year PUMS as the MRP/weighting benchmark, and a long decennial
sample for demographic change.
