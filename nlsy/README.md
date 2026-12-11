# National Longitudinal Surveys (NLSY79 / NLSY97 / children) -- NOT fetched

Intended addition: the BLS National Longitudinal Surveys life-course panels
- NLSY79 (born 1957-1964), public data through 2024, Rounds 1-31
  (released 12 Nov 2026)
- NLSY97 (born 1980-1984)
- NLSY79 Child / Young Adult supplement (1986-2020)

Source: https://www.nlsinfo.org/ -- public-use extracts are built in the
NLS Investigator (https://www.nlsinfo.org/investigator/), which requires a
free account. There is no anonymous bulk-download URL to mirror, and
geographic identifiers are restricted-use only, so nothing is fetched or
committed from here yet.

To add later, by hand: build a public-use extract in the Investigator
(Stata/SPSS), drop it in a local `raw/` folder (gitignored), and convert
with a build script in this folder -- the same pattern as `../lapop/`.
Keep restricted geocode files out of both repos unless their agreement
allows it. Check the current Investigator terms for any AI-use restriction
before processing microdata with an AI tool (cf. `../uas/README.md`).
