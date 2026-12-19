# Storm Pulse Through the East Yosemite Study Watershed

This project evaluates the response of the East Yosemite Study Watershed in California to a selected storm event using observed precipitation, observed discharge, a synthetic stream network, calculated effective precipitation, and length-based pulse routing.

## Archived release

The finalized version of this project is archived on Zenodo:

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25419131.svg)](https://doi.org/10.5281/zenodo.25419131)

- Zenodo record: https://zenodo.org/records/25419131
- Version: v1.0.0

## Study event

- Storm period: 2021-10-24 12:00 UTC to 2021-10-25 14:00 UTC
- Duration: 26 hours
- Precipitation station: OSTC1, Ostrander Lake
- Discharge gage: Happy Isles Bridge, USGS 11264500
- Analysis window: 86 hourly observations
- Runoff coefficient: 0.10

## Main results

- Total precipitation: 128.778 mm
- Maximum hourly precipitation: 12.7 mm
- Peak observed discharge: 68.1 m³/s
- Observed rainfall-to-discharge lag: 10 hours
- Synthetic network reaches: 7,970
- Strahler orders: 1–8
- Longest modeled cumulative travel time: 10 hours

## Methods

Effective precipitation was calculated as:

P = C * P

where \(C = 0.10\) is the assumed basin-wide runoff coefficient.

Pulse routing used reach length and an effective travel-time coefficient:

t_i = alpha * L_i

The routing model represents modeled effective-precipitation arrival. It does not represent measured water velocity, hydraulic flow, or reach-scale discharge.

Baseflow separation was not performed for Event 182, so direct-runoff volume was not calculated for this event.

## Repository contents

- `index.html` — rendered Quarto report
- `index.qmd` — Quarto source document
- `R/` — R scripts
- `data/` — processed event and network data
- `outputs/` — metrics tables and animation

## Data sources

- [Iowa Environmental Mesonet California DCP archive](https://mesonet.agron.iastate.edu/request/dcp/fe.phtml?network=CA_DCP)
- [USGS Happy Isles Bridge gage](https://waterdata.usgs.gov/monitoring-location/USGS-11264500)
- [USGS Water Data API](https://api.waterdata.usgs.gov/download/)

## Reproducibility

This project uses a folder-based workflow with paths relative to the project root. The scripts should be run from the RStudio project containing `index.qmd`, `data/`, `outputs/`, and `R/`.

The analysis scripts are organized in the following order:

1. `R/00_setup.R` — loads packages, imports source data, and creates cleaned precipitation and discharge objects.
2. `R/01_select_storm.R` — validates the selected Event 182.
3. `R/02_prepare_event.R` — creates the 86-hour analysis window and hourly discharge data.
4. `R/04_effective_precipitation.R` — calculates effective precipitation using the runoff coefficient of 0.10.
5. `R/05_route_network.R` — validates the network and calculates length-based travel times and routed pulses.
6. `R/06_create_animation.R` — creates the exact-hour animation components and final synchronized GIF.
7. `R/07_summary_metrics.R` — validates the saved report metrics.
8. `R/07_quarto_report.R` — loads processed outputs for the Quarto report.

The primary processed data products are stored in `data/`. Report metrics, the compact network pulse frame, and the final animation are stored in `outputs/`.

The full `outputs/reach_pulse_table.csv` is a large local intermediate routing table and is not included in the GitHub web repository. The report uses the smaller `outputs/network_pulse_frame.csv` for its static network map. The final animation is already embedded in `index.html`.

To reproduce the web report:

```r
quarto::quarto_render("index.qmd")
