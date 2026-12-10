# Validate saved outputs and record provenance and runtime information.
source("utilities.R")
library(icesTAF)

manifest <- read.csv(file.path("output", "manifest.csv"), stringsAsFactors = FALSE)
if (nrow(manifest) == 0 || !all(file.exists(manifest$path))) {
  stop("The output manifest is empty or lists missing files.")
}
if (!identical(unname(tools::md5sum(manifest$path)), manifest$md5)) {
  stop("Output checksums differ from the saved manifest.")
}
provenance <- readRDS(file.path("output", "provenance.rds"))
mkdir("report")
write.csv(manifest, file.path("report", "manifest.csv"), row.names = FALSE)
saveRDS(provenance, file.path("report", "provenance.rds"))
writeLines(provenance$inputs$session, file.path("report", "boot_sessionInfo.txt"))
writeLines(capture.output(sessionInfo()), file.path("report", "sessionInfo.txt"))
message("Verified ", nrow(manifest), " output files against their checksums.")
