# fisheriesXplorer VMS analysis

This analysis follows the [ICES TAF structure](https://github.com/ices-taf/doc/wiki):
bootstrap inputs, prepare data, determine available maps, export results, and
validate/report. Analysis helpers are in `utilities.R`; the optional Shiny preview retains
fisheriesXplorer's app UI/server and module file structure.

## Structure

```text
boot/
  DATA.bib                  Input provenance and bootstrap instructions
  SOFTWARE.bib              Fixed GitHub references for specialist packages
  vms.R                     Live API acquisition, run only by taf.boot()
  initial/data/
    config/settings.R       Year, labels, regions, projection and image settings
    *.shp, *.shx, *.dbf, *.prj
  data/                     Generated, reusable bootstrap inputs (gitignored)
    config/settings.R
    vms/snapshot.rds        Raw API responses, land geometry and acquisition info
data.R                      boot/data -> data/vms.rds, data/map_shape.rds
model.R                     data/vms.rds -> model/plot_index.csv
output.R                    data + model -> PNGs, zipped shapefiles and manifest
report_01_manifest.R        output -> checked manifest, provenance and session info
report_02_VMS_module.R      Interactive single-module Shiny preview of local outputs
utilities.R                 Shared functions; no downloads or analysis on source
worksheet.R                 taf.boot(), source.all(); optional regression checks
tests/vms.R                 Focused offline regression checks
```

Each analysis stage loads its own packages and reads persisted inputs. None
requires objects left in the global environment by an earlier stage.
`data.R` reads only `boot/data`, not `boot/initial`; no analysis stage calls
the ICES API. There is no statistical model here: `model.R` determines the
region/gear/layer maps supported by the prepared data.

## Run

Use the repository root as the R working directory. Required packages are
`icesTAF`, `icesVMS`, `icesConnect`, `icesVocab`, `icesFO`, `sf`, `dplyr`,
`purrr`, `ggplot2`, `tidyr`, `ragg`, `zip`, `rnaturalearth`, and
`rnaturalearthhires`. The original Shiny helpers additionally depend on
Shiny-related packages when used by an app, not by this analysis.

On a new machine, install the ordinary dependencies, then run the standard TAF
bootstrap to obtain the specialist software versions in `boot/SOFTWARE.bib`:

```r
library(icesTAF)
taf.boot()
source.all()
source("report_01_manifest.R")
```

TAF installs the pinned specialist packages into `boot/library`; the scripts
prefer that library when present. Source installation may require R build
tools. The remaining packages use the installed environment, whose versions
and spatial library versions are recorded in the report. This is not a
complete lock of all transitive dependencies or a promise of byte-identical
graphics across operating systems.

For the normal development run, using already installed packages:

```r
source("worksheet.R")
source("report_01_manifest.R")
```

The worksheet calls `taf.boot(software = FALSE)` and `source.all()`.
Its offline regression-test call is optional and currently commented out.
It checks stage return values
and stops if a stage fails. On an existing bootstrap it reuses the saved
snapshot; it does not refresh data on every run.

The numbered report scripts are run separately: `source.all()` looks for
`report.R`, so it does not automatically run either numbered report.

Initial effort downloads require a valid ICES token configured locally
through `icesConnect`. Obtain or renew it at <https://data.ices.dk/token>.
Never put tokens in the repository. API failures stop bootstrapping rather
than being treated as empty datasets.

## Settings, snapshots and reproducibility

The configured data year is **2025**, with update label **November 2026**.
Settings are versioned in `boot/initial/data/config/settings.R` and copied
into `boot/data/config` by TAF. The 11 configured ecoregions are used for
effort; SAR excludes Azores. Missing gear/layer combinations are not plotted.

ICES API results can change retrospectively. To reproduce a particular run,
retain the **whole `boot/data` snapshot**, together with the code revision,
`boot/SOFTWARE.bib`, and the session information. API responses and the land
background are saved before any wrangling. Input MD5 checksums, acquisition
time, settings, and runtime information are preserved in
`report/provenance.rds`, `report/boot_sessionInfo.txt` and
`report/sessionInfo.txt`.

To replay without API access, restore that snapshot and run:

```r
stopifnot(all(icesTAF::source.all()))
source("report_01_manifest.R")
```

Changing configuration without a matching raw snapshot is an error. For an
intentional refresh, archive the previous `boot/data` first, update settings
and the VMS record in `boot/DATA.bib`, then run:

```r
icesTAF::taf.boot(software = FALSE, force = TRUE)
```

`force = TRUE` replaces generated bootstrap inputs: do not use it for replay.
Raw effort data require authentication, so bootstrap outputs are gitignored
and must only be archived/shared through an appropriately authorised channel.

## Outputs and validation

- `output/vms`: rendered PNGs at the configured pixel dimensions.
- `output/shapefiles`: dated zipped effort/SAR shapefiles.
- `output/manifest.csv`: expected output paths, sizes and MD5 checksums.
- `report`: a rechecked manifest, provenance and runtime information, written
  by `report_01_manifest.R`.

Output validation derives expected maps from the data, checks PNG signatures
and dimensions, and checks dated shapefile components. The report stage
verifies each file against the output manifest when `report_01_manifest.R` is run.
`source.all()` cleans generated
stage directories by default, preventing stale plots from earlier runs.

Run focused tests without live downloads:

```r
source("tests/vms.R")
```

## Report scripts

### 01: Manifest and provenance

Run [report_01_manifest.R](report_01_manifest.R) after generating the TAF outputs:

```r
source("report_01_manifest.R")
```

It checks that all files listed in `output/manifest.csv` exist and match their
saved MD5 checksums, then writes the checked manifest, input provenance, and
bootstrap/current R session information to `report`. It does not launch Shiny
or regenerate figures.

### 02: Single-module Shiny preview

After producing the TAF outputs, run from an interactive R console:

```r
source("report_02_VMS_module.R")
```

This opens a working-group preview with one VMS tab, an ecoregion selector,
effort/SAR cards, fullscreen maps and ZIP downloads containing the region's
shapefile archive, PNGs and official disclaimers. Missing gear/layer combinations
are shown as unavailable. The app uses local outputs only and does not rerun
the analysis. Additional packages: `shiny`, `bslib`, `htmltools`.
It is not started by `report_01_manifest.R` or `source.all()`.

The structure mirrors fisheriesXplorer:

- `R/app_ui.R`: navigation and resource links.
- `R/app_server.R`: shared ecoregion selection.
- `R/mod_vms.R`: namespaced VMS UI and server.
- `inst/app/www`: upstream CSS, template-only CSS/JS and download disclaimers.
- `utilities.R`: shared header/about/download helpers and local output access.

Other groups can replace the module body and sidebar explanation while retaining
the app shell. Adapt the local filename convention and download helpers when
using a different analysis. Keep the distinction between preview content and
reviewed/public results explicit.

Run the app tests against existing TAF outputs:

```r
source("tests/vms_app.R")
```

## Upstream attribution

The UI/module design and unchanged `fisheriesXplorer.css` are adapted from
[ICES fisheriesXplorer](https://github.com/ices-tools-prod/fisheriesXplorer),
revision `6ab8df78b6a6c442744bb2f964f61a9b29a3e3eb`, licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The upstream licence is retained in
`inst/app/www/LICENSE_fisheriesXplorer.txt`. Changes replace package resources
with local TAF outputs, remove unrelated tabs/services, and add a Bootstrap 5
CSS bridge. No production branding assets or analytics are included.
Official disclaimer texts were obtained from
[ices-tools-prod/disclaimers](https://github.com/ices-tools-prod/disclaimers).
