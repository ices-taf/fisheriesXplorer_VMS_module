app_server <- function(config, output_directory = "output") {
  function(input, output, session) {
    selected_ecoregion <- shiny::reactive({
      shiny::req(input$ecoregion %in% config$ecoregions)
      input$ecoregion
    })
    mod_vms_server("vms_1", selected_ecoregion, config, output_directory)
  }
}
