# Arab Barometer

Waves I-IX (English) built by `build_arab_barometer.R` from the direct
download links at https://www.arabbarometer.org/survey-data/data-downloads/
(the site asks for a short access form first; the files are free of charge).

| file | wave | rows | cols |
|---|---|---|---|
| `arab_barometer_waveI.rds` | I (2006-2009) | 7,337 | 181 |
| `arab_barometer_waveII.rds` | II (2010-2011) | 12,782 | 468 |
| `arab_barometer_waveIII.rds` | III (2012-2014) | 14,809 | 296 |
| `arab_barometer_waveIV.rds` | IV (2016-2017) | 9,518 | 300 |
| `arab_barometer_waveV.rds` | V (2018-2019) | 27,850 | 359 |
| `arab_barometer_waveVI_1.rds` | VI part 1 (2020) | 5,729 | 98 |
| `arab_barometer_waveVI_2.rds` | VI part 2 (2020) | 6,037 | 82 |
| `arab_barometer_waveVI_3.rds` | VI part 3 (2021) | 7,835 | 105 |
| `arab_barometer_waveVII.rds` | VII (2021-2022) | 26,154 | 453 |
| `arab_barometer_waveVIII.rds` | VIII (2023-2024) | 15,627 | 690 |
| `arab_barometer_waveIX.rds` | IX (2025-2026) | 11,264 | 844 |

Labelled `.rds` (`haven::read_sav` on each wave's English `.sav`, labels
kept as downloaded). Wave VI was fielded in three parts and is kept as
three files. `manifest.csv` maps each output to its source `.sav`.

Raw downloads and built `.rds` are gitignored: Arab Barometer policy
(https://www.arabbarometer.org/policies/) bars full-text reproduction of
its content on any website other than its own. Re-run the build script to
rebuild locally. Note the older ARDA sample ("Arab Barometer, 2006-2007")
is in `../arda_cross_national/`; this folder is the full producer series.
