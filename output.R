# Render maps and export spatial data from persisted data/model results.
source("utilities.R")
library(icesTAF)
library(dplyr)
library(sf)
library(ggplot2)

dat <- readRDS(file.path("data", "vms.rds"))
plot_index <- read.csv(file.path("model", "plot_index.csv"), stringsAsFactors = FALSE)
config <- dat$config
plot_directory <- file.path("output", "vms")
shape_directory <- file.path("output", "shapefiles")
mkdir(plot_directory)
mkdir(shape_directory)

for (type in c("effort", "sar")) {
  for (region in names(dat[[type]])) {
    if (nrow(dat[[type]][[region]]) == 0) {
      next
    }
    acronym <- get_ecoregion_acronym(region)
    zip_sf(
      dat[[type]][[region]], directory = shape_directory,
      zip_name = paste("vms", type, acronym, sep = "_"),
      fname = paste("vms", type, acronym, config$date_tag, sep = "_")
    )
  }
}

for (i in seq_len(nrow(plot_index))) {
  entry <- plot_index[i, ]
  args <- list(
    ecoregion_name = entry$region,
    ecoregion_shape = dat$ecoregions[[entry$region]],
    land_shape = dat$land, crs = config$crs,
    data_update_date = config$update_label, yr = config$year
  )
  if (entry$type == "effort") {
    plot <- do.call(plot_effort_map_app, c(list(
      effort = dat$effort[[entry$region]],
      fishing_category = entry$category
    ), args))
  } else {
    plot <- do.call(plot_sar_map_app, c(list(
      sar_data = dat$sar[[entry$region]], sar_layer = entry$category
    ), args))
  }
  if (!inherits(plot, "ggplot")) {
    stop("Expected a plot for ", entry$filename, " but no plot was produced.")
  }
  ggsave(file.path(plot_directory, entry$filename), plot = plot,
         device = ragg::agg_png, units = "px",
         width = config$width, height = config$height, dpi = config$dpi)
}

verified <- check_vms_outputs(
  dat$effort, dat$sar, plot_directory, shape_directory,
  config$width, config$height, config$date_tag
)
files <- c(verified$plots, verified$archives)
write.csv(data.frame(
  path = files, bytes = file.info(files)$size,
  md5 = unname(tools::md5sum(files))
), file.path("output", "manifest.csv"), row.names = FALSE)
saveRDS(list(config = config, inputs = dat$provenance),
        file.path("output", "provenance.rds"))
