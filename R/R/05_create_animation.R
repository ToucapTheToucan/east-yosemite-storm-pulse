# ============================================================
# 05_create_animation.R
# Purpose: Create the final exact-hour network, hydrograph, and
#          precipitation GIFs and combine them into one animation.
# Inputs:  prepared CSVs, final GeoPackages, and local routed pulse table
# Outputs: final GIF files in outputs/
# ============================================================

library(readr)
library(dplyr)
library(ggplot2)
library(sf)
library(gganimate)
library(gifski)
library(magick)

dir.create("outputs", showWarnings = FALSE, recursive = TRUE)

analysis_window <- read_csv(
  "data/analysis_window.csv",
  col_types = cols(time = col_datetime()),
  show_col_types = FALSE
)

event_effective <- read_csv(
  "data/event_with_effective_precipitation.csv",
  col_types = cols(time_utc = col_datetime()),
  show_col_types = FALSE
)

reach_pulse <- read_csv(
  "outputs/reach_pulse_table.csv",
  col_types = cols(
    time = col_datetime(),
    source_time = col_datetime()
  ),
  show_col_types = FALSE
)

streams <- st_read(
  "data/HI_synthetic_streams_final.gpkg",
  quiet = TRUE
)

gage <- st_read(
  "data/Gage_Outlet.gpkg",
  quiet = TRUE
)

gage <- st_transform(gage, st_crs(streams))

animation_times <- analysis_window %>%
  select(time, precip_mm, discharge_m3s) %>%
  left_join(
    event_effective %>%
      transmute(
        time = time_utc,
        effective_precipitation_mm
      ),
    by = "time"
  ) %>%
  mutate(
    effective_precipitation_mm =
      coalesce(effective_precipitation_mm, 0),
    time_label = factor(
      format(time, "%Y-%m-%d %H:%M UTC"),
      levels = format(
        sort(unique(time)),
        "%Y-%m-%d %H:%M UTC"
      )
    )
  ) %>%
  arrange(time)

time_levels <- levels(animation_times$time_label)

# ------------------------------------------------------------
# Network animation
# ------------------------------------------------------------

pulse_colors <- c(
  "No pulse" = "#D9D9D9",
  "0–0.25 mm" = "#9ECAE1",
  "0.25–0.50 mm" = "#6BAED6",
  "0.50–0.75 mm" = "#4292C6",
  "0.75–1.00 mm" = "#2171B5",
  ">1.00 mm" = "#54278F"
)

strahler_widths <- c(
  "1" = 0.15, "2" = 0.30, "3" = 0.50, "4" = 0.75,
  "5" = 1.10, "6" = 1.50, "7" = 1.95, "8" = 2.40
)

network_geometry <- streams[c("reach_id", "strahler_order")]

network_animation <- network_geometry %>%
  left_join(
    reach_pulse %>%
      select(time, reach_id, pulse_value, pulse_state),
    by = "reach_id"
  ) %>%
  mutate(
    pulse_bin = case_when(
      pulse_value <= 0 ~ "No pulse",
      pulse_value <= 0.25 ~ "0–0.25 mm",
      pulse_value <= 0.50 ~ "0.25–0.50 mm",
      pulse_value <= 0.75 ~ "0.50–0.75 mm",
      pulse_value <= 1.00 ~ "0.75–1.00 mm",
      TRUE ~ ">1.00 mm"
    ),
    pulse_bin = factor(pulse_bin, levels = names(pulse_colors)),
    strahler_order_factor = factor(strahler_order, levels = 1:8),
    time_label = factor(
      format(time, "%Y-%m-%d %H:%M UTC"),
      levels = time_levels
    )
  )

network_animation_plot <- ggplot(network_animation) +
  geom_sf(
    aes(
      group = reach_id,
      color = pulse_bin,
      linewidth = strahler_order_factor
    ),
    lineend = "round"
  ) +
  geom_sf(
    data = gage,
    aes(shape = "Happy Isles Gage"),
    size = 3.5,
    fill = "gold",
    color = "black",
    stroke = 1
  ) +
  scale_color_manual(
    values = pulse_colors,
    name = "Effective\nprecipitation (mm)"
  ) +
  scale_linewidth_manual(
    values = strahler_widths,
    name = "Strahler\norder"
  ) +
  scale_shape_manual(
    values = c("Happy Isles Gage" = 21),
    name = "Outlet"
  ) +
  labs(
    title = "Storm Pulse Through the East Yosemite Study Watershed",
    subtitle =
      "Happy Isles Bridge Gage — USGS 11264500 | {current_frame}"
  ) +
  theme_void() +
  theme(
    plot.background = element_rect(fill = "white", color = NA),
    legend.position = "right"
  ) +
  transition_manual(time_label)

