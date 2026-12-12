# Data sources

**Decision:** no raw or processed data are published in this repository.
The EUROCONTROL terms of use do not allow redistributing modified data, so for
consistency the same rule is applied to all sources, including the CC BY 4.0
licensed EEA data. The code, the report and derived results (aggregated
statistics, tables, figures) are published; the input data must be downloaded
from the original providers.

Download each file from the link below and save it under `data/raw/` with its
**original file name** (as listed). The scripts then reproduce all results.

## Used in the analysis

| # | File (`data/raw/`) | Dataset | Provider | Version / reference year | Link | License | Downloaded |
|---|---|---|---|---|---|---|---|
| 1 | `Summary_END_2022_cutoff241118_v4.xlsx` | Reported data on noise exposure covered by Directive 2002/49/EC, 2022, November 2024 | European Environment Agency (EEA) | Round 4, ref. year 2021, published 2025-08-05, ID `eea_t_noise-exposure-2022_p_2021_v02_r00` | <https://sdi.eea.europa.eu/data/1c483f43-1227-4068-a365-ecae6c293f87> | CC BY 4.0 | 2026-10-24 |
| 2 | `airport_traffic_2019.csv` … `airport_traffic_2023.csv` (5 files) | Airport traffic: daily IFR arrivals and departures by airport, one file per year | EUROCONTROL Performance Review Unit | 2019–2023 | `https://www.eurocontrol.int/performance/data/download/csv/airport_traffic_<year>.csv` | EUROCONTROL terms (non-commercial, attribution, no modification) | 2026-10-24 |
| 3 | `Airport_Traffic.xlsx` | Airport traffic, all years in one file (sheet `DATA`) | EUROCONTROL Performance Review Unit | V1.0, released 2026-12-04 | <https://ansperformance.eu/reference/dataset/airport-traffic/> | as #2 | 2026-12-09 |
| 4 | `airports.csv` | Airport list with coordinates (`ident` = ICAO), used for the map | OurAirports | snapshot of download day | <https://ourairports.com/data/> | Public domain | 2026-12-09 |

\#3 is only used by `R/check_release.R` as a cross-check. Its header says
"Period Start 01 January 2019", but the `DATA` sheet starts on 2020-01-01, so it
cannot replace the yearly files (2019 is the reference year). For 2020–2023,
1,321 of 1,507 airport-year totals of `FLT_TOT_1` are identical to the yearly
CSVs; 185 exist only in the xlsx (airports added to the dataset later) and one
was revised (EBAW 2022, −0.13 %). None of the 67 audited airports is affected.

### Checksums (SHA-256)

| File | SHA-256 |
|---|---|
| `Summary_END_2022_cutoff241118_v4.xlsx` | `77331665ea8e550833346dd2dde0e14fa0bcd68a1dc06ecab420d46963b83505` |
| `airports.csv` | `f936b228812bb74ade92d0e07e9d1a2ebd45ace1840d366035c032eefc961801` |
| `Airport_Traffic.xlsx` | `e0db4360f948cc3beb42ad3126a2c84f2fa353732be0a06b1b48bbe6db84b3fc` |

## Not used

| File | Dataset | Provider | Link | Downloaded | Status |
|---|---|---|---|---|---|
| `Summary_END_2017_240628_v3.xlsx` | EEA noise exposure, 2017, July 2024 (Round 3, ref. year 2016, ID `eea_t_noise-exposure-2017_p_2016_v01_r01`) | EEA | <https://sdi.eea.europa.eu/catalogue/datahub/api/records/2739ed5f-8fb1-4559-8367-1c154b3097a7> | 2026-10-24 | outside project scope |
| `airport_traffic_2016.csv` | EUROCONTROL airport traffic 2016 | EUROCONTROL PRU | <https://www.eurocontrol.int/performance/data/download/csv/airport_traffic_2016.csv> | 2026-10-24 | belongs to Round 3 |

## Notes

- **EEA file:** only the sheet `MAir_Data` (major airports) is used.
- **EUROCONTROL files:** `FLT_TOT_1` = total
  IFR movements (arrivals + departures) per airport and day, source:
  **Network Manager**. The `_2` columns come from airport operators and are
  missing for some airports, so `_1` is used for consistency. Metadata:
  <https://ansperformance.eu/reference/dataset/airport-traffic/>
- **EUROCONTROL terms of use** (<https://ansperformance.eu/about/disclaimer/>):
  copying allowed with EUROCONTROL named as source and for non-commercial use
  only; the information may not be modified without written permission. Raw and
  cleaned EUROCONTROL files are therefore **not redistributed** here; only
  derived results (yearly totals per airport) appear in the report.
- **Do not use** the superseded EEA file "2022, July 2024".
- **Data cut-off (2022 round):** the dataset README says submissions until
  16/11/2024 (file name: cutoff 18/11/2024), while the metadata text says
  16/04/2024. The November file is used.

## Attribution

Noise exposure data: © European Environment Agency (EEA), licensed under
CC BY 4.0. Airport coordinates: OurAirports (public domain). Air traffic data: © EUROCONTROL, source EUROCONTROL Performance
Review Unit, used for non-commercial research.