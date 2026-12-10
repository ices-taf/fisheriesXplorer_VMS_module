# Run from the repository root.
library(icesTAF)

# source(file.path("tests", "vms.R"))

# Uses installed packages. On a new machine, run taf.boot() once to also
# install the pinned software in boot/SOFTWARE.bib.
# Cached boot data are reused; do not force a refresh for a replay.
taf.boot(software = FALSE)

# source.all() runs utilities, data, model, output, report in order.
# Each stage reads its inputs from disk and can also run in a fresh R session.
if (!all(source.all())) {
  stop("TAF pipeline failed; see the failing stage above.")
}
