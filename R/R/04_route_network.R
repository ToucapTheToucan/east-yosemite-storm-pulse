# ============================================================
# 04_route_network.R
# Purpose: Validate the synthetic network, calculate effective
#          travel times, and create the routed pulse table.
# Inputs:  Final stream network, gage layer, and processed event data.
# Outputs: outputs/reach_pulse_table.csv and routing diagnostics.
# ============================================================


library(sf)
library(dplyr)

streams <- st_read(
  "data/HI_synthetic_streams_final.gpkg",
  quiet = TRUE
)

st_crs(streams)
nrow(streams)
names(streams)
st_geometry_type(streams)

streams %>%
  summarise(
    reaches = n(),
    missing_reach_id = sum(is.na(reach_id)),
    missing_from_node = sum(is.na(from_node)),
    missing_to_node = sum(is.na(to_node)),
    missing_length_m = sum(is.na(length_m)),
    minimum_length_m = min(length_m, na.rm = TRUE),
    maximum_length_m = max(length_m, na.rm = TRUE),
    minimum_order = min(strahler_order, na.rm = TRUE),
    maximum_order = max(strahler_order, na.rm = TRUE)
  ) %>% print(width = 120)

st_is_longlat(streams$geometry)
sum(!st_is_valid(streams))

st_crs(streams)
nrow(streams)
names(streams)

st_is_longlat(st_crs(streams))


# validate directed connectivity

sum(duplicated(streams$reach_id))

from_nodes <- unique(streams$from_node)
to_nodes <- unique(streams$to_node)

headwater_reaches <- streams %>%
  filter(!from_node %in% to_nodes) %>%
  st_drop_geometry()

outlet_reaches <- streams %>%
  filter(!to_node %in% from_nodes) %>%
  st_drop_geometry()

nrow(headwater_reaches)
nrow(outlet_reaches)

headwater_reaches %>%
  select(reach_id, from_node, to_node, strahler_order)

outlet_reaches %>%
  select(reach_id, from_node, to_node, strahler_order)

outlet_reaches %>%
  filter(reach_id == 2540)

# Route Pulse

## Constructing and testing the directed graph

library(igraph)

edge_table <- streams %>%
  st_drop_geometry() %>%
  transmute(
    from_node = as.character(from_node),
    to_node = as.character(to_node),
    reach_id = reach_id
  )

network_graph <- graph_from_data_frame(
  edge_table,
  directed = TRUE
)

is_dag(network_graph)

components(
  network_graph,
  mode = "weak"
)$no

vcount(network_graph)
ecount(network_graph)

## Testing upstream-to-downstream ordering

topological_nodes <- topo_sort(
  network_graph,
  mode = "out"
)

topological_nodes <- as.character(topological_nodes)

edge_check <- edge_table %>%
  mutate(
    from_rank = match(from_node, topological_nodes),
    to_rank = match(to_node, topological_nodes),
    direction_valid = from_rank < to_rank
  )

edge_check %>%
  summarise(
    reaches = n(),
    invalid_direction = sum(!direction_valid),
    missing_node_rank = sum(
      is.na(from_rank) | is.na(to_rank)
    )
  )

match("2493", topological_nodes)
length(topological_nodes)

is_dag(network_graph)
components(network_graph, mode = "weak")$no
vcount(network_graph)
ecount(network_graph)

# Correcting and verifying edge-check results

topological_vertex_sequence <- topo_sort(
  network_graph,
  mode = "out"
)

topological_nodes <- V(network_graph)[
  topological_vertex_sequence
]$name

edge_check <- edge_table %>%
  mutate(
    from_rank = match(from_node, topological_nodes),
    to_rank = match(to_node, topological_nodes),
    missing_rank =
      is.na(from_rank) | is.na(to_rank),
    direction_valid =
      !missing_rank & from_rank < to_rank
  )

edge_check %>%
  summarise(
    reaches = n(),
    missing_node_rank = sum(missing_rank),
    invalid_direction = sum(
      !direction_valid,
      na.rm = TRUE
    )
  )

head(V(network_graph)$name)
head(topological_nodes)

setdiff(
  unique(edge_table$from_node),
  topological_nodes
) %>%
  head()

setdiff(
  unique(edge_table$to_node),
  topological_nodes
) %>%
  head()

# Calculate cumulative network length

network_edges <- streams %>%
  st_drop_geometry() %>%
  transmute(
    reach_id,
    from_node = as.character(from_node),
    to_node = as.character(to_node),
    length_m
  )

node_cumulative_length_m <- setNames(
  rep(0, length(topological_nodes)),
  topological_nodes
)

reach_cumulative_length_m <- numeric(
  nrow(network_edges)
)

