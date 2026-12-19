# ============================================================
# 01_select_storm.R
# Purpose: Record and validate the selected storm event after the
#          12-hour dry-period and 48-hour maximum-duration rules
#          were applied to the event catalogue.
# Inputs:  data/event.csv
# Outputs: data/event.csv (validated selected event)
# Note:    Event 182 was selected in the completed event-selection
#          workflow. This script preserves and validates that result.
# ============================================================

library(readr)
library(dplyr)
library(lubridate)

event <- read_csv(
  "data/event.csv",
  col_types = cols(
    time_utc = col_datetime()
  ),
  show_col_types = FALSE
) %>%
  mutate(
    time_utc = with_tz(time_utc, tzone = "UTC")
  ) %>%
  arrange(time_utc)

event_summary <- event %>%
  summarise(
    rows = n(),
    start_time = min(time_utc),
    end_time = max(time_utc),
    event_hours = as.numeric(
      difftime(end_time, start_time, units = "hours")
    ),
    missing_precip = sum(is.na(precip_mm)),
    duplicate_times = sum(duplicated(time_utc))
  )

stopifnot(
  event_summary$event_hours <= 48,
  event_summary$duplicate_times == 0,
  event_summary$missing_precip == 0
)

write_csv(event, "data/event.csv")

event_summary