animate(
  network_animation_plot,
  nframes = length(time_levels),
  fps = 6,
  width = 800,
  height = 560,
  device = "ragg_png",
  renderer = gifski_renderer(
    "outputs/network_pulse_animation_hourly_exact_UPDATED.gif"
  )
)

# ------------------------------------------------------------
# Hydrograph and precipitation animations
# ------------------------------------------------------------

time_marker <- animation_times %>%
  transmute(time_label, xintercept = as.numeric(time))

hydro_static <- animation_times %>%
  select(time, discharge_m3s)

peak_static <- hydro_static %>%
  slice_max(discharge_m3s, n = 1, with_ties = FALSE) %>%
  transmute(
    x = time,
    y = discharge_m3s,
    label = paste0("Peak: ", round(discharge_m3s, 1), " m³/s")
  )

hydrograph_plot <- ggplot() +
  geom_line(
    data = hydro_static,
    aes(time, discharge_m3s),
    color = "firebrick",
    linewidth = 0.9
  ) +
  geom_vline(
    data = time_marker,
    aes(xintercept = xintercept),
    linetype = "dashed"
  ) +
  geom_point(data = peak_static, aes(x, y), size = 2.5) +
  geom_label(
    data = peak_static,
    aes(x, y, label = label),
    vjust = -0.5,
    fill = "white"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.20))) +
  labs(
    title = "Observed Outlet Discharge",
    subtitle =
      "Happy Isles Bridge Gage — USGS 11264500 | {current_frame}",
    x = "Time (UTC)",
    y = "Discharge (m³/s)"
  ) +
  theme_minimal() +
  transition_manual(time_label)

animate(
  hydrograph_plot,
  nframes = length(time_levels),
  fps = 6,
  width = 800,
  height = 350,
  renderer = gifski_renderer(
    "outputs/hydrograph_animation_exact_hour_UPDATED.gif"
  )
)

precip_static <- animation_times %>%
  select(time, precip_mm)

maximum_precip_static <- precip_static %>%
  slice_max(precip_mm, n = 1, with_ties = FALSE) %>%
  transmute(
    x = time,
    y = precip_mm,
    label = paste0("Maximum: ", round(precip_mm, 1), " mm")
  )

precipitation_plot <- ggplot() +
  geom_col(
    data = precip_static,
    aes(time, precip_mm),
    fill = "steelblue"
  ) +
  geom_vline(
    data = time_marker,
    aes(xintercept = xintercept),
    linetype = "dashed"
  ) +
  geom_point(data = maximum_precip_static, aes(x, y), size = 2.5) +
  geom_label(
    data = maximum_precip_static,
    aes(x, y, label = label),
    vjust = -0.5,
    fill = "white"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.25))) +
  labs(
    title = "Hourly Precipitation",
    subtitle = "Ostrander Lake Station OSTC1 | {current_frame}",
    x = "Time (UTC)",
    y = "Precipitation (mm)"
  ) +
  theme_minimal() +
  transition_manual(time_label)

animate(
  precipitation_plot,
  nframes = length(time_levels),
  fps = 6,
  width = 800,
  height = 350,
  renderer = gifski_renderer(
    "outputs/precipitation_animation_exact_hour.gif"
  )
)

# ------------------------------------------------------------
# Combine synchronized GIFs
# ------------------------------------------------------------

network_gif <- image_coalesce(
  image_read("outputs/network_pulse_animation_hourly_exact_UPDATED.gif")
)

hydrograph_gif <- image_coalesce(
  image_read("outputs/hydrograph_animation_exact_hour_UPDATED.gif")
)

precipitation_gif <- image_coalesce(
  image_read("outputs/precipitation_animation_exact_hour.gif")
)

frame_count <- min(
  length(network_gif),
  length(hydrograph_gif),
  length(precipitation_gif)
)

combined_frames <- lapply(seq_len(frame_count), function(i) {
  image_append(
    c(network_gif[i], hydrograph_gif[i], precipitation_gif[i]),
    stack = TRUE
  )
})

combined_gif <- do.call(image_join, combined_frames) %>%
  image_animate(fps = 5, loop = 0, optimize = TRUE)

image_write(
  combined_gif,
  "outputs/storm_pulse_three_panel_animation.gif",
  format = "gif"
)

message("Final three-panel animation written successfully.")
