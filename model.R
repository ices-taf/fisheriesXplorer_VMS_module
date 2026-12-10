# Determine the map outputs available from the prepared spatial data.
source("utilities.R")
library(icesTAF)

dat <- readRDS(file.path("data", "vms.rds"))
plot_index <- vms_plot_index(dat$effort, dat$sar)
mkdir("model")
write.csv(plot_index, file.path("model", "plot_index.csv"), row.names = FALSE)
