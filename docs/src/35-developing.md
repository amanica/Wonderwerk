# Developing

Needs [juliaup](https://github.com/JuliaLang/juliaup) with Julia 1.13, or set `JULIA` to the Julia
command to use. The package, `test`, `docs` and `packaging` form one Julia workspace.

| Command | What it does |
|---|---|
| `wonderwerk.sh`, `wonderwerk.cmd` | for double-clicking: open a terminal if needed, check for Julia, add the menu entry and icon the first time, then play |
| `bin/play.sh` | plays from the checkout; `bin\play.cmd` on Windows |
| `bin/install.sh` | adds `bin/play.sh` to the menu |
| `bin/test.sh` | the fast tests |
| `bin/play.sh --self-test` | plays in a real window by itself |
| `bin/package.sh` | makes the single-file game |
| `bin/test-package.sh` | tries that file in a container without Julia, also as if the graphics card is old; needs podman |
| `julia --project=packaging packaging/package-windows.jl` | on Windows: makes the setup program; needs Inno Setup 6 |
| `julia --project=packaging packaging/test-windows.jl` | on Windows: installs it in a temporary folder and lets it play |
| `julia +1.13 --project=docs docs/make.jl` | builds the docs |
| `bin/puzzle.sh` | tries a puzzle file without a window: `check` lists its problems, difficulty and how each solution does; `trace` prints where each ball, brick and balloon is every half second; `sweep` puts one part in many places and turns, and lists where the puzzle is solved, with a `*` where the bonus is earned too. Run it without arguments for the details |
| `bin/screenshot.sh` | makes the screenshot in the README again, after the look changes; the file is only written when the picture differs |

The first time, `bin/play.sh` downloads and compiles for a few minutes and shows how far it is. On the
`main` branch it first fetches the newest version, if there is one. Without a network, or when your own
changes are in the way, it plays the version that is there. `WONDERWERK_UPDATE=no bin/play.sh` does
not look for a newer one. The puzzle list shows the last commit and its time, with "+ changes" when
files differ from it.

`bin\play.cmd` updates the same way, through `packaging/update.ps1`. The first time,
`wonderwerk.cmd` makes a `Wonderwerk.lnk` shortcut beside itself and one in the Start menu, both with
`packaging/wonderwerk.ico` (`packaging/add-shortcuts.ps1`). On Linux, `wonderwerk.sh` gives itself the
icon in Nemo, Nautilus and Caja. The `.ico` is made from `packaging/wonderwerk.svg`; make it again when
that changes. The window's icon is rendered from it by itself.

On Windows, warnings that a "tarball content" or "tree hash" does not match are harmless: Windows lets
Julia make no symbolic links without developer mode.

From a checkout, puzzle files are read again on the way back to the puzzles, and what you do is logged;
see [Adventures](20-adventures.md). How things look is in [Pictures](40-pictures.md), how it fits
together in [Architecture](10-architecture.md), and what is tested where in [Testing](30-testing.md).

The project layout comes from [BestieTemplate](https://github.com/JuliaBesties/BestieTemplate.jl).
