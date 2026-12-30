# PS 7160 survey data

Data and syntax for PS 7160 (OSU). Files are read straight from GitHub, e.g.
`readRDS(url("https://github.com/thomasjwood/ps7160/raw/refs/heads/master/anes/anes_timeseries_cdf_spss_20251211.rds"))`.
Raw-URL reads only work for files under 100 MB.

## Election studies and panels

| folder | what | coverage |
|---|---|---|
| `anes` | ANES cumulative file, 2024 time series, 2020 and 2016 time series (labelled `.rds` with user guides/codebooks), 2016-2020-2024 panel merged file (May 2026 release, .sav and .rds), pilot studies 2016, 2018 (.sav), 2019, 2022 and 2024 (the 2019, 2022 and 2024 files include unweighted cases with `weight` missing: 3,000, 1,500 and 1,500 weighted), 2012 turnout extract; ANES files are saved by hand from the Data Center (bot check), links in `prepare anes single-year files.R`; 2008-2009 panel and 2020 Social Media Study from the ARDA (`anes/arda_manifest.tsv`) | 1948-2024 |
| `cces` | CES common content 2018, 2020, 2022, 2024 (validated vote), 2023 and 2025 (labelled, with questionnaires), older cumulative files, and the CES cumulative file 2006-2025 (`ces_cumulative_2006_2025.rds`) with guides | 2006-2025 |
| `cmps` | Collaborative Multiracial Post-election Survey | 2008-2020 |
| `vsg` | Democracy Fund VOTER Survey panel | 2011-2020 |
| `ns_19_21` | Nationscape weekly files | Jul 2019-Jan 2021 |
| `uas2020` | Understanding America Study 2020 election waves (Stata) | 2020 |
| `spae` | Survey of the Performance of American Elections; `spae_stacked.rds` (+ `spae_stacked_vars.rds` column map) | 2007-2024 |
| `cses` | Comparative Study of Electoral Systems modules 1-6 and IMD; module 6 is the third advance release (Nov 2026, 29 studies, elections 2022-2026) | 1996-2026 |
| `ces_canada` | Canadian Election Study 2019 (online and phone surveys), 2021 and 2025 (C-Dem, Harvard Dataverse), labelled `.rds` with technical reports and codebooks. Licence CC BY-NC 4.0: cite Stephenson, Harell, Rubenson and Loewen (2019, 2021) and Stephenson, Harell and Rubenson (2025) | 2019-2025 |
| `wev` | West European Voter file | 1961-2020 |
| `exit_polls` | Election-day polls: CBS/NYT, ABC, NBC, LAT, VNS, NEP, Edison 2020/2022 (national + states), AP VoteCast 2018-2024, harmonized midterm file, NORC Civic Health 2026 | 1972-2026 |
| `cast_vote_records` | County cast-vote-record files | 2020 |
| `cps_voting` | CPS November Voting and Registration Supplements, every federal election 2010-2024: all basic and supplement items, one file per year (`cps_nov<year>_voting_supplement.rds`), fixed-width layouts (`cps_nov<year>_layout.csv`), Census documentation, prep scripts. Weights divided by 10,000; nonresponse coded -1/-2/-3/-9 as in the raw files (from 2022 supplement nonrespondents are -1, not -9); age is `PEAGE` in 2010, `PRTAGE` after. Weighted turnout and registration among citizen adults reproduce Census Table A-1 in every year | 2010-2024 |
| `cps_civic` | CPS September civic engagement and volunteering supplements: Volunteer Supplement 2010-2015, Volunteering and Civic Life 2017-2021, Civic Engagement and Volunteering 2023 and 2025. All basic and supplement items, one file per year (`cps_sep<year>_civic_supplement.rds`), fixed-width layouts for 2010-2017 (`cps_sep<year>_layout.csv`), Census documentation, prep script. Weights divided by 10,000; `PWNRWGT` is the supplement weight; replicate weights not included. Weighted volunteer rates (age 16+) reproduce BLS (2010-2015) and AmeriCorps (2017-2023) figures in every year | 2010-2025 |
| `ntia_internet` | NTIA Computer and Internet Use Supplements to the CPS (now the Internet Use Survey), all 18 from November 1994 to November 2025: every basic and supplement item, one labelled file per survey (`ntia_<year>_<month>.rds`, upper-case CPS names), item list (`ntia_items.csv`), Census documentation, prep script. Weights: `PWSSWGT` persons, `HWHHWGT` households (reference persons), `PWPRMWGT` for the items asked of one randomly chosen respondent (2015 on); July 2013 uses `PWSUPWGT` and `HWSUPWGT`. Replicate weights not included (they are in NTIA's files). The home-connection items and the reasons for not going online (`HEHOMTE*`, `HENOHM*`, `HEPRINOH`) were reordered after 2015 and again in 2025: match on labels, not names or codes. Household, person and adult totals equal NTIA's published table in every survey, as do the headline items (`ntia_check.csv`) | 1994-2025 |
| `strengthening_democracy` | Strengthening Democracy Challenge megastudy (25 interventions against partisan animosity and antidemocratic attitudes): the authors' anonymized file (`sdc_main_anonymized.rds`, 35,252 x 70) and recoded analysis file (`sdc_main_recoded.rds`, 113 columns), questionnaire, read-me, intervention and outcome name tables, from OSF (osf.io/jzbnt). Attriters are included and flagged (`Attrited_*`). No licence set: cite Voelkel et al. (2024), *Science* 386: eadh4764 | 2022 |

## Election returns and context

| folder | what | coverage |
|---|---|---|
| `countyvote` | MIT county presidential returns; long county file | 1868-2024 |
| `statevote` | MIT state presidential returns (1976-2020 and 1976-2024 files) and Senate statewide returns 1976-2024, with codebooks | 1976-2024 |
| `housevote` | MIT House returns | 1976-2024 |
| `election_analysis` | election-context files used in class | 2018-2026 |
| `cmag_pres` | Wesleyan/CMAG presidential advertising | 2000-2020 |

## Polls and poll aggregates

| folder | what | coverage |
|---|---|---|
| `538_polls` | FiveThirtyEight poll files as archived at shutdown | to Mar 2025 |
| `538_2022`, `538_2022_w7` | 538/Ipsos 2022 panel waves (Roper) | 2022 |
| `cleaned_polls` | cleaned presidential and state Senate polls | 2016-2026 |
| `polling_error` | poll-level accuracy data on 538's method | 1998-2026 |
| `nyt_siena` | NYT Upshot/Siena College microdata from Roper: 94 House-district polls (Oct-Nov 2018) and 25 state and national polls (Sep-Oct 2020), plus the 2019 Commonwealth Fund/NYT/Harvard health survey. One labelled rds per Roper ID, the original .por, the Roper codebook PDF, and `catalog.csv` (ID, field dates, title) | 2018-2020 |
| `nyt_sienna_xtab_2024` | NYT/Siena crosstabs | 2023-2024 |
| `monmouth` | Monmouth University polls (Roper) | to Oct 2020 |
| `yg_tracker` | YouGov public trackers, 250 items stacked long (`clean_yg_track_jan_09_to_dec_26.rds`; the Jun 2023 cut is kept) | Jan 2009-Dec 2026 |

## Media and university polls (microdata)

| folder | what | coverage |
|---|---|---|
| `abc_wapo` | ABC News / Washington Post | 1996-2016 |
| `cbs` | CBS News / NYT | 2014-2016 |
| `fnc` | Fox News | 2011-2021 |
| `ap_norc`, `apnorc_long` | AP-NORC polls and VoteCast; stacked file `apnorc_long/apnorc_microdata_2014_2026.rds` (one row per respondent x report page, 181 harmonized columns; append script in the folder) | 2011-2026 |
| `reuters_dnr` | Reuters Institute Digital News Report | 2020-2026 |
| `ampol_pulse` | American Political Pulse (Bright Line Watch / Polarization Research Lab) | Sep 2022-Dec 2026 |
| `blw` | Bright Line Watch public and expert waves | 2017- |
| `calpoll_igs` | Berkeley IGS California poll, original files from the Berkeley Dataverse (`.sav`; `.dta` from mid-2024 on, `igs_poll_<year>_<nn>` numbered in field order within each year) | 2012-2026 |
| `ppic` | PPIC Statewide Survey, 210 waves (`ppic_<month>_<year>.rds`); `ppic_long_*.rds` stacks every wave long (one row per respondent x item, harmonized demographics and party, a `series` id on 56 trend questions such as governor approval and CA right direction), plus respondent, variable, wave, recode and series-crosswalk tables; built and documented by `prepare ppic long.R` | 1998-2026 |
| `texas_tribune` | UT/Texas Tribune poll | 2008-2026 |
| `msu_soss` | Michigan State of the State Survey | 1994-2025 |
| `rutgers_eagleton` | Rutgers-Eagleton New Jersey polls | 1971-2014 |
| `uarkansas` | Arkansas Poll | 1999-2023 |
| `slu_yg` | SLU/YouGov Missouri poll, 11 waves; `slu_stacked.rds` (+ `slu_stacked_vars.rds` column map) | 2020-2026 |
| `yale_youth_poll` | Yale Youth Poll, registered voters nationwide with an oversample of young voters: one labelled file per poll (`yyp_<year>_<season>.rds`; Fall 2024 n 5,518, Spring 2025 4,224, Fall 2025 3,426, Spring 2026 3,429), wording and answer codes (`yyp_items.csv`), codebooks, prep script. Weights: `weight` for all registered voters; `weight_u30` for under-30 results in Fall 2024 and Spring 2025 (from Fall 2025 on, the youth group is under 35 with the ordinary weight). Only Fall 2025 came with a weight; the other three are rebuilt from Yale's weighting code and reproduce its printed figures and published results. Spring 2025 weights cover the 4,049 consenting respondents in Yale's published results; 131 registered voters, 120 of them partial interviews, have none. `pid_leaners` is 1 = Democratic in Fall 2025 but 1 = Republican in Spring 2026. Yale's Spring 2025 report swaps two answers to `taiwan` relative to its data labels (22% and 40%). IP addresses, coordinates and Prolific IDs in Yale's release are left out. CC0; cite Yale Youth Poll, doi:10.60600/YU/GGSZBD, NB31JO, DUHYAX, WXIIS6 | Fall 2024-Spring 2026 |
| `quest_peoples_voice` | People's Voice Survey (multi-country) | 2024 |

## Pew Research Center

| folder | what | coverage |
|---|---|---|
| `pew` | 232 phone-era studies by unit and year; `pew/catalog.csv` | 1999-2013 |
| `atp` | American Trends Panel waves (SPSS, toplines) | W1-W169 |
| `atp_long` | stacked ATP file in four parts plus metadata (W156-W169 part and append script added Dec 2026; W60 and the half-waves are not stacked) | W1-W169 |
| `atp_theme` | national-problems items stacked | |
| `gpss` | Gallup Poll Social Series files | 1973-2026 |

## Gallup

| folder | what | coverage |
|---|---|---|
| `gallup_daily_08_19` | Gallup US Daily | 2008-2019 |
| `gallup_wellbeing` | Gallup Panel COVID-19 (Mar 2020-Feb 2023) and Wellbeing (May 2023-Aug 2026) surveys, one file per wave | 2020-2026 |
| `gallup_wp` | Gallup World Poll by country (`ISO3.rds`, 101626 release); pooled all-country files of variables asked in most years (`gallup_world_pooled_06_15.qs2`, `_16_25.qs2`, read with `qs2::qs_read`); `wp_items.csv`; older high-income stacked file (`.qs`, 2006-2021) | 2006-2025 |

## Social, religion, economics, international

| folder | what | coverage |
|---|---|---|
| `prri` | PRRI surveys; plus 20 more from the ARDA (clergy surveys, IFYC vaccine trust, Hispanic/Jewish Values, 2023-2025 specials), listed in `prri/arda_manifest.tsv` | 2008-2025 |
| `baylor_religion` | Baylor Religion Survey waves I-VI | 2005-2021 |
| `relig_freed_ind` | Religious Freedom Index | 2019-2024 |
| `springtide` | Springtide young people surveys | 2022-2024 |
| `byu_afs` | American Family Survey | 2015-2025 |
| `scoal` | Survey Center on American Life / AEI American Perspectives Survey | 2019-2024 |
| `chapman_soaf` | Chapman Survey of American Fears | 2014-2024 |
| `gen_forward` | GenForward | 2016-2022 |
| `yrbs` | CDC national Youth Risk Behavior Survey, high school, all 18 waves stacked from the CDC combined (SADC) file with 2025 question numbering (`yrbs_national_1991_2025.rds`/`.sav`, labelled), codebook with years per item, build scripts. Sexual identity 2015-2019 and transgender identity 2023, dropped from CDC's 2025 combined file, restored from the single-year files. Design: `ids = ~psu, strata = ~interaction(year, stratum), weights = ~weight, nest = TRUE` | 1991-2025 |
| `knight_foundation` | Knight/Gallup trust in media and panels | 2017-2024 |
| `more_in_common`, `nche`, `reagan_institute`, `making_meaning`, `cms` | single studies | |
| `kff_stacked` | KFF tracking polls stacked by series | |
| `ccam` | Climate Change in the American Mind | 2008-2025 |
| `fire_nsi`, `fire_student` | FIRE National Speech Index; college student surveys | 2020-2026 |
| `sca` | Michigan Surveys of Consumers microdata | 1978-2026 |
| `fedres_scf` | Survey of Consumer Finances full public data (five implicates, labelled) for 2022 and 2025; 2025 summary extract | 2022-2025 |
| `fedres_z1` | Federal Reserve Financial Accounts (Z.1), release of December 10, 2026: every household series, stacked long (`z1_household_long.rds`, one row per series per period, 320,076 rows, 1,759 series), with description, units, measure, published tables and the Fed's formula or data source on each row; `z1_household_codebook.csv` has one row per series; prep script. Assets, liabilities, net worth, flows, revaluations and ratios to income, in millions of current dollars or percent. Filter `freq` to annual or quarterly (each series comes both ways; quarterly has only fourth quarters before 1952), and use `who` to tell households plus nonprofits, the Fed's usual sector, from households alone (full balance sheet from 1987). Values equal the Fed's published tables | 1945-2026 |
| `sipp` | Census Survey of Income and Program Participation, every core wave of every panel (1984-2025) in one set of 53 labelled columns, one row per person per month: 34.6 million rows, 1.2 million people. `sipp_december_1983_2024.rds` is the whole span in one file, December of each year only (2.9 million rows). `sipp_long_<panels>.rds` (ten files) have every month and stack with `bind_rows()`. Demographics, household, work, income, poverty, SNAP, AFDC/TANF, WIC, SSI, Social Security, unemployment insurance, health insurance; net worth from 2013. Weight by `weight * pool_adj`, because panels overlap and some months hold only part of a panel. `pid` follows a person within a panel. `sipp_long_codebook.csv` gives each column's codes, months and Census source variable. `sipp_full_<years>.rds` have 200 variables under their Census names for the 2018-2025 files only, with an item list (`sipp_items.csv`) and answer codes by year (`sipp_value_labels.csv`). No data exist for Mar-Sep 2000 or Jan-Apr 2008. `modules/` holds every topical module of the 1984-2008 panels, 121 labelled files with all their questions: net worth, disability and health care, child care and child support, marital, fertility, migration, work and program histories, school costs, taxes, pensions, basic needs and food adequacy, welfare reform. They join to the long files by `pid`; names and codes are Census's own and differ by year, so look items up in `sipp_module_items.csv.gz` and topics in `sipp_module_index.csv`. Net worth needs a fix in the 1996 and 2004 panels: see the top of `prepare sipp modules.R`. Not included: replicate and longitudinal weights, and imputation flags for the core files. Breaks in comparability are listed at the top of `prepare sipp long.R` | 1983-2024 |
| `shed` | Federal Reserve Survey of Household Economics and Decisionmaking, every wave 2013-2025 plus the April and July 2020 COVID supplements: labelled `.rds` (`shed_<year>.rds`) with the Fed's codebooks, prep script. Use `weight` (260 cases in 2017 have none). The weighted share doing at least okay financially matches the Fed's reports (73% in 2025). Cite doi:10.17016/datasets.002 | 2013-2025 |
| `sce` | New York Fed Survey of Consumer Expectations public microdata: core monthly survey Jun 2013-Jan 2026 in four files (`sce_core_<first>_<last>.rds`), plus the Credit Access, Housing (2014-2024), Job Search, Household Finance, Household Spending, Labor Market and Public Policy modules; codebook and notes sheets as CSV, core questionnaire, `manifest.csv`, prep script. Weighted monthly medians of one-year-ahead inflation expectations (`Q9_cent50`) track the Fed's published series (r = .998). Free to reuse, but any publication or presentation must carry FRBNY's source line and disclaimer (terms at newyorkfed.org/microeconomics/databank.html) | 2013-2026 |
| `fevs` | OPM Federal Employee Viewpoint Survey public release files, every year 2010-2024, 7.3 million respondents: one labelled file per year (`fevs_<year>.rds`; variable labels = question wording), wording and answer codes by year (`fevs_items.csv`), OPM codebooks, prep script. Weight `POSTWT`. Item numbers change between years, so match on wording. "Do not know / no basis to judge" is the tagged missing value `NA(x)`. These are OPM's revised releases, from which OPM removed some items and demographics in every year under Executive Order 14151. Some 2010-2012 and 2016 demographic codes differ from OPM's codebooks and are relabelled (see the script; the 2012 `DFEDTEN` labels are inferred). The weighted engagement index matches OPM's published figure to within a point in 2017-2021, 2023 and 2024; earlier years and 2022 were not checked against a published figure | 2010-2024 |
| `fanniemae_hspi` | Fannie Mae National Housing Survey | 2016-2017 |
| `household_pulse` | Census Household Pulse Survey (weeks 1-63, Apr 2020-Oct 2023; 2024 cycles 1-9 plus October and December 2024) and its HTOPS successor (2025-2026): one labelled `.rds` per wave (`pulse_<year>_wk<nn>`, `pulse_2024_cycle<nn>`, `pulse_<year>_<mm>`; variable labels = question wording or Census label, value labels from the Census dictionaries), Census data dictionaries in `dictionaries/`, `manifest.csv` (rows, columns, source zips), prep script. Census's supplemental files (Oct and Dec 2024, Feb 2025) are merged into their wave on `SCRAMID`. Replicate weights are not included: they are in each wave's Census zip (URL in the manifest), joined on `SCRAM`/`SCRAMID`. 2020 weeks 1-12 have `HWEIGHT` merged in from Census's separate household-weight release | 2020-2026 |
| `atus` | American Time Use Survey multi-year respondent, activity summary, roster and activity (episode-level, `atusact_0325.rds`) files (2003-2024 and 2003-2025 releases) | 2003-2025 |
| `oecd_trust` | OECD Trust Survey | 2021-2025 |
| `tisp` | Trust in Science and Science-Related Populism (TISP), 68 countries: analysis file with weights (`tisp_final.rds`, 69,534 respondents) and the file before the authors' last exclusions (`tisp_main.rds`, 71,922), core questionnaire, prep script. Weights: `WEIGHT_CNTRY` within a country, `WEIGHT_GLOBL` pooled, `WEIGHT_MLVLM` multilevel. Survey-platform IDs left out. CC BY 4.0: cite Mede, Cologna, Berger et al. (2025), *Scientific Data* 12: 114, and Cologna, Mede, Berger et al. (2025), *Nature Human Behaviour* 9: 713-730 | 2022-2023 |
| `undpolar` | UNDPOLAR survey on populism, polarization and democracy in Belgium, Denmark, France, Greece, Hungary, the Netherlands, Spain, the UK and Poland, 11,217 respondents online: labelled `.rds`, questionnaire, technical report, variable list, prep script. Weight `Weight_GenderAgeEducation_Region` (missing for Poland). Hungary got a different immigration question, kept in `immigration_actual_*`. CC BY 4.0: cite doi:10.34894/IME1EY | Dec 2021-Jan 2022 |
| `wvs` | World Values Survey wave 7 and time series | 1981-2022 |
| `lapop` | LAPOP AmericasBarometer: 2004-2026 stack (`ab_2004_2026.rds`, built by `build_lapop_stack.R`), 2026 regional merged file and single-country files | 2004-2026 |
| `ispp` | ISSP module ZA4747 | |
| `nsyr` | National Study of Youth and Religion, waves 1-4 (ARDA) | 2003-2013 |
| `nhes` | National Household Education Surveys, NCES public-use files: 20 labelled files (`nhes_<year>_<survey>.rds`) on early childhood programs, parent and family involvement, after-school care, school readiness, adult education, youth, and training and credentials; NCES codebooks, file list with rows and weights (`nhes_files.csv`), prep script. Weights by file are in `nhes_files.csv`; replicate weights kept; negative codes are skips and nonresponse, left as released. Rows and weighted totals equal the codebooks for all 17 files from 2001 on (NCES has no codebook file for 1999). 1991-1996 not included | 1999-2019 |
| `pals` | Portraits of American Life Study, waves 1-2 and merged (ARDA) | 2006-2012 |
| `nsfg` | National Survey of Family Growth female, male and pregnancy files: 1995-2017 from the ARDA, 2017-2019, 2022-2023 and 2024-2025 built from CDC public-use files in the same form | 1995-2025 |
| `nhanes` | NHANES demographic + exam, lab and questionnaire files: 1999-2008 from the ARDA, 2009-2010 to Aug 2021-Aug 2023 built from CDC files with the ARDA's component selection | 1999-2023 |
| `first_amendment` | State of the First Amendment surveys (ARDA) | 1997-2006 |
| `arda_news_polls` | ABC/ABC-WaPo religion polls, American Catholic Laity polls, Harris and Gallup Catholic polls (ARDA) | 1979-2005 |
| `pew_religion_arda` | Pew religion studies not in `pew`/`atp`: Religious Landscape Study 2007, 2014 and 2023-24, Religion and Public Life 2001-2012, U.S. Jews 2013/2020 (incl. 2020 household file), Muslim Americans 2007/2017, Latinos 2012-2018, Values combined 1987-2012, teens 2019 and more (ARDA) | 1987-2024 |
| `pew_spirit_power` | Pew Spirit and Power: 10-country Pentecostal survey and country files (ARDA) | 2006 |
| `arda_other_national` | other U.S. national religion surveys: Pew NPORS 2020-2025, U.S. Mosque Study 2000/2011/2020, ARIS, Faith Matters, ISPU American Muslim Poll, Study of Spirituality, American Mosaic, Social Capital Benchmark, NHIS 2002 and more (ARDA) | 1967-2025 |
| `arda_cross_national` | multi-country religion surveys: Pew Global Attitudes spring surveys 2014-2025 (no 2020), ISSP Religion II-III, Arab and Caucasus Barometers, Muslim Attitudes, World's Muslims 2012, Religion in Latin America 2014, Pew science 2019, Pew Central/Eastern Europe 2017 and South/Southeast Asia 2022, East Asian religion and spirituality, Many-Analysts Religion Project, Attitudes and Behaviors of Youth and more (ARDA) | 1979-2025 |
| `project_canada` | Project Canada and Project Teen Canada, cross-sections and panels (ARDA) | 1975-2008 |
| `taiwan_scs` | Taiwan Social Change Survey religion modules (ARDA) | 1985-2018 |
| `arda_single_nation` | single-country religion surveys: Religion in Dutch Society, Korean GSS, Northern Ireland Life and Times, Survey of the Afghan People, Pew India/Israel and more (ARDA) | 1977-2023 |
| `gss` | General Social Survey cumulative file, release 3a (July 2026), with codebook and release notes; recommended weight `wtssps`; GSS panels 2006-2010 and 2016-2020 from the ARDA (`gss/arda_manifest.tsv`) | 1972-2024 |
| `southern_focus` | Southern Focus Polls (UNC Odum Institute): South, non-South and oversample surveys (ARDA) | 1992-2001 |
| `nebraska_nasis` | Nebraska Annual Social Indicators Survey (ARDA) | 1988-2022 |
| `middletown` | Middletown Area Studies, Muncie, Indiana (ARDA) | 1978-2004 |
| `arda_regional` | other regional and local surveys: American Values Scale, Detroit Area Study, Houston Area Survey, Buckeye State Poll, Eagleton Poll, Little Rock Congregations Study, Longitudinal Study of Generations, Chicago Catholics, Indianapolis and Tulsa surveys, religiosity scale validation samples and more (ARDA) | 1855-2020 |
| `us_church_membership` | U.S. church membership by county, metro area and state: Census of Religious Bodies 1890-1936, Churches and Church Membership 1952-1990, U.S. Religion Census (RCMS) 2000/2010/2020, longitudinal RCMS 1980-2010, History of American Religion 1770-1930 (ARDA) | 1770-2020 |
| `religion_country_data` | country-level religion data: Religion and State Project rounds 1-3 and modules, Government Religious Preference 2.0, Religious Characteristics of States, Pew Global Restrictions on Religion 2007-2022, World Religion Project, International Religious Freedom data, ARDA National Profiles, WVS aggregates (ARDA) | 1700-2022 |
| `arda_catholic` | Catholic surveys: Catholic Laity Polls 2011/2017, priests 1985-2020, deacons, seminarians, Notre Dame Study of Catholic Parish Life, Catholic Pluralism Project, religious education and more (ARDA) | 1962-2020 |
| `tess_arda` | TESS survey experiments on religion: Islam, terrorism suspects, providential beliefs, clergy cues and more (ARDA) | |

ARDA folders hold one labelled gzip `.rds` per dataset (variable labels = question wording; value labels including ARDA's missing codes such as 777/888/999, which are left as values), the ARDA full codebook (`... codebook.txt`), and `manifest.tsv` (ARDA file ID, title, md5, source URL). ARDA asks that publications cite it and the original collectors: "The data were downloaded from the Association of Religion Data Archives, www.theARDA.com, and were collected by [PIs]." Not included: Add Health (its terms bar AI processing), the Australian Survey of Social Attitudes and the Philanthropy Panel Study (ARDA links out to registration-only archives).

## Course materials

| folder | what |
|---|---|
| `class_examples` | small datasets used in lectures and problem sets (polls_16, polls_20, MRP inputs, Lucid 2016, football table, Butler et al. replication, DFP COVID economy, GSS framing extract) |
| `pdf_pen` | readings |
| `docs` | CV |

## Files moved from the repo root (Nov 2026)

| old root path | new path |
|---|---|
| `anes_*` (6 files) | `anes/` |
| `cces18_common_vv.RDS`, `cces_06_17.RDS`, `cces_08_12_16_20.rds`, `ces_20_1.rds` | `cces/` |
| `abc1980/82/84`, `cbs1972/76/78`, `cbsnyt1980/82`, `c1984natelec`, `lat1984090`, `nbc1984`, `nbcap1982` (.por + Roper .pdf) | `exit_polls/` |
| `ATP W162/W163 Questionnaire.pdf` | `atp/` (the `.sav` files were duplicates of `atp/` copies and were removed) |
| `campus_self_exp_(fire_2020)*` | `fire_student/` |
| `gallup_world_hiinc_06_21.qs` | `gallup_wp/` |
| `oecd_trust_in_ovt_21_23.rds` | `oecd_trust/` |
| `polls_16.RDS`, `polls_20.rds`, `mrp_*`, `lucid_pres_16.rds`, `state_analysis_data.csv`, `football_table.rds`, `five_hundred_k.qs`, `real_solutions_fake_news.rds`, `gss_framing_data.rds`, `butler et al*.RDS`, `cleaned_dfp_covid_econ_2021-02-24.rds`, `roper_31120363_long.rds` | `class_examples/` |
| `econ and presidential vote.pdf` | `pdf_pen/` |
| `thomas_wood__cv.pdf` | `docs/` |
| `reuters_dnr_2022.rds`, `president_primary_polls_historical.csv` | removed (identical to `reuters_dnr/` and `538_polls/` copies) |
