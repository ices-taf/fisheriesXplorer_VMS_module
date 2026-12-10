# Prepare bootstrapped inputs; no web requests.
source("utilities.R")
library(icesTAF)
library(sf)
library(dplyr)
library(purrr)

source(file.path("boot", "data", "config", "settings.R"))
snapshot_path <- file.path("boot", "data", "vms", "snapshot.rds")
snapshot <- readRDS(snapshot_path)
validate_vms_snapshot(snapshot, vms_config)

eco_shape <- st_read(file.path("boot", "data", "shape_eco_simplified.shp"), quiet = TRUE)
eco_shape <- filter(eco_shape, Ecoregion %in% vms_config$ecoregions)
if (!setequal(eco_shape$Ecoregion, vms_config$ecoregions)) {
  stop("The bootstrapped ecoregion shapefile does not cover the configured regions.")
}
eco_shape$uid <- paste0("P", seq_len(nrow(eco_shape)))
map_shape <- st_read(file.path("boot", "data", "world_map_simplified.shp"), quiet = TRUE)
effort_maps <- map(snapshot$effort, wrangle_effort)
effort_maps <- map(effort_maps, as_vms_sf)
sar_maps <- map(snapshot$sar, wrangle_sar)

mkdir("data")
saveRDS(list(
  effort = effort_maps, sar = sar_maps,
  ecoregions = split(eco_shape, eco_shape$Ecoregion),
  land = snapshot$land, config = vms_config,
  provenance = c(snapshot$provenance, list(
    input_md5 = tools::md5sum(c(
      snapshot_path,
      list.files(file.path("boot", "data"), pattern = "[.](shp|shx|dbf|prj)$",
                 full.names = TRUE),
      file.path("boot", "data", "config", "settings.R")
    ))
  ))
), file.path("data", "vms.rds"))
saveRDS(map_shape, file.path("data", "map_shape.rds"))
