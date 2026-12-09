# Audit: what traffic level is behind each airport's 2022-round noise map?
#
# Every END noise map for a major airport reports the number of movements it
# was calculated with. We compare that number with the real yearly IFR traffic
# from EUROCONTROL (2019-2023). If it matches 2020/21, the map used COVID-year
# traffic; if it matches 2019/2022/2023, it used "normal" traffic.
#
# Inputs  (data/raw/, see DATA_SOURCES.md):
#   Summary_END_2022_cutoff241118_v4.xlsx   (EEA, sheet MAir_Data)
#   airport_traffic_2019.csv ... _2023.csv  (EUROCONTROL PRU, daily per airport)
# Outputs (output/):
#   audit_table.csv     one row per airport: reported, actual, level, Delta L
#   sensitivity.csv     group counts for tolerance x IFR offset
#   missing_major.csv   EUROCONTROL airports > 50,000 IFR movements in 2019
#                       that are not in the EEA major-airport list
#                       (eea_country = TRUE: the country reports to the EEA)

library(readxl)
library(dplyr)
library(tidyr)
library(readr)

years    <- 2019:2023
covid    <- c(2020, 2021)
min_drop <- 0.20 # own COVID drop below this -> years too close to separate

dir.create("output", showWarnings = FALSE)

# 1. EEA: reported movements per major airport ---------------------------------
eea <- read_excel("data/raw/Summary_END_2022_cutoff241118_v4.xlsx",
  sheet = "MAir_Data", skip = 5, col_names = FALSE,
  .name_repair = "minimal"
)[, 1:5]
names(eea) <- c("country", "eu", "icao", "mov_reported", "airport")
eea_all <- eea # full list incl. "No Major Airport" rows, for the coverage check

eea <- eea |>
  filter(nchar(icao) == 4) |> # drop "No Major Airport ..." rows
  mutate(
    mov_reported = suppressWarnings(as.numeric(mov_reported)), # text -> NA
    mov_reported = if_else(mov_reported < 0, NA_real_, mov_reported) # -2 = missing
  ) |>
  filter(!is.na(mov_reported))

# 2. EUROCONTROL: daily -> yearly total per airport ----------------------------
# FLT_TOT_1 = IFR arrivals + departures (Network Manager). Read as text and
# strip spaces, so a value like "1 422" can't break the sum.
traffic <- read_csv(sprintf("data/raw/airport_traffic_%d.csv", years),
  col_types = cols(.default = col_character())
) |>
  mutate(
    year = as.integer(YEAR),
    flt  = as.numeric(gsub("\\s", "", FLT_TOT_1))
  ) |>
  group_by(icao = APT_ICAO, year) |>
  summarise(
    mov_actual = sum(flt, na.rm = TRUE),
    n_days     = n_distinct(FLT_DATE),
    apt_name   = first(APT_NAME),
    state      = first(STATE_NAME),
    .groups    = "drop"
  ) |>
  # flag airport-years with gaps (2020 is a leap year)
  mutate(days_full = n_days >= if_else(year %% 4 == 0, 366, 365))

# 3. Join + log what doesn't match ---------------------------------------------
no_traffic <- setdiff(eea$icao, traffic$icao)
cat("EEA major airports:", nrow(eea),
    "| without EUROCONTROL data:", length(no_traffic),
    if (length(no_traffic)) paste0("(", paste(no_traffic, collapse = ", "), ")"), "\n")

# listed by EEA but no movements reported (-2): not auditable
no_report <- setdiff(eea_all$icao[nchar(eea_all$icao) == 4], eea$icao)
cat("Listed by EEA without reported movements:", paste(no_report, collapse = ", "), "\n")

# > 50,000 IFR movements in 2019 but not in the EEA list at all
missing_major <- traffic |>
  filter(year == 2019, mov_actual > 50000, !icao %in% eea_all$icao) |>
  mutate(eea_country = recode(state, "Türkiye" = "Turkey") %in% eea_all$country) |>
  select(icao, apt_name, state, eea_country, N2019 = mov_actual) |>
  arrange(desc(eea_country), state, desc(N2019))
cat("Airports > 50,000 IFR movements (2019) missing from the EEA list:",
    sum(missing_major$eea_country), "in EEA countries,",
    sum(!missing_major$eea_country), "elsewhere\n")
write_csv(missing_major, "output/missing_major.csv")

gaps <- traffic |> filter(icao %in% eea$icao, !days_full)
cat("Audited airport-years with missing days:", nrow(gaps), "\n")
print(gaps |> select(icao, year, n_days), n = Inf)

# per airport: N2019, N2021 and its own COVID drop
ref <- traffic |>
  filter(year %in% c(2019, 2021)) |>
  select(icao, year, mov_actual) |>
  pivot_wider(names_from = year, values_from = mov_actual, names_prefix = "N") |>
  mutate(covid_drop = 1 - N2021 / N2019)

# 4.+5. Match -> level (function, so the sensitivity run reuses it) ------------
classify <- function(tol, ifr_offset) {
  eea |>
    inner_join(traffic, by = "icao") |>
    mutate(
      # dividing by (1 + offset) removes the assumed non-IFR share
      dev   = abs(mov_reported / (1 + ifr_offset) / mov_actual - 1),
      match = dev <= tol
    ) |>
    group_by(icao, airport, country, mov_reported) |>
    summarise(
      match_covid  = any(match & year %in% covid),
      match_normal = any(match & !year %in% covid),
      closest_year = year[which.min(dev)],
      closest_dev  = min(dev),
      .groups = "drop"
    ) |>
    left_join(ref, by = "icao") |>
    mutate(level = case_when(
      match_covid & match_normal & covid_drop < min_drop ~ "not distinguishable",
      match_covid & match_normal ~ "unclear",
      match_covid  ~ "COVID",
      match_normal ~ "normal",
      TRUE         ~ "unclear"
    ))
}

# 6. Main run: +/-10 %, no IFR offset, plus Delta L ----------------------------
audit <- classify(tol = 0.10, ifr_offset = 0) |>
  mutate(
    # traffic in the map relative to 2019, in dB (2x flights = +3 dB)
    delta_L = round(10 * log10(mov_reported / N2019), 1),
    covid_drop = round(covid_drop, 3),
    closest_dev = round(closest_dev, 3)
  ) |>
  select(icao, airport, country, mov_reported, N2019, N2021, covid_drop,
         closest_year, closest_dev, level, delta_L) |>
  arrange(level, delta_L)

write_csv(audit, "output/audit_table.csv")

cat("\nLevels (+/-10 %, no IFR offset):\n")
print(count(audit, level))
cat("\nMean Delta L by level (dB):\n")
print(audit |> group_by(level) |> summarise(n = n(), mean_dL = round(mean(delta_L), 1)))

# 7. Sensitivity: tolerance x IFR offset ----------------------------------------
sens <- expand_grid(tol = c(0.10, 0.15), ifr_offset = c(0, 0.05, 0.10)) |>
  rowwise() |>
  mutate(res = list(count(classify(tol, ifr_offset), level))) |>
  unnest(res) |>
  pivot_wider(names_from = level, values_from = n, values_fill = 0)

write_csv(sens, "output/sensitivity.csv")
cat("\nSensitivity:\n")
print(sens)
