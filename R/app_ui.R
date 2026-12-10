app_ui <- function(config) {
  shiny::tagList(
    shiny::tags$head(
      shiny::tags$link(rel = "stylesheet", href = "www/fisheriesXplorer.css"),
      shiny::tags$link(rel = "stylesheet", href = "www/vms-template.css"),
      shiny::tags$script(src = "www/vms-template.js")
    ),
    shiny::navbarPage(
      title = shiny::span("fisheriesXplorer", shiny::tags$small(" VMS template")),
      id = "nav-page", collapsible = TRUE, fluid = TRUE,
      windowTitle = "fisheriesXplorer - VMS template",
      theme = bslib::bs_theme(version = 5, primary = "#002B5F"),
      header = shiny::div(
        class = "fx-region-selector",
        shiny::selectInput("ecoregion", "ICES ecoregion",
                           choices = config$ecoregions,
                           selected = config$ecoregions[1], width = "100%")
      ),
      shiny::tabPanel("VMS", value = "vms", mod_vms_ui("vms_1"))
    )
  )
}
