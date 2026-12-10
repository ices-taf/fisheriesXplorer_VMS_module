# Run from the repository root with source("report_02_VMS_module.R").
# This preview is intentionally separate from the automated TAF report stage.
source("utilities.R")
library(shiny)
library(bslib)
source(file.path("R", "mod_vms.R"))
source(file.path("R", "app_ui.R"))
source(file.path("R", "app_server.R"))

output_directory <- normalizePath("output", mustWork = TRUE)
provenance_path <- file.path(output_directory, "provenance.rds")
manifest_path <- file.path(output_directory, "manifest.csv")
if (!file.exists(provenance_path) || !file.exists(manifest_path)) {
  stop("TAF outputs are missing. Run worksheet.R before starting the preview.")
}
manifest <- read.csv(manifest_path, stringsAsFactors = FALSE)
if (!all(file.exists(manifest$path)) ||
    !identical(unname(tools::md5sum(manifest$path)), manifest$md5)) {
  stop("TAF outputs are missing or changed; regenerate and validate them before previewing.")
}
config <- readRDS(provenance_path)$config
addResourcePath("www", normalizePath(file.path("inst", "app", "www"), mustWork = TRUE))
addResourcePath("vms-plots", file.path(output_directory, "vms"))
vms_app <- shinyApp(app_ui(config), app_server(config, output_directory))

if (interactive()) {
  runApp(vms_app)
}
