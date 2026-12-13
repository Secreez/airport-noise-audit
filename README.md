# Airport Noise Data Audit

Which traffic year is behind each airport noise map in the 2022 reporting
round of the EU Environmental Noise Directive (END)? This project matches the
movements reported for every major-airport noise map (EEA) against independent
EUROCONTROL traffic for 2019–2023 and assigns each airport a **traffic level**
(normal, COVID, unclear) and a **noise offset ΔL** in dB.

Project for *Spatial Analysis and Modelling* (WS2026/27), University of Salzburg.

## Result (±10 % tolerance)

| Level | Airports | Mean ΔL |
|---|---|---|
| normal (2019 / 2022–23) | 36 | 0.0 dB |
| COVID (2020–21) | 23 | −2.6 dB |
| not distinguishable | 2 | 0.0 dB |
| unclear | 6 | −0.6 dB |

Exposure figures from the 2022 round are only comparable within one level.

![Traffic level of each 2022-round airport noise map](figures/map_levels.png)

## Reproduce

1. Download the input data into `data/raw/` as listed in
   [DATA_SOURCES.md](DATA_SOURCES.md). The raw data are not included
   (EUROCONTROL terms of use).
2. Run from the repository root:

   ```bash
   Rscript R/audit.R          # -> data/processed/audit_table.csv, sensitivity.csv, missing_major.csv
   Rscript R/map.R            # -> figures/map_levels.png, dl_levels.png
   Rscript R/check_release.R  # optional cross-check of two EUROCONTROL releases
   quarto render proposal.qmd # needs the PrettyPDF extension in _extensions/
   ```

R packages used: readxl, dplyr, tidyr, readr, sf, ggplot2, ggrepel, rnaturalearthdata.

## Files

| Path | Content |
|---|---|
| `R/` | analysis scripts |
| `data/processed/` | derived results (yearly totals per airport, levels, ΔL) |
| `figures/` | map, ΔL plot, concept figure |
| `proposal.qmd`, `refs.bib`, `apa.csl` | project proposal |

## Licences and attribution

Code: MIT (see `LICENSE`). Noise exposure data: © European Environment Agency
(EEA), CC BY 4.0. Air traffic data: source EUROCONTROL Performance Review Unit,
used for non-commercial research; only derived yearly totals are published
here. Airport coordinates: OurAirports (public domain). Report template:
[PrettyPDF](https://github.com/nrennie/PrettyPDF) (CC0), Ubuntu font (Ubuntu
Font Licence). Citation style: APA CSL (CC BY-SA 3.0).
