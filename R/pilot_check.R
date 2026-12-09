# Pilot check: what traffic level is behind each airport's 2022-round noise map?
#
# Idea: every noise map reports the number of flights ("movements") it was
# calculated with. Therefore, compare that number with the real yearly traffic from
# EUROCONTROL. If it matches 2020/2021, the map used COVID-year traffic; if it
# matches 2019 or 2022/2023, it used "normal" (pre-COVID-like) traffic.

# install.packages("readxl")
# install.packages("dplyr")
# install.packages("readr")

library(readxl)
library(dplyr)
library(readr)

years <- 2019:2023 # time period for eurocontrol
covid <- c(2020, 2021) # COVID-level traffic
tolerance <- 0.10 # reported value within +/- 10% of a year's total
ifr_offset <- 0 # sensitivity: careful! 0.05 and 0.10 (IFR-only undercount)

# 1. EEA: reported movements per major airport (sheet MAir_Data, 2022 round)
eea <- read_excel("data/raw/Summary_END_2022_cutoff241118_v4.xlsx",
  sheet = "MAir_Data", skip = 5, col_names = FALSE,
  .name_repair = "minimal"
)[, 1:5]
names(eea) <- c("country", "eu", "icao", "mov_reported", "airport")

eea <- eea |>
  # Real airports have a 4-letter ICAO code; countries without a major airport
  # have the text "No Major Airport > 50 000 movements per year" there instead.
  filter(nchar(icao) == 4) |> # drop "No Major Airport" rows
  mutate(
    # Text values ("Not applicable") become NA; warnings about that are expected.
    mov_reported = suppressWarnings(as.numeric(mov_reported)),
    # -2 is the EEA code for "not reported" -> treat as missing.
    mov_reported = if_else(mov_reported < 0, NA_real_, mov_reported)
  ) |> # -2 = missing
  filter(!is.na(mov_reported))

# 2. EUROCONTROL: read_csv() reads several files at once and stacks them
# read_csv() reads several files at once and stacks them (same columns).
# The files are daily, so add up the days to one total per airport and year.
# FLT_TOT_1 = IFR arrivals + departures (source: Network Manager).
traffic <- read_csv(sprintf("data/raw/airport_traffic_%d.csv", years),
  show_col_types = FALSE
) |>
  group_by(icao = APT_ICAO, year = as.integer(YEAR)) |>
  summarise(mov_actual = sum(FLT_TOT_1, na.rm = TRUE), .groups = "drop")


# 3. Which years match within the tolerance? -> Traffic level per airport
pilot <- eea |>
  # One row per airport AND candidate year (each airport appears 5 times).
  # inner_join drops airports that EUROCONTROL doesn't cover.
  inner_join(traffic, by = "icao") |>
  mutate(
    # Relative deviation between reported and real traffic, e.g.
    # reported 110,000 vs real 100,000 -> |1.10 - 1| = 0.10 (10% off).
    # Dividing by (1 + ifr_offset) first "removes" the assumed VFR extra.
    dev = abs(mov_reported / (1 + ifr_offset) / mov_actual - 1),
    match = dev <= tolerance # TRUE if this year is within the tolerance
  ) |>
  # Back to one row per airport: summarise its 5 year-rows.
  group_by(icao, airport, country, mov_reported) |>
  summarise(
    match_covid = any(match & year %in% covid),
    match_normal = any(match & !year %in% covid),
    closest_year = year[which.min(dev)],
    .groups = "drop"
  ) |>
  # case_when checks top to bottom; the first TRUE condition wins.
  mutate(level = case_when(
    match_covid & match_normal ~ "ambiguous",
    match_covid ~ "COVID level (2020-21)",
    match_normal ~ "pre-COVID level (2019 / 2022-23)",
    TRUE ~ "no year matches"
  ))

# 4. Sum
cat("The Airports with reported traffic:", nrow(eea), "\n")
print(count(pilot, level))
