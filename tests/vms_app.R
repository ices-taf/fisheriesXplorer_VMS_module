# Uses existing local TAF outputs; no downloads or plot regeneration.
source("utilities.R")
library(shiny)
library(bslib)
source(file.path("R", "mod_vms.R"))
source(file.path("R", "app_ui.R"))
source(file.path("R", "app_server.R"))
config <- readRDS(file.path("output", "provenance.rds"))$config
stopifnot(inherits(shiny::shinyApp(app_ui(config), app_server(config)), "shiny.appobj"))

local({
  region <- shiny::reactiveVal("Greater North Sea")
  shiny::testServer(
    mod_vms_server,
    args = list(selected_ecoregion = region, config = config),
    {
      session$setInputs(fishing_cat_selector = "all", sar_layer_selector = "surface")
      stopifnot(
        grepl("NrS_effort_all.png", output$vms_effort_layer$html),
        grepl("NrS_sar_surface.png", output$vms_sar_layer$html)
      )
      session$setInputs(sar_layer_selector = "subsurface")
      stopifnot(grepl("NrS_sar_subsurface.png", output$vms_sar_layer$html))
      region("Azores")
      session$flushReact()
      unavailable <- tryCatch(output$vms_sar_layer, error = identity)
      stopifnot(
        inherits(unavailable, "shiny.silent.error"),
        grepl("No data available", conditionMessage(unavailable)),
        grepl("No SAR download available", output$sar_download$html)
      )
    }
  )

  td <- tempfile("vms_app_test_")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE), add = TRUE)
  archive <- file.path(td, "sar_bundle.zip")
  vms_bundle_content(function() "Greater North Sea", "sar")(archive)
  entries <- zip::zip_list(archive)$filename
  stopifnot(
    all(c("vms_sar_NrS.zip", "NrS_sar_all.png", "NrS_sar_surface.png",
          "NrS_sar_subsurface.png", "Disclaimer_VMS.txt",
          "Disclaimer_fisheriesXplorer.txt") %in% entries),
    !any(grepl("effort", entries))
  )
  missing <- tryCatch(
    vms_bundle_content(function() "Azores", "sar")(file.path(td, "missing.zip")),
    error = identity
  )
  stopifnot(inherits(missing, "error"), grepl("Could not find shapefile", conditionMessage(missing)))
  cat("VMS app UI, server, unavailable-data and download checks passed\n")
})
