library(dplyr)
library(sf)
library(ggplot2)

local({
  source("utilities.R", local = TRUE)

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

  index <- vms_plot_index(
    list("Greater North Sea" = effort),
    list("Greater North Sea" = sar)
  )
  stopifnot(
    nrow(index) == 4,
    setequal(index$filename, c(
      "NrS_effort_all.png", "NrS_effort_bottom_otter_trawls.png",
      "NrS_sar_all.png", "NrS_sar_surface.png"
    ))
  )
  config <- list(ecoregions = "Greater North Sea", sar_exclusions = character())
  snapshot <- list(
    effort = list("Greater North Sea" = data.frame(
      fishing_category_FO = "Otter", mw_fishinghours = 1, wkt = polygon
    )),
    sar = list("Greater North Sea" = data.frame(
      surface_sar = 2, subsurface_sar = 1, wkt = polygon
    )),
    land = shape, config = config, provenance = list()
  )
  stopifnot(validate_vms_snapshot(snapshot, config))
  expect_error(validate_vms_snapshot(snapshot, c(config, year = 2025)), "settings differ")
  incomplete <- snapshot
  incomplete$effort <- list()
  expect_error(validate_vms_snapshot(incomplete, config), "missing configured ecoregions")
  incomplete <- snapshot
  incomplete$sar[[1]]$surface_sar <- NULL
  expect_error(validate_vms_snapshot(incomplete, config), "Invalid sar response")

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

  effort_output <- file.path(td, "NrS_effort_all.png")
  sar_output <- file.path(td, "NrS_sar_all.png")
  file.copy(file.path(td, "effort.png"), effort_output)
  file.copy(file.path(td, "effort.png"), file.path(td, "NrS_effort_bottom_otter_trawls.png"))
  file.copy(file.path(td, "sar.png"), sar_output)
  file.copy(file.path(td, "sar.png"), file.path(td, "NrS_sar_surface.png"))
  zip_sf(effort, td, "vms_effort_NrS", "vms_effort_NrS_Nov-25")
  zip_sf(sar, td, "vms_sar_NrS", "vms_sar_NrS_Nov-25")
  output_args <- list(
    effort_maps = list("Greater North Sea" = effort),
    sar_maps = list("Greater North Sea" = sar),
    plot_directory = td, data_directory = td,
    width = 1300, height = 1000, date_tag = "Nov-25"
  )
  verified <- do.call(check_vms_outputs, output_args)
  stopifnot(length(verified$plots) == 4, length(verified$archives) == 2)
  output_args$date_tag <- "Nov-26"
  expect_error(do.call(check_vms_outputs, output_args), "incorrect date tag")
  output_args$date_tag <- "Nov-25"
  output_args$width <- 999
  expect_error(do.call(check_vms_outputs, output_args), "Incorrect PNG dimensions")
  output_args$width <- 1300
  file.remove(effort_output)
  expect_error(do.call(check_vms_outputs, output_args), "Missing or empty VMS plot")

  # Exercise the disk-only stage contracts in separate R processes.
  project <- file.path(td, "pipeline")
  boot_data <- file.path(project, "boot", "data")
  dir.create(file.path(boot_data, "config"), recursive = TRUE)
  dir.create(file.path(boot_data, "vms"))
  stages <- c("data.R", "model.R", "output.R", "report.R")
  stopifnot(all(file.copy(c("utilities.R", stages), project)))
  fixture_config <- list(
    year = 2025, update_label = "November 2026", date_tag = "Nov-26",
    width = 400, height = 300, dpi = 72, crs = 4326,
    ecoregions = "Greater North Sea", sar_exclusions = character()
  )
  writeLines(c("vms_config <-", capture.output(dput(fixture_config))),
             file.path(boot_data, "config", "settings.R"))
  snapshot$config <- fixture_config
  snapshot$provenance <- list(session = capture.output(sessionInfo()))
  snapshot_file <- file.path(boot_data, "vms", "snapshot.rds")
  saveRDS(snapshot, snapshot_file)
  input_hash <- tools::md5sum(snapshot_file)
  boundary <- st_sf(Ecoregion = "Greater North Sea", geometry = st_geometry(shape))
  st_write(boundary, file.path(boot_data, "shape_eco_simplified.shp"), quiet = TRUE)
  st_write(boundary, file.path(boot_data, "world_map_simplified.shp"), quiet = TRUE)
  local({
    oldwd <- setwd(project)
    on.exit(setwd(oldwd), add = TRUE)
    executable <- file.path(
      R.home(), "bin", if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript"
    )
    for (stage in stages) {
      result <- system2(executable, c("--vanilla", shQuote(stage)),
                        stdout = TRUE, stderr = TRUE)
      if (!is.null(attr(result, "status")) && attr(result, "status") != 0) {
        stop("Independent ", stage, " failed:\n", paste(result, collapse = "\n"))
      }
    }
    manifest <- read.csv(file.path("report", "manifest.csv"))
    stopifnot(nrow(manifest) == 7, all(file.exists(manifest$path)))
    writeLines("corrupt", manifest$path[1])
    failure <- suppressWarnings(system2(
      executable, c("--vanilla", "report.R"),
      stdout = TRUE, stderr = TRUE
    ))
    stopifnot(attr(failure, "status") != 0,
              any(grepl("Output checksums differ", failure)))
  })
  stopifnot(identical(tools::md5sum(snapshot_file), input_hash))

  cat("VMS regression checks passed\n")
})
