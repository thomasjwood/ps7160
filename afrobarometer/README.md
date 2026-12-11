# Afrobarometer

Merged files built by `build_afrobarometer.R` (direct downloads from
https://www.afrobarometer.org/data/merged-data/):

| file | round | year | rows | cols |
|---|---|---|---|---|
| `afrobarometer_r09_2023.rds` | 9 | 2023 | 53,444 | 421 |
| `afrobarometer_r10_2025.rds` | 10 | 2025 | 50,961 | 425 |

Both are labelled `.rds` (`haven::read_sav` on the producer's merged
`.sav`, labels kept as downloaded). Country is `COUNTRY`; within-country
weights are `withinwt_ea` / `withinwt_hh`.

Rounds 1-8 have no direct merged-file links on the Afrobarometer site
(country files / request by email), so they are not fetched here.

Raw downloads and built `.rds` are gitignored: the Afrobarometer usage
policy (https://www.afrobarometer.org/data/data-usage-and-access-policy/)
requires citation -- "Afrobarometer Data, [Country(ies)], [Round(s)],
[Year(s)], available at http://www.afrobarometer.org" -- and asks that
publications be sent to Afrobarometer's head of publications, but does not
explicitly license public redistribution of the microdata. Re-run the
build script to rebuild locally.
