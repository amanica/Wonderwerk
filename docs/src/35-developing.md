# Developing

Needs [juliaup](https://github.com/JuliaLang/juliaup) with Julia 1.13, or set `JULIA` to the Julia
command to use. The package, `test`, `docs` and `packaging` form one Julia workspace.

| Command | What it does |
|---|---|
| `bin/play.sh` | plays from the checkout; `bin\play.cmd` on Windows |
| `bin/install.sh` | adds `bin/play.sh` to the menu |
| `bin/test.sh` | the fast tests |
| `bin/play.sh --self-test` | plays in a real window by itself |
| `bin/package.sh` | makes the single-file game |
| `bin/test-package.sh` | tries that file in a container without Julia, also as if the graphics card is old; needs podman |
| `julia --project=packaging packaging/package-windows.jl` | on Windows: makes the setup program; needs Inno Setup 6 |
| `julia --project=packaging packaging/test-windows.jl` | on Windows: installs it in a temporary folder and lets it play |
| `julia +1.13 --project=docs docs/make.jl` | builds the docs |
| `bin/screenshot.sh` | makes the screenshot in the README again, after the look changes |

The first time, `bin/play.sh` downloads and compiles for a few minutes and shows how far it is. On the
`main` branch it first fetches the newest version, if there is one. Without a network, or when your own
changes are in the way, it plays the version that is there. `WONDERWERK_UPDATE=no bin/play.sh` does
not look for a newer one. The quest list shows the last commit and its time, with "+ changes" when
files differ from it.

On Windows, warnings that a "tarball content" or "tree hash" does not match are harmless: Windows lets
Julia make no symbolic links without developer mode.

From a checkout, quest files are read again on the way back to the quests, and what you do is logged;
see [Campaigns](20-campaigns.md). How things look is in [Pictures](40-pictures.md), how it fits
together in [Architecture](10-architecture.md), and what is tested where in [Testing](30-testing.md).

The project layout comes from [BestieTemplate](https://github.com/JuliaBesties/BestieTemplate.jl).
