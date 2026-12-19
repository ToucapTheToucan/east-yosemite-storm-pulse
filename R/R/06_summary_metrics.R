# ============================================================
# 06_summary_metrics.R
# Purpose: Validate the final report metrics and provide a compact
#          summary object for the Quarto report.
# Inputs:  outputs/report_metrics.csv
# Outputs: outputs/report_metrics.csv validation and report_metrics
#          object in the current R session.
# Note:    The detailed metric calculation was completed during the
#          verified analysis workflow. This script validates the saved
#          final metrics rather than recreating them from console state.
# ============================================================

library(readr)
library(dplyr)

report_metrics <- read_csv(
  "outputs/report_metrics.csv",
  show_col_types = FALSE
)

required_fields <- c(
  "storm_start_utc",
  "storm_end_utc",
  "total_precipitation_mm",
  "total_effective_precipitation_mm",
  "peak_discharge_m3s",
  "peak_discharge_time_utc",
  "number_of_reaches",
  "longest_cumulative_travel_time_hr"
)

missing_fields <- setdiff(required_fields, names(report_metrics))

if (length(missing_fields) > 0) {
  stop(
    "The metrics file is missing required fields: ",
    paste(missing_fields, collapse = ", ")
  )
}

stopifnot(nrow(report_metrics) == 1)

report_metrics
