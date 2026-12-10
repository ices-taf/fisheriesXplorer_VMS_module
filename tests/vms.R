library(dplyr)
library(sf)
library(ggplot2)

local({
  script <- parse(file = file.path("boot", "initial", "data", "vms.R"))
  for (expr in script) {
    if (is.call(expr) && identical(expr[[1]], as.name("<-")) &&
        is.call(expr[[3]]) && identical(expr[[3]][[1]], as.name("function"))) {
      eval(expr)
    }
  }

  expect_error <- function(expr, pattern) {
    error <- tryCatch(force(expr), error = identity)
    stopifnot(inherits(error, "error"), grepl(pattern, conditionMessage(error)))
  }

  expect_error(
    get_vms_map("Test region", function(...) NULL, 2024),
    "VMS request failed for Test region"
  )
  expect_error(
    get_vms_map("Test region", function(...) "invalid", 2024),
    "expected a data frame"
  )
  empty <- as_vms_sf(data.frame())
  stopifnot(inherits(empty, "sf"), nrow(empty) == 0, st_crs(empty)$epsg == 4326)

  polygon <- "POLYGON ((0 0, 0 1, 1 1, 1 0, 0 0))"
  effort <- as_vms_sf(data.frame(
    fishing_category_FO = rep("Bottom otter trawls", 5),
    mw_fishinghours = c(1, 0, NA, Inf, -1),
    wkt = rep(polygon, 5)
  ))
  shape <- effort[1, ]
  plot_args <- list(
    ecoregion_name = "Test region", ecoregion_shape = shape,
    land_shape = shape, crs = 4326, data_update_date = "November 2025",
    yr = 2024
  )
  effort_plot <- do.call(plot_effort_map_app, c(
    list(effort = effort, fishing_category = "all"), plot_args
  ))
  stopifnot(inherits(effort_plot, "ggplot"),
            nrow(effort_plot$layers[[3]]$data) == 1)
  stopifnot(is.null(do.call(plot_effort_map_app, c(
    list(effort = effort, fishing_category = "Beam trawls"), plot_args
  ))))

  sar <- as_vms_sf(data.frame(
    sar = c("2", "0", NA, "Inf", "-1"),
    layer = c("Surface", "Subsurface", "Surface", "Surface", "Surface"),
    wkt = rep(polygon, 5)
  ))
  sar_plot <- do.call(plot_sar_map_app, c(
    list(sar_data = sar, sar_layer = "surface"), plot_args
  ))
  stopifnot(inherits(sar_plot, "ggplot"),
            nrow(sar_plot$layers[[3]]$data) == 1)
  stopifnot(is.null(do.call(plot_sar_map_app, c(
    list(sar_data = sar, sar_layer = "subsurface"), plot_args
  ))))

  td <- tempfile("vms_test_")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE), add = TRUE)
  unrelated <- file.path(td, "test_shape.txt")
  writeLines("Keep this file", unrelated)
  zip_sf(shape, td, "test_bundle", "test_shape")
  zip_sf(shape, td, "test_bundle", "test_shape")
  entries <- zip::zip_list(file.path(td, "test_bundle.zip"))$filename
  stopifnot(file.exists(unrelated),
            all(paste0("test_shape.", c("shp", "shx", "dbf", "prj")) %in% entries),
            !any(grepl("[.]txt$", entries)))
  restored_dir <- file.path(td, "restored")
  dir.create(restored_dir)
  zip::unzip(file.path(td, "test_bundle.zip"), exdir = restored_dir)
  restored <- st_read(file.path(restored_dir, "test_shape.shp"), quiet = TRUE)
  stopifnot(nrow(restored) == 1, st_crs(restored)$epsg == 4326)

  ggsave(file.path(td, "effort.png"), effort_plot, device = ragg::agg_png,
         width = 1300, height = 1000, units = "px", dpi = 144)
  ggsave(file.path(td, "sar.png"), sar_plot, device = ragg::agg_png,
         width = 1300, height = 1000, units = "px", dpi = 144)
  stopifnot(all(file.info(file.path(td, c("effort.png", "sar.png")))$size > 0))
  cat("VMS regression checks passed\n")
})
