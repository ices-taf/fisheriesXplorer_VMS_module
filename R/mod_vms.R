# Adapted from ices-tools-prod/fisheriesXplorer, CC BY 4.0; see README.
mod_vms_ui <- function(id) {
  ns <- shiny::NS(id)
  shiny::tagList(
    mod_flex_header_ui(ns, "ecoregion_label", "current_date"),
    bslib::layout_sidebar(
      bg = "white", fg = "black", fill = FALSE, fillable = TRUE, gap = "12px",
      sidebar = bslib::sidebar(
        width = 270, open = TRUE, bg = "white", fg = "black",
        shiny::div(
          class = "sidebar-text",
          shiny::h4("VMS outputs"),
          shiny::p("Explore fishing effort and swept area ratio for an ICES ecoregion."),
          shiny::p("Figures and downloads are read from this working group's TAF outputs. No live data are fetched."),
          shiny::p("MW fishing hours describe fishing effort. Swept area ratio describes seabed contact by surface or subsurface layer."),
          shiny::p("Click a map to view it fullscreen. Missing combinations are reported as unavailable."),
          shiny::tags$a(href = "www/Disclaimer_VMS.txt", target = "_blank",
                        rel = "noopener", "VMS data disclaimer")
        )
      ),
      tab_about_box(
        "About this module",
        shiny::p("Working-group preview template adapted from fisheriesXplorer. This is not the production application."),
        shiny::p("Replace this text with your group's methods, interpretation and limitations.")
      ),
      shiny::fluidRow(
        shiny::column(
          6,
          bslib::card(
            bslib::card_header("Fishing Effort", shiny::uiOutput(ns("effort_download"), inline = TRUE)),
            bslib::card_body(
              shiny::selectInput(
                ns("fishing_cat_selector"), "Select fishing gear",
                choices = c("All" = "all", "Beam trawls", "Bottom otter trawls",
                            "Bottom seines", "Dredges", "Pelagic trawls and seines", "Static gears"),
                selected = "all"
              ),
              shiny::uiOutput(ns("vms_effort_layer"))
            )
          )
        ),
        shiny::column(
          6,
          bslib::card(
            bslib::card_header("Swept Area Ratio", shiny::uiOutput(ns("sar_download"), inline = TRUE)),
            bslib::card_body(
              shiny::selectInput(
                ns("sar_layer_selector"), "Select fishing benthic impact layer",
                choices = c("All" = "all", "Surface" = "surface", "Subsurface" = "subsurface"),
                selected = "surface"
              ),
              shiny::uiOutput(ns("vms_sar_layer"))
            )
          )
        )
      )
    )
  )
}

mod_vms_server <- function(id, selected_ecoregion, config, output_directory = "output") {
  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns
    output$ecoregion_label <- shiny::renderUI({
      shiny::req(selected_ecoregion())
      shiny::tags$span(shiny::tags$b("Ecoregion:"), selected_ecoregion())
    })
    output$current_date <- shiny::renderUI({
      shiny::tags$span(shiny::tags$b("Last data update:"), config$update_label)
    })
    output$vms_effort_layer <- shiny::renderUI({
      shiny::req(selected_ecoregion(), input$fishing_cat_selector)
      render_vms(selected_ecoregion(), input$fishing_cat_selector, "effort", ns, output_directory)
    })
    output$vms_sar_layer <- shiny::renderUI({
      shiny::req(selected_ecoregion(), input$sar_layer_selector)
      render_vms(selected_ecoregion(), input$sar_layer_selector, "sar", ns, output_directory)
    })
    output$effort_download <- shiny::renderUI({
      path <- file.path(output_directory, "shapefiles",
                        paste0("vms_effort_", get_ecoregion_acronym(selected_ecoregion()), ".zip"))
      if (!file.exists(path)) {
        return(shiny::span(class = "text-muted", "No effort download available"))
      }
      download_icon_label(outputId = ns("download_effort_data"),
                          hover_text = "Fishing effort layers and plots")
    })
    output$sar_download <- shiny::renderUI({
      path <- file.path(output_directory, "shapefiles",
                        paste0("vms_sar_", get_ecoregion_acronym(selected_ecoregion()), ".zip"))
      if (!file.exists(path)) {
        return(shiny::span(class = "text-muted", "No SAR download available"))
      }
      download_icon_label(outputId = ns("download_sar_data"),
                          hover_text = "Swept area ratio layers and plots")
    })
    output$download_effort_data <- shiny::downloadHandler(
      filename = vms_bundle_filename(selected_ecoregion, "effort"),
      content = vms_bundle_content(selected_ecoregion, "effort", output_directory),
      contentType = "application/zip"
    )
    output$download_sar_data <- shiny::downloadHandler(
      filename = vms_bundle_filename(selected_ecoregion, "sar"),
      content = vms_bundle_content(selected_ecoregion, "sar", output_directory),
      contentType = "application/zip"
    )
  })
}
