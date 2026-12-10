# TAF executes this script inside boot/data/vms.
if (dir.exists(file.path("..", "..", "library"))) {
  .libPaths(c(file.path("..", "..", "library"), .libPaths()))
}
source(file.path("..", "..", "..", "utilities.R"))
library(icesVMS)
library(purrr)
library(rnaturalearth)
library(rnaturalearthhires)

source(file.path("..", "config", "settings.R"))
effort_raw <- set_names(
  map(vms_config$ecoregions, get_vms_map, fetch = get_effort_map,
      year = vms_config$year),
  vms_config$ecoregions
)
sar_regions <- setdiff(vms_config$ecoregions, vms_config$sar_exclusions)
sar_raw <- set_names(
  map(sar_regions, get_vms_map, fetch = get_sar_map, year = vms_config$year),
  sar_regions
)
land <- ne_countries(
  scale = 10, type = "map_units",
  continent = c("Europe", "North America"), returnclass = "sf"
)
land <- land[, c("iso_a3", "iso_n3", "admin", "geometry")]

# Only create the cache after all requests succeed.
saveRDS(list(
  effort = effort_raw, sar = sar_raw, land = land, config = vms_config,
  provenance = list(
    retrieved_utc = format(Sys.time(), tz = "UTC", usetz = TRUE),
    api = "https://data.ices.dk/vms/api/fisheriesoverviews/",
    session = capture.output(sessionInfo())
  )
), "snapshot.rds")
