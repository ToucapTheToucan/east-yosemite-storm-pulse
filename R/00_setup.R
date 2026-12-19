# ============================================================
# 00_setup.R
# Purpose: Load packages, import raw data, and create cleaned
#          precipitation and discharge objects for later phases.
# Inputs:  data/OstranderLakePrecipData_repaired.csv
#          data/HappyIslesDischargeData.csv
#          data/HappyIsles_Top5_Runoff_Ratios.csv
#          data/event.csv (precip. data for selected storm 182)
# Outputs: In-memory cleaned objects used by later scripts.
# ============================================================

library(readr)
library(dplyr)
library(lubridate)

precip_raw <- read_csv(
  "data/OstranderLakePrecipData_repaired.csv",
  show_col_types = FALSE
)

discharge_raw <- read_csv(
  "data/HappyIslesDischargeData.csv",
  show_col_types = FALSE
)

runoff_ratios_raw <- read_csv(
  "data/HappyIsles_Top5_Runoff_Ratios.csv",
  show_col_types = FALSE
)

event <- read_csv(
  "data/event.csv",
  show_col_types = FALSE
)

precip_clean <- precip_raw %>%
  transmute(
    station = station,
    time_utc = mdy_hm(DateTime, tz = "UTC"),
    precip_in = `Precipitation (In.)`
  ) %>%
  arrange(time_utc)

discharge_check <- discharge_raw %>%
  transmute(
    time_utc = with_tz(time, tzone = "UTC"),
    discharge_cfs = Discharge_cfs
  ) %>%
  arrange(time_utc)