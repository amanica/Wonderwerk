# Wonderwerk

A free puzzle game about building contraptions from balls, ramps, seesaws, ropes and belts.
Written in Julia. Early days: there is a tutorial with two quests.

## Playing

```sh
bin/play.sh
```

Wooden parts can be dragged; steel parts are fixed. Point at a wooden part for its round buttons.

| Key | Does |
|---|---|
| SPACE | play or pause |
| R | put everything back |
| Q, E | turn the ramp under the mouse anticlockwise, clockwise |
| X | put the part under the mouse in the inventory |
| N, ESC | next quest, choose a quest |

### On a computer without Julia

`bin/package.sh` makes `dist/wonderwerk-linux-x86_64.run` for 64-bit Linux from about 2022 or
newer, such as MX Linux 23. Copy that one file to the other computer, make it executable and run
it. It unpacks itself into `~/.cache/wonderwerk` the first time.

If it does not work there, add `--self-test`: it then plays by itself and reports what fails.

## Developing

Needs [juliaup](https://github.com/JuliaLang/juliaup) with Julia 1.13, or set `JULIA` to the Julia
command to use. The package, `test`, `docs` and `packaging` form one Julia workspace.

| Command | What it does |
|---|---|
| `bin/test.sh` | the fast tests |
| `bin/play.sh --self-test` | plays in a real window by itself |
| `bin/package.sh` | makes the single-file game |
| `bin/test-package.sh` | tries that file in a container without Julia; needs podman |
| `julia +1.13 --project=docs docs/make.jl` | builds the docs |

Design notes are in [`docs/src`](docs/src/10-architecture.md). The project layout comes from
[BestieTemplate](https://github.com/JuliaBesties/BestieTemplate.jl).

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE).
