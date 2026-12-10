# Run from the repository root with source("boot/initial/data/vms.R").

library(icesVMS)
library(icesFO)
library(icesVocab)
library(purrr)
library(dplyr)
library(sf)
library(rnaturalearth)
library(rnaturalearthhires)
library(stringr)
library(ggplot2)

initial_data <- file.path("boot", "initial", "data")
source(file.path(initial_data, "fct_helpers.R"))
source(file.path(initial_data, "ecoregion_shapefile.R"))
ecoregion <- split(eco_shape, eco_shape$Ecoregion)

dir.create("data", showWarnings = FALSE)
plot_directory <- file.path("output", "vms")
dir.create(plot_directory, recursive = TRUE, showWarnings = FALSE)

#' Plot effort layer with ecoregion outline and land. plot has data update date stamp
#'
#' @param effort sf spatial object giving fishing effort
#' @param land_shape sf spatial object of land
#' @param fishing_category character vector given by user input. Should be a gear type or "all"
#' @param crs a valid crs string
#' @param ecoregion_name character name of ecoregion
#' @param ecoregion_shape sf spatial object of ecoregion polygon
#' @param yr numeric giving Year of vms data update
#' @param data_update_date character -month and year or more specific to include in plot
#'
#' @import ggplot2
#' @importFrom sf st_transform st_bbox
#' @importFrom dplyr filter
plot_effort_map_app <- function(effort, ecoregion_name, ecoregion_shape, land_shape,
                                fishing_category, crs, data_update_date, yr) {
  
  ecoregion_shape <- st_transform(ecoregion_shape, crs = crs)
  box <- st_bbox(ecoregion_shape)
  xlims <- c(box[1], box[3])
  ylims <- c(box[2], box[4])
  
  if (fishing_category != "all") {
    effort <- effort %>% filter(fishing_category_FO == fishing_category)
  }
  
  effort <- effort %>%
    filter(!is.na(mw_fishinghours), is.finite(mw_fishinghours), mw_fishinghours > 0)
  
  if (nrow(effort) == 0) {
    message("No effort data for ", ecoregion_name, " / ", fishing_category)
    return(NULL)
  }
  
  effort <- effort %>%
    mutate(effort_breaks = icesFO:::get_map_breaks(mw_fishinghours))
  
  p <- ggplot() +
    geom_sf(data = ecoregion_shape, color = "grey30", fill = "transparent") +
    geom_sf(data = land_shape, fill = "grey85", color = "grey60") +
    geom_sf(data = effort, aes(fill = effort_breaks, colour = effort_breaks), linewidth = 0.05) +
    scale_fill_viridis_d(
      name = "MW Fishing Hours",
      direction = -1,
      option = "A",
      guide = guide_legend(reverse = TRUE)
    ) +
    scale_colour_viridis_d(
      direction = -1,
      option = "A",
      guide = "none"
    ) +
    theme_bw(base_size = 15) +
    theme(
      panel.background = element_rect(fill = "#d6e8f7", colour = NA),
      plot.background = element_rect(fill = "white", colour = NA),
      panel.grid.major = element_line(color = "grey70", linewidth = 0.3),
      axis.title.x = element_blank(),
      axis.title.y = element_blank()
    ) +
    coord_sf(crs = crs, xlim = xlims, ylim = ylims) +
    labs(caption = paste0("Natural Earth and ICES VMS Data \nVMS data updated ", data_update_date)) +
    ggtitle(
      paste0("Average MW Fishing hours ", paste(yr - 3, yr, sep = "-")),
      subtitle = paste0(ecoregion_name, ": ", fishing_category)
    )
  
  if (fishing_category == "all") {
    p <- p +
      facet_wrap(~fishing_category_FO) +
      theme(strip.text = element_text(size = 11)) +
      ggtitle(
        paste0("Average MW Fishing hours ", paste(yr - 3, yr, sep = "-")),
        subtitle = paste0(ecoregion_name, ": All gears")
      )
  }
  
  p
}


#' Plot sar layer with ecoregion outline and land. plot has data update date stamp
#'
#' @param sar_data sf spatial object giving benthic impact of fishing
#' @param land_shape sf spatial object of land
#' @param sar_layer character vector given by user input. Should be a "surface", "subsurface" or "all"
#' @param crs a valid crs string
#' @param ecoregion_name character name of ecoregion
#' @param ecoregion_shape sf spatial object of ecoregion polygon
#' @param yr numeric giving Year of vms data update
#' @param data_update_date character -month and year or more specific to include in plot
#'
#' @import ggplot2
#' @importFrom sf st_transform st_bbox
#' @importFrom dplyr filter
#' @importFrom stringr str_to_title
plot_sar_map_app <- function(sar_data, ecoregion_name, ecoregion_shape, land_shape,
                             sar_layer, crs, data_update_date, yr) {
  
  sar_data <- sar_data %>%
    dplyr::mutate(
      sar = as.numeric(sar),
      layer = tolower(layer)
    )
  
  if (sar_layer != "all") {
    legend_name <- paste0(stringr::str_to_title(sar_layer), " Swept\nArea Ratio")
    sar_data <- sar_data %>%
      dplyr::filter(layer == sar_layer)
  } else {
    legend_name <- "Swept\nArea Ratio"
  }
  
  sar_data <- sar_data %>%
    dplyr::filter(!is.na(sar), is.finite(sar), sar > 0)
  
  if (nrow(sar_data) == 0) {
    message("No SAR data for ", ecoregion_name, " / ", sar_layer)
    return(NULL)
  }
  
  sar_data <- sar_data %>%
  dplyr::mutate(
    layer = factor(layer, levels = c("surface", "subsurface"))
  )

  sar_data <- sar_data %>%
    dplyr::mutate(sar_breaks = icesFO:::get_map_breaks(sar))
  
  ecoregion_shape <- st_transform(ecoregion_shape, crs = crs)
  box <- st_bbox(ecoregion_shape)
  xlims <- c(box[1], box[3])
  ylims <- c(box[2], box[4])
  
  p <- ggplot() +
    geom_sf(data = ecoregion_shape, color = "grey30", fill = "transparent") +
    geom_sf(data = land_shape, fill = "grey85", color = "grey60") +
    geom_sf(data = sar_data, aes(fill = sar_breaks, colour = sar_breaks), linewidth = 0.05) +
    scale_fill_viridis_d(
      name = legend_name,
      direction = -1,
      option = "A",
      guide = guide_legend(reverse = TRUE)
    ) +
    scale_colour_viridis_d(
      direction = -1,
      option = "A",
      guide = "none"
    ) +
    theme_bw(base_size = 15) +
    theme(
      panel.background = element_rect(fill = "#d6e8f7", colour = NA),
      plot.background = element_rect(fill = "white", colour = NA),
      panel.grid.major = element_line(color = "grey70", linewidth = 0.3),
      axis.title.x = element_blank(),
      axis.title.y = element_blank()
    ) +
    coord_sf(crs = crs, xlim = xlims, ylim = ylims) +
    labs(caption = paste0("Natural Earth and ICES VMS Data \nVMS data updated ", data_update_date)) +
    ggtitle(
      paste0("Swept Area Ratio ", paste(yr - 3, yr, sep = "-")),
      subtitle = paste0(ecoregion_name, ": ", stringr::str_to_title(sar_layer), " layer")
    )
  
  if (sar_layer == "all") {
    p <- p +
      facet_wrap(~layer,
      labeller = labeller(layer = c(surface = "Surface", subsurface = "Subsurface"))) +
      theme(strip.text = element_text(size = 11)) +
      ggtitle(
        paste0("Swept Area Ratio ", paste(yr - 3, yr, sep = "-")),
        subtitle = paste0(ecoregion_name, ": Surface and Subsurface layers")
      )
  }
  
  p
}

zip_sf <- function(dat, directory, zip_name, fname) {
  td <- tempfile("vms_shapefile_")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE), add = TRUE)
  sf::write_sf(dat, file.path(td, paste0(fname, ".shp")))
  files <- list.files(td, full.names = TRUE)
  zip::zipr(file.path(directory, paste0(zip_name, ".zip")), files)
}

ecoregions <- sort(names(ecoregion))

get_vms_map <- function(ecoregion, fetch, year) {
  dat <- fetch(ecoregion, year = year)
  if (is.null(dat)) {
    stop("VMS request failed for ", ecoregion,
         ". Check the API response and your local ICES token.")
  }
  if (!is.data.frame(dat)) {
    stop("Unexpected VMS response for ", ecoregion, ": expected a data frame.")
  }
  if (nrow(dat) == 0) {
    message("No VMS data returned for ", ecoregion, " in ", year)
  }
  dat
}

as_vms_sf <- function(dat) {
  if (nrow(dat) == 0) {
    return(st_sf(dat, geometry = st_sfc(crs = 4326)))
  }
  dat %>%
    mutate(geometry = st_as_sfc(wkt, crs = 4326)) %>%
    select(-wkt) %>%
    st_sf()
}

#set year for effort and sar maps
yr <- 2025
# Set resolution for plotting
dpi <- 144 

#plot dimensions
plot_width <- 1300
plot_height <- 1000

# SAR and Effort updated November 2025
vms_data_update = "November 2026"
vms_data_update_short = "Nov-26"

CRS_LAEA_EUROPE <- "+proj=laea +lat_0=52 +lon_0=10 +x_0=4321000 +y_0=3210000 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs"

###### get shapefile for vms plot functions ######
atlantic_land_shp <- ne_countries(scale = 10, type = "map_units", 
                                  continent = c("Europe",
                                                "North America"), returnclass = "sf")

atlantic_land_shp <- atlantic_land_shp[, c("iso_a3", "iso_n3", "admin",
                                           "geometry")]



####### Get effort maps ############## Get effort maps ############## Get effort maps #######

effort_maps <- map(ecoregions, get_vms_map, fetch = get_effort_map, year = yr)
names(effort_maps) <- ecoregions

gears <- c("Static", "Midwater", "Otter", "Demersal seine","Dredge", "Beam")

wrangle_effort <- function(effort_map) {
  if (nrow(effort_map) == 0) {
    return(effort_map)
  }
  effort_map <-
    effort_map %>%
      dplyr::filter(fishing_category_FO %in% gears) %>%
      dplyr::mutate(
        fishing_category_FO =
          dplyr::recode(fishing_category_FO,
                        Static = "Static gears",
                        Midwater = "Pelagic trawls and seines",
                        Otter = "Bottom otter trawls",
                        `Demersal seine` = "Bottom seines",
                        Dredge = "Dredges",
                        Beam = "Beam trawls"),
        mw_fishinghours = as.numeric(mw_fishinghours)
      ) %>%
      filter(!is.na(mw_fishinghours)) %>% 
      filter(mw_fishinghours != 0)
  
}

effort_maps <- map(effort_maps, wrangle_effort)
effort_maps <- map(effort_maps, as_vms_sf)


save(effort_maps, file = file.path("data", "effort_maps.RData"))

####### Get SAR maps ############## Get SAR maps ############## Get SAR maps #######

sar_ecoregions <- setdiff(ecoregions, "Azores")
sar_maps <- map(sar_ecoregions, get_vms_map, fetch = get_sar_map, year = yr)
names(sar_maps) <- sar_ecoregions


sar_maps <- map(sar_maps, function(dat) {
  dat <- as_vms_sf(dat)
  if (nrow(dat) == 0) {
    return(dat)
  }
  dat %>%
    tidyr::pivot_longer(
      cols = c(surface_sar, subsurface_sar),
      values_to = "sar", names_to = "layer"
    ) %>%
    mutate(layer = recode(layer, surface_sar = "surface",
                          subsurface_sar = "subsurface"))
})

save(sar_maps, file = file.path("data", "sar_maps.RData"))



# Make vms effort plots
gear <- c("all", "Static gears", "Pelagic trawls and seines", "Bottom otter trawls", "Bottom seines", "Dredges", "Beam trawls")
for(i in seq_along(ecoregions)){
    
  
  
  if (nrow(effort_maps[[ecoregions[i]]]) == 0) {
    next
  }
  ecoregion_name <- get_ecoregion_acronym(ecoregions[i])
  zip_sf(dat = effort_maps[[ecoregions[i]]],
         directory = "data",
         zip_name = paste0("vms_effort_", ecoregion_name),
         fname = paste("vms_effort", ecoregion_name, vms_data_update_short, sep = "_")
          )
  
  for(j in seq_along(gear)) {
  
  gear_name  <- tolower(gear[j])
  gear_name  <- str_replace_all(gear_name, " ", "_")
    
  name_of_file <- file.path(plot_directory, paste0(ecoregion_name, "_effort_", gear_name, ".png"))
  
  result <- plot_effort_map_app(effort_maps[[ecoregions[i]]], 
                              ecoregion_name = ecoregions[i],
                              ecoregion_shape = ecoregion[[ecoregions[i]]],
                              land_shape = atlantic_land_shp,
                              fishing_category = gear[j],
                              crs = CRS_LAEA_EUROPE,
                              data_update_date = vms_data_update,
                              yr = yr)
  
  if (!is.null(result) && inherits(result, "ggplot")) {
      ggsave(name_of_file, plot = result, device = ragg::agg_png,
             units = "px", width = plot_width, height = plot_height, dpi = dpi)
        
  } else {
    message("Not saving ", name_of_file, " — plot creation returned NULL or not a ggplot")
  }
  }
}


# Make vms SAR plots

layers <- c("all", "surface", "subsurface")
for(i in seq_along(sar_maps)){
  
  if(nrow(sar_maps[[i]]) > 0){
    
    ecoregion_name <- get_ecoregion_acronym(names(sar_maps[i]))
    zip_sf(dat = sar_maps[[names(sar_maps[i])]],
           directory = "data",
           zip_name = paste0("vms_sar_", ecoregion_name),
           fname = paste("vms_sar", ecoregion_name, vms_data_update_short, sep = "_")
    )
    
    
    
    for(j in seq_along(layers)) {
      
      name_of_file <- file.path(plot_directory, paste0(ecoregion_name, "_sar_", layers[j], ".png"))
      
      result <- plot_sar_map_app(sar_maps[[names(sar_maps[i])]], 
                              ecoregion_name = names(sar_maps[i]), 
                              ecoregion_shape = ecoregion[[names(sar_maps[i])]],
                              land_shape = atlantic_land_shp, 
                              sar_layer = layers[j],
                              crs = CRS_LAEA_EUROPE,
                              data_update_date = vms_data_update,
                              yr = yr)
      
      if (!is.null(result) && inherits(result, "ggplot")) {
        ggsave(name_of_file, plot = result, device = ragg::agg_png,
               units = "px", width = plot_width, height = plot_height, dpi = dpi)
      } else {
        message("Not saving ", name_of_file, " — plot creation returned NULL or not a ggplot")
      }
  }
  }
}


