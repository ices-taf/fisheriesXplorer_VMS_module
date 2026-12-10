# Prepare data, write CSV data tables

# Before:
# After:

library(icesTAF)
library(sf)
library(dplyr)

mkdir("data")

source(file.path("boot", "initial", "data", "map_shapefile.R"))
source(file.path("boot", "initial", "data", "ecoregion_shapefile.R"))