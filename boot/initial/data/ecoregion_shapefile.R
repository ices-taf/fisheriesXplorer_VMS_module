## code to prepare `ecoregion_shapefile` dataset goes here
library(sf)
library(dplyr)


eco_shape <- st_read(file.path("boot", "initial", "data"),
                         layer = "shape_eco_simplified")

eco_shape <- filter(eco_shape, Ecoregion %in% c("Azores", "Baltic Sea", "Barents Sea", "Bay of Biscay and the Iberian Coast", "Celtic Seas", "Faroes", "Greater North Sea", "Greenland Sea", "Icelandic Waters", "Norwegian Sea", "Oceanic Northeast Atlantic"))
# Add an id to each ecoregion (this potentially can be eliminated because the ecoregions in the shape file have already an id)
eco_shape$uid <- paste0("P", seq_len(nrow(eco_shape)))

dir.create("data", showWarnings = FALSE)
save(eco_shape, file = file.path("data", "ecoregion_shapefile.RData"))

