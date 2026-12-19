# Storm Pulse Through the East Yosemite Study Watershed

This project evaluates the response of the East Yosemite Study Watershed in California to a selected storm event using observed precipitation, observed discharge, a synthetic stream network, calculated effective precipitation, and length-based pulse routing.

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
- `figures/` — supporting figures

## Data sources

- [Iowa Environmental Mesonet California DCP archive](https://mesonet.agron.iastate.edu/request/dcp/fe.phtml?network=CA_DCP)
- [USGS Happy Isles Bridge gage](https://waterdata.usgs.gov/monitoring-location/USGS-11264500)
- [USGS Water Data API](https://api.waterdata.usgs.gov/download/)

## Reproducibility

The report was created in RStudio using Quarto. The report source uses relative project paths and can be rendered locally with:

```r
quarto::quarto_render("index.qmd")