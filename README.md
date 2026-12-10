# fisheriesXplorer VMS analysis

## Step 1: run the existing analysis

Run from the repository root in R:

```r
source("data.R")
source("boot/initial/data/vms.R")
```

Required packages: `icesTAF`, `icesVMS`, `icesFO`, `icesVocab`, `purrr`,
`dplyr`, `sf`, `rnaturalearth`, `rnaturalearthhires`, `stringr`, `ggplot2`,
`tidyr`, `zip`, and `ragg`.

Effort downloads require a valid ICES token configured locally through
`icesConnect`. Obtain or renew it at <https://data.ices.dk/token>.
Do not put tokens in the repository. Failed API requests stop the analysis
rather than being treated as empty datasets.

The analysis currently uses the 2024 data year and the November 2025 update
label from the original script. It covers the 11 supported ecoregions in the
supplied shapefile; SAR excludes Azores, as in the original analysis.

- `data.R` prepares the supplied land and ecoregion shapefiles.
- `boot/initial/data/vms.R` downloads effort and SAR data, saves spatial
  datasets and zipped shapefiles under `data`, and writes PNGs under
  `output/vms`. Empty regions or gear/layer selections are reported and not
  plotted.

This is still a standalone analysis: moving downloads into the TAF data
stage, plotting into model/output, and adding a Shiny template are subsequent
steps. The existing `model.R` contains copied Shiny helpers, not the analysis
pipeline.

Run the focused regression checks with:

```r
source("tests/vms.R")
```
