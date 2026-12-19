# ============================================================
# 07_quarto_report.R
# Purpose: Load processed outputs used by index.qmd and construct
#          the formatted metrics table for the Quarto report.
# Inputs:  outputs/report_metrics.csv
#          outputs/network_pulse_frame.csv
#          data/analysis_window.csv
#          data/event_with_effective_precipitation.csv
#          data/HI_synthetic_streams_final.gpkg
#          data/Gage_Outlet.gpkg
# Outputs: Objects used by index.qmd, including metrics_report.
# ============================================================

library(readr)
library(dplyr)
library(lubridate)
library(sf)

metrics <- read_csv(
  "outputs/report_metrics.csv",
  show_col_types = FALSE
)

analysis_window_q <- read_csv(
  "data/analysis_window.csv",
  col_types = cols(
    time = col_datetime()
  ),
  show_col_types = FALSE
)

event_effective_q <- read_csv(
  "data/event_with_effective_precipitation.csv",
  col_types = cols(
    time_utc = col_datetime()
  ),
  show_col_types = FALSE
)

reach_pulse_q <- read_csv(
  "outputs/network_pulse_frame.csv",
  col_types = cols(
    time = col_datetime()
  ),
  show_col_types = FALSE
)

streams_q <- st_read(
  "data/HI_synthetic_streams_final.gpkg",
  quiet = TRUE
)

gage_q <- st_read(
  "data/Gage_Outlet.gpkg",
  quiet = TRUE
)

# Use the first row of the one-row metrics table
m <- metrics[1, ]

# Formatting helpers
fmt_date <- function(x) {
  format(
    as.POSIXct(x, tz = "UTC"),
    "%Y-%m-%d %H:%M UTC"
  )
}

fmt_number <- function(x, digits = 2) {
  formatC(
    as.numeric(x),
    format = "f",
    digits = digits,
    big.mark = ","
  )
}

fmt_integer <- function(x) {
  formatC(
    as.numeric(x),
    format = "f",
    digits = 0,
    big.mark = ","
  )
}

fmt_range <- function(x, digits = 1, suffix = "") {
  paste0(
    formatC(min(x, na.rm = TRUE), format = "f", digits = digits),
    "–",
    formatC(max(x, na.rm = TRUE), format = "f", digits = digits),
    suffix
  )
}

metrics_report <- tibble::tribble(
  ~Section, ~Metric, ~Value,
  
  "Storm and data",
  "Storm start",
  fmt_date(m$storm_start_utc),
  
  "Storm and data",
  "Storm end",
  fmt_date(m$storm_end_utc),
  
  "Storm and data",
  "Elapsed storm duration",
  paste0(m$elapsed_storm_hours, " hours"),
  
  "Storm and data",
  "Hourly precipitation records",
  fmt_integer(m$hourly_precipitation_records),
  
  "Storm and data",
  "Time zone",
  m$time_zone,
  
  "Storm and data",
  "Precipitation units",
  m$precipitation_units,
  
  "Storm and data",
  "Discharge units",
  m$discharge_units,
  
  "Storm and data",
  "Missing precipitation values",
  fmt_integer(m$precipitation_missing_values),
  
  "Storm and data",
  "Missing discharge values",
  fmt_integer(m$discharge_missing_values),
  
  "Storm and data",
  "Baseflow separation",
  "Not performed for Event 182",
  
  "Effective precipitation",
  "Runoff coefficient",
  fmt_number(m$runoff_coefficient, 2),
  
  "Effective precipitation",
  "Total precipitation",
  paste0(fmt_number(m$total_precipitation_mm, 3), " mm"),
  
  "Effective precipitation",
  "Total effective precipitation",
  paste0(fmt_number(m$total_effective_precipitation_mm, 3), " mm"),
  
  "Effective precipitation",
  "Maximum effective precipitation",
  paste0(fmt_number(m$maximum_effective_precipitation_mm, 2), " mm"),
  
  "Effective precipitation",
  "Maximum effective precipitation time",
  fmt_date(m$maximum_effective_precipitation_time_utc),
  
  "Hydrograph results",
  "Peak observed discharge",
  paste0(fmt_number(m$peak_discharge_m3s, 1), " m³/s"),
  
  "Hydrograph results",
  "Peak discharge time",
  fmt_date(m$peak_discharge_time_utc),
  
  "Hydrograph results",
  "Observed total event discharge volume",
  paste0(fmt_integer(m$total_event_discharge_volume_m3), " m³"),
  
  "Hydrograph results",
  "Direct runoff volume",
  "Not calculated for Event 182",
  
  "Basin and network",
  "Coordinate reference system",
  "NAD83 / UTM Zone 11N (EPSG:26911)",
  
  "Basin and network",
  "Number of reaches",
  fmt_integer(m$number_of_reaches),
  
  "Basin and network",
  "Strahler-order range",
  paste0(
    m$minimum_strahler_order,
    "–",
    m$maximum_strahler_order
  ),
  
  "Basin and network",
  "Reach-length range",
  paste0(
    fmt_number(m$minimum_reach_length_m, 1),
    "–",
    fmt_number(m$maximum_reach_length_m, 1),
    " m"
  ),
  
  "Basin and network",
  "Gage-adjacent reach",
  "reach_id 2540",
  
  "Basin and network",
  "Headwater reaches",
  fmt_integer(3988),
  
  "Basin and network",
  "Longest cumulative travel time",
  paste0(
    fmt_number(m$longest_cumulative_travel_time_hr, 1),
    " hours"
  ),
  
  "Routing",
  "Travel-time coefficient",
  paste0(
    formatC(
      m$effective_travel_time_coefficient_hr_per_m,
      format = "f",
      digits = 10
    ),
    " hr/m"
  ),
  
  "Routing",
  "Routing formula",
  "travel time = α × reach length",
  
  "Routing",
  "Source-time rule",
  "source time = display time − cumulative travel time",
  
  "Routing",
  "Interpolation",
  "Linear interpolation",
  
  "Routing",
  "Physical velocity",
  "Not measured or claimed"
)
