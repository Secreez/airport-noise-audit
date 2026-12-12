# Cross-check: do the yearly CSVs and the single-file release agree?
#
# EUROCONTROL PRU also publishes Airport_Traffic.xlsx (all years in one file).
# The 2026-12-04 release (V1.0) says "Period Start 01 January 2019" in its
# header, but the DATA sheet starts in 2020. So the audit uses the yearly CSVs,
# and this script checks that both sources give the same yearly totals for
# 2020-2023. Run once; it takes a minute (the sheet has ~870,000 rows).

library(readxl)
library(dplyr)
library(readr)

years <- 2020:2023

xlsx <- read_excel("data/raw/Airport_Traffic.xlsx",
  sheet = "DATA",
  col_types = "text"
) |>
  mutate(year = as.integer(YEAR), flt = as.numeric(gsub("\\s", "", FLT_TOT_1)))

cat("Years in Airport_Traffic.xlsx:", paste(range(xlsx$year), collapse = "-"), "\n")

tot_xlsx <- xlsx |>
  filter(year %in% years) |>
  group_by(icao = APT_ICAO, year) |>
  summarise(xlsx = sum(flt, na.rm = TRUE), .groups = "drop")

tot_csv <- read_csv(sprintf("data/raw/airport_traffic_%d.csv", years),
  col_types = cols(.default = col_character())
) |>
  mutate(year = as.integer(YEAR), flt = as.numeric(gsub("\\s", "", FLT_TOT_1))) |>
  group_by(icao = APT_ICAO, year) |>
  summarise(csv = sum(flt, na.rm = TRUE), .groups = "drop")

cmp <- full_join(tot_xlsx, tot_csv, by = c("icao", "year")) |>
  mutate(status = case_when(
    is.na(csv) ~ "only in xlsx",
    is.na(xlsx) ~ "only in csv",
    xlsx != csv ~ "different",
    TRUE ~ "same"
  ), diff_pct = round(100 * (xlsx / csv - 1), 2))

cat("Airport-years compared:", nrow(cmp), "\n")
print(count(cmp, status))

diffs <- filter(cmp, status != "same")
cat("\nBy year:\n")
print(count(diffs, year, status))
cat("\nLargest relative differences (%):\n")
print(diffs |> filter(status == "different") |> arrange(desc(abs(diff_pct))), n = 10)

# does it touch the 67 audited airports?
eea_icao <- read_csv("data/processed/audit_table.csv", show_col_types = FALSE)$icao
cat("\nAudited airports affected:", sum(diffs$icao %in% eea_icao), "airport-years\n")
print(filter(diffs, icao %in% eea_icao), n = Inf)

dir.create("data/processed", showWarnings = FALSE)
write_csv(diffs, "data/processed/release_diffs.csv")