for (current_node in topological_nodes) {
  
  outgoing_reaches <- which(
    network_edges$from_node == current_node
  )
  
  if (length(outgoing_reaches) == 0) {
    next
  }
  
  for (i in outgoing_reaches) {
    
    downstream_node <- network_edges$to_node[i]
    
    reach_cumulative_length_m[i] <-
      node_cumulative_length_m[current_node] +
      network_edges$length_m[i]
    
    node_cumulative_length_m[downstream_node] <-
      max(
        node_cumulative_length_m[downstream_node],
        reach_cumulative_length_m[i]
      )
  }
}

network_edges <- network_edges %>%
  mutate(
    cumulative_length_m = reach_cumulative_length_m
  )

outlet_edge <- network_edges %>%
  filter(reach_id == 2540)

outlet_edge

max(network_edges$cumulative_length_m)

network_edges %>%
  slice_max(cumulative_length_m, n = 10) %>%
  select(
    reach_id,
    from_node,
    to_node,
    length_m,
    cumulative_length_m
  )

# Figuring out travel-time coefficient

selected_lag_hr <- runoff_ratios_raw %>%
  filter(event_number == 182) %>%
  pull(lag_hours)

max_path_length_m <- max(
  network_edges$cumulative_length_m
)

alpha_hr_per_m <- selected_lag_hr / max_path_length_m

alpha_hr_per_m

network_edges <- network_edges %>%
  mutate(
    travel_time_hr = alpha_hr_per_m * length_m,
    cumulative_travel_time_hr =
      alpha_hr_per_m * cumulative_length_m
  )

network_edges %>%
  filter(reach_id == 2540) %>%
  select(
    reach_id,
    length_m,
    travel_time_hr,
    cumulative_length_m,
    cumulative_travel_time_hr
  )

network_edges %>%
  summarise(
    minimum_travel_time_hr = min(travel_time_hr),
    maximum_travel_time_hr = max(travel_time_hr),
    minimum_cumulative_time_hr =
      min(cumulative_travel_time_hr),
    maximum_cumulative_time_hr =
      max(cumulative_travel_time_hr)
  )

# Creating routed pulse table

library(tibble)

reach_parameters <- streams %>%
  st_drop_geometry() %>%
  select(
    reach_id,
    strahler_order
  ) %>%
  left_join(
    network_edges %>%
      select(
        reach_id,
        travel_time_hr,
        cumulative_travel_time_hr
      ),
    by = "reach_id"
  )

pulse_source <- analysis_window %>%
  select(time) %>%
  left_join(
    event_with_effective_precipitation %>%
      transmute(
        time = time_utc,
        effective_precipitation_mm
      ),
    by = "time"
  ) %>%
  mutate(
    effective_precipitation_mm =
      coalesce(effective_precipitation_mm, 0)
  ) %>%
  arrange(time)

reach_pulse <- expand.grid(
  time = pulse_source$time,
  reach_id = reach_parameters$reach_id,
  KEEP.OUT.ATTRS = FALSE
) %>%
  as_tibble() %>%
  left_join(
    reach_parameters,
    by = "reach_id"
  ) %>%
  mutate(
    source_time =
      time - cumulative_travel_time_hr * 3600
  )

source_seconds <- as.numeric(pulse_source$time)
source_values <- pulse_source$effective_precipitation_mm

reach_pulse <- reach_pulse %>%
  mutate(
    pulse_value = approx(
      x = source_seconds,
      y = source_values,
      xout = as.numeric(source_time),
      rule = 1
    )$y,
    pulse_value = coalesce(pulse_value, 0),
    pulse_state = pulse_value > 0
  ) %>%
  select(
    time,
    reach_id,
    strahler_order,
    travel_time_hr,
    cumulative_travel_time_hr,
    source_time,
    pulse_value,
    pulse_state
  )

write_csv(
  reach_pulse,
  "outputs/reach_pulse_table.csv"
)

reach_pulse %>%
  summarise(
    rows = n(),
    reaches = n_distinct(reach_id),
    times = n_distinct(time),
    missing_pulse_values = sum(is.na(pulse_value)),
    minimum_pulse_value = min(pulse_value),
    maximum_pulse_value = max(pulse_value)
  ) %>% print(n = Inf, width = Inf)

head(reach_pulse) %>% print(n = Inf, width = Inf)

outlet_pulse <- reach_pulse %>%
  filter(reach_id == 2540) %>%
  arrange(time)

outlet_pulse %>%
  slice_max(pulse_value, n = 10) %>%
  select(
    time,
    source_time,
    cumulative_travel_time_hr,
    pulse_value,
    pulse_state
  )

source_peak_time <- event_with_effective_precipitation %>%
  slice_max(effective_precipitation_mm, n = 1) %>%
  pull(time_utc)

outlet_peak_time <- outlet_pulse %>%
  slice_max(pulse_value, n = 1) %>%
  pull(time)

tibble(
  source_peak_time = source_peak_time,
  outlet_peak_time = outlet_peak_time,
  modeled_lag_hours = as.numeric(
    difftime(
      outlet_peak_time,
      source_peak_time,
      units = "hours"
    )
  )
)

