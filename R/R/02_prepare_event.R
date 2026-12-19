# ============================================================
# 02_prepare_event.R
# Purpose: Validate the selected event and create the 86-hour
#          hourly analysis window.
# Inputs:  Cleaned objects created by 00_setup.R.
# Outputs: data/analysis_window.csv
# ============================================================

library(dplyr)
library(lubridate)

if (is.character(event$time_utc)) {
  event$time_utc <- ymd_hms(event$time_utc, tz = "UTC")
}

event_start <- min(event$time_utc)
event_end <- max(event$time_utc)

discharge_event <- discharge_check %>%
  filter(time_utc >= event_start, time_utc <= event_end) %>%
  mutate(
    discharge_m3s = discharge_cfs * 0.0283168466
  )

event %>%
  summarise(
    rows = n(),
    start_time = min(time_utc),
    end_time = max(time_utc),
    missing_precip = sum(is.na(precip_mm)),
    duplicate_times = sum(duplicated(time_utc))
  )

event %>%
  arrange(time_utc) %>%
  summarise(
    minimum_precip_interval_hours =
      min(as.numeric(diff(time_utc), units = "hours")),
    maximum_precip_interval_hours =
      max(as.numeric(diff(time_utc), units = "hours"))
  )

discharge_event %>%
  summarise(
    rows = n(),
    start_time = min(time_utc),
    end_time = max(time_utc),
    missing_discharge = sum(is.na(discharge_m3s)),
    duplicate_times = sum(duplicated(time_utc))
  )

discharge_event %>%
  arrange(time_utc) %>%
  summarise(
    minimum_interval_minutes =
      min(as.numeric(diff(time_utc), units = "mins")),
    maximum_interval_minutes =
      max(as.numeric(diff(time_utc), units = "mins"))
  )

analysis_start <- min(event$time_utc) - hours(12)
analysis_end <- max(event$time_utc) + hours(48)

discharge_analysis <- discharge_check %>%
  filter(
    time_utc >= analysis_start,
    time_utc < analysis_end
  ) %>%
  mutate(
    time = floor_date(time_utc, unit = "hour"),
    discharge_m3s = discharge_cfs * 0.0283168466
  ) %>%
  group_by(time) %>%
  summarise(
    discharge_m3s = mean(discharge_m3s, na.rm = TRUE),
    discharge_15min_observations = n(),
    .groups = "drop"
  )

precip_analysis <- event %>%
  transmute(
    time = time_utc,
    precip_mm,
    precip_repaired
  )

analysis_window <- discharge_analysis %>%
  left_join(precip_analysis, by = "time") %>%
  mutate(
    precip_mm = coalesce(precip_mm, 0)
  ) %>%
  arrange(time)

write_csv(
  analysis_window,
  "data/analysis_window.csv"
)

analysis_window %>%
  summarise(
    rows = n(),
    start_time = min(time),
    end_time = max(time),
    missing_precip = sum(is.na(precip_mm)),
    missing_discharge = sum(is.na(discharge_m3s)),
    duplicate_times = sum(duplicated(time))
  )

glimpse(analysis_window)

analysis_window <- analysis_window %>%
  mutate(
    precip_repaired = coalesce(precip_repaired, FALSE)
  )

write_csv(
  analysis_window,
  "data/analysis_window.csv"
)

library(ggplot2)

ggplot(analysis_window, aes(x = time, y = precip_mm)) +
  geom_col(fill = "steelblue") +
  labs(
    title = "Hourly Precipitation",
    x = "Time (UTC)",
    y = "Precipitation (mm)"
  ) +
  theme_minimal()

ggplot(analysis_window, aes(x = time, y = discharge_m3s)) +
  geom_line(color = "firebrick", linewidth = 1) +
  labs(
    title = "Hourly Mean Discharge",
    x = "Time (UTC)",
    y = "Discharge (m³/s)"
  ) +
  theme_minimal()

table(analysis_window$discharge_15min_observations)

analysis_window %>%
  filter(discharge_15min_observations != 4)

problem_hour <- analysis_window %>%
  filter(discharge_15min_observations != 4) %>%
  pull(time)

if (length(problem_hour) > 0) {
  discharge_event %>%
    filter(
      time_utc >= min(problem_hour),
      time_utc < min(problem_hour) + hours(1)
    ) %>%
    select(time_utc, discharge_cfs, discharge_m3s)
} else {
  message("No hourly discharge bins are missing observations.")
}

analysis_window <- analysis_window %>%
  mutate(
    precip_repaired = coalesce(precip_repaired, FALSE)
  )

write_csv(
  analysis_window,
  "data/analysis_window.csv"
)

analysis_window %>%
  summarise(
    rows = n(),
    missing_precip = sum(is.na(precip_mm)),
    missing_discharge = sum(is.na(discharge_m3s)),
    repaired_rows = sum(precip_repaired)
  )

