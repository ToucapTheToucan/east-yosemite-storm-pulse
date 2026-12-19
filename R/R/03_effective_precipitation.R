# ============================================================
# 03_effective_precipitation.R
# Purpose: Calculate effective precipitation using the basin-wide
#          runoff coefficient of 0.10.
# Inputs:  The selected event object from the preparation workflow.
# Outputs: data/event_with_effective_precipitation.csv
# ============================================================

runoff_ratios_summary <- runoff_ratios_raw %>%
  select(
    event_number,
    precipitation_rank,
    start_time,
    end_time,
    total_precip_in,
    runoff_depth_in,
    runoff_ratio
  )

runoff_coefficient <- 0.10

event_with_effective_precipitation <- event %>%
  mutate(
    runoff_coefficient = runoff_coefficient,
    effective_precipitation_mm =
      runoff_coefficient * precip_mm
  )

effective_precipitation_check <- event_with_effective_precipitation %>%
  summarise(
    total_precip_mm = sum(precip_mm),
    total_effective_precip_mm =
      sum(effective_precipitation_mm),
    maximum_effective_precip_mm =
      max(effective_precipitation_mm),
    maximum_effective_precip_time =
      time_utc[which.max(effective_precipitation_mm)],
    negative_values =
      sum(effective_precipitation_mm < 0),
    exceeds_precipitation =
      sum(effective_precipitation_mm > precip_mm)
  )

write_csv(
  event_with_effective_precipitation,
  "data/event_with_effective_precipitation.csv"
)

event_with_effective_precipitation %>%
  summarise(
    coefficient = first(runoff_coefficient),
    total_precip_mm = round(sum(precip_mm), 3),
    total_effective_precip_mm =
      round(sum(effective_precipitation_mm), 3),
    maximum_effective_precip_mm =
      round(max(effective_precipitation_mm), 3),
    maximum_effective_precip_time =
      time_utc[which.max(effective_precipitation_mm)],
    negative_values =
      sum(effective_precipitation_mm < 0),
    exceeds_precipitation =
      sum(effective_precipitation_mm > precip_mm)
  )

runoff_ratios_summary
effective_precipitation_check
