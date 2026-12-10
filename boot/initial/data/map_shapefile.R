## code to prepare `map_shapefile` dataset goes here

map_shape <- sf::st_read(dsn = file.path("boot", "initial", "data"),
                         layer = "world_map_simplified")

dir.create("data", showWarnings = FALSE)
save(map_shape, file = file.path("data", "map_shape.RData"))
