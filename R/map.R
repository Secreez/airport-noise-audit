# Map + Delta L figure for the audit result.
#
# Inputs:  data/processed/audit_table.csv (from R/audit.R)
#          data/raw/airports.csv  (OurAirports, public domain; ident = ICAO)
# Outputs: figures/map_levels.png  airports coloured by traffic level
#          figures/dl_levels.png   Delta L per airport, grouped by level

# install.packages(c("sf", "ggplot2", "ggrepel", "rnaturalearthdata"))
library(dplyr)
library(readr)
library(sf)
library(ggplot2)
library(ggrepel)

dir.create("figures", showWarnings = FALSE)

# Okabe-Ito; grey = no clear level. Shape repeats the level (not colour alone).
lv <- c("normal", "COVID", "not distinguishable", "unclear")
cols <- c("#0072B2", "#E69F00", "#BBBBBB", "#999999")
shapes <- c(21, 21, 23, 24)
names(cols) <- names(shapes) <- lv

# 1. Audit table + coordinates
# ------------------------------------------------------------------------------
apt <- read_csv("data/raw/airports.csv", show_col_types = FALSE) |>
  select(icao = ident, iata = iata_code, lat = latitude_deg, lon = longitude_deg)

audit <- read_csv("data/processed/audit_table.csv", show_col_types = FALSE) |>
  left_join(apt, by = "icao") |>
  mutate(
    level = factor(level, levels = lv),
    label = coalesce(iata, icao)
  )

if (any(is.na(audit$lat))) {
  warning("No coordinates for: ", paste(audit$icao[is.na(audit$lat)], collapse = ", "))
}

pts <- audit |>
  filter(!is.na(lat)) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
  st_transform(3035) # ETRS89-LAEA Europe

# 2. Base map: countries, cropped to the airports + margin
# ------------------------------------------------------------------------------
bb <- st_bbox(pts)
pad <- 250000 # m
box <- st_bbox(
  c(
    xmin = bb[["xmin"]] - pad, ymin = bb[["ymin"]] - pad,
    xmax = bb[["xmax"]] + pad, ymax = bb[["ymax"]] + pad
  ),
  crs = st_crs(3035)
)

land <- rnaturalearthdata::countries50 |>
  st_as_sf() |>
  st_make_valid() |>
  st_transform(3035) |>
  st_crop(box)

# 3. Map
# ------------------------------------------------------------------------------
p_map <- ggplot() +
  geom_sf(data = land, fill = "grey94", colour = "white", linewidth = 0.3) +
  geom_sf(
    data = arrange(pts, desc(mov_reported)), # big ones underneath
    aes(fill = level, shape = level, size = mov_reported),
    colour = "grey20", stroke = 0.3
  ) +
  geom_text_repel(
    data = filter(pts, level %in% c("not distinguishable", "unclear")),
    aes(label = label, geometry = geometry), stat = "sf_coordinates",
    size = 2.6, colour = "grey20", min.segment.length = 0, seed = 1,
    box.padding = 0.6, point.padding = 0.4, bg.colour = "white", bg.r = 0.15
  ) +
  scale_fill_manual(values = cols, drop = FALSE, name = "Traffic level of the map") +
  scale_shape_manual(values = shapes, drop = FALSE, name = "Traffic level of the map") +
  scale_size_area(
    max_size = 6, name = "Reported movements",
    labels = scales::label_comma()
  ) +
  coord_sf(
    xlim = c(box[["xmin"]], box[["xmax"]]),
    ylim = c(box[["ymin"]], box[["ymax"]]), expand = FALSE
  ) +
  guides(
    fill = guide_legend(order = 1, override.aes = list(size = 3)),
    shape = guide_legend(order = 1),
    size = guide_legend(order = 2)
  ) +
  labs(caption = "Data: EEA (END 2022, CC BY 4.0); EUROCONTROL PRU; OurAirports. Labels: airports without a clear level.") +
  theme_void(base_size = 9) +
  theme(
    legend.position = "right",
    plot.caption = element_text(colour = "grey40", size = 6.5, hjust = 0),
    panel.border = element_rect(fill = NA, colour = "grey80")
  )

ggsave("figures/map_levels.png", p_map, width = 7, height = 4.3, dpi = 300, bg = "white")

# 4. Delta L by level
# ------------------------------------------------------------------------------
p_dl <- ggplot(audit, aes(x = delta_L, y = level)) +
  geom_vline(xintercept = 0, colour = "grey60", linewidth = 0.4) +
  geom_vline(xintercept = -3, colour = "grey60", linewidth = 0.4, linetype = "dashed") +
  annotate("text",
    x = -3, y = 4.45, label = "half the 2019 traffic (-3 dB)",
    hjust = 1.03, size = 2.6, colour = "grey35"
  ) +
  geom_point(aes(fill = level, shape = level),
    colour = "grey20", stroke = 0.3,
    size = 2.4, position = position_jitter(height = 0.18, width = 0, seed = 1)
  ) +
  scale_fill_manual(values = cols, guide = "none") +
  scale_shape_manual(values = shapes, guide = "none") +
  scale_y_discrete(
    limits = rev(lv),
    labels = function(x) paste0(x, " (n = ", table(audit$level)[x], ")")
  ) +
  labs(
    x = expression(Delta * L ~ "= 10 log"[10] * "(reported / 2019 traffic)  [dB]"),
    y = NULL
  ) +
  theme_minimal(base_size = 9) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank()
  )

ggsave("figures/dl_levels.png", p_dl, width = 6.5, height = 2.6, dpi = 300, bg = "white")

cat("Written: figures/map_levels.png, figures/dl_levels.png\n")
