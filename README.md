# Wonderwerk

A free puzzle game about building contraptions from balls, ramps, seesaws, bricks, ropes and belts.
Written in Julia. Early days: there is a tutorial.

## Playing

```sh
bin/play.sh
```

On the `main` branch this first fetches the newest version, if there is one. Without a network, or when
your own changes are in the way, it plays the version that is there. `WONDERWERK_UPDATE=no bin/play.sh`
does not look for a newer one.

Where the window has room, a level plays by itself beside the list of quests, one after another, as it
is before anything is changed: the open quests and the next locked one. Pointing at one of those shows it.

The main screen shows which version runs: the last commit and its time, with "+ changes" when files
differ from it. The game asks GitHub, at most once an hour, whether there is a newer build. The packaged
game then offers a link to download it; from a checkout it says to start again, which updates it.

Parts with a green outline can be dragged; the others are fixed. Blue marks the part under the mouse or chosen. Point at one for its round
buttons, or click or tap it to keep them there until you click beside it. Drag the handles at the ends of a plank to make it longer or shorter. Parts cannot overlap: one that
is dropped a little into another slides out of it, or else goes back; while it is in the way its
outline is red, and so is a turn arrow when the part would run into another. Turning it anyway moves
it out of the way too, or else it does not turn. A faint crown in a level is a bonus: get a ball to touch it on its way. A crown that is filled means the bonus goal is met so far. Changing a part
rewinds by itself.

With a finger, buttons and handles react to a wider area around them.

When zoomed in, the view follows the ball while playing. It starts at once when you press play, waits while
you scroll, drag or point at something, and goes on half a second later. Moving the mouse over nothing,
using the panel on the right or moving the minimap does not stop it; while you hold the minimap the view
stays where you point. In large levels a slider makes time go up to eight times faster.

| Key | Does |
|---|---|
| SPACE | play or pause; play again once everything has stopped |
| R, or tap the background | rewind, keeping your changes; right after starting over, R or the rewind button brings your build back |
| double-click the background | play from the start |
| BACKSPACE | start the level over |
| Q, E | turn the plank or brick under the mouse, or else the selected one, anticlockwise, clockwise |
| X | put the part under the mouse, or else the selected one, in the inventory |
| N, ESC | next quest, back to the quests |
| mouse wheel, arrow keys | scroll the list of quests (or drag its bar), or the level when it is larger than the window; Shift and the wheel go sideways. The scroll bars and the empty space can be dragged too. Over the panel on the right, the wheel scrolls that when the window is short |
| Ctrl and mouse wheel, Ctrl+0 | zoom, show the whole level; also with the buttons under the minimap. When zoomed in, click or drag on the minimap to look elsewhere; drag its border to move it with the buttons |

### On a computer without Julia

Download the newest build, made after each push to `main`:

- Linux: [wonderwerk-linux-x86_64.run](https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-linux-x86_64.run)
- Windows: [wonderwerk-windows-x86_64-setup.exe](https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-windows-x86_64-setup.exe)

On Linux, a browser saves the file without permission to run it. Either run it with `sh`, or download and
play in one go from a terminal:

```sh
curl -LO https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-linux-x86_64.run
sh wonderwerk-linux-x86_64.run
```

Or make it yourself: `bin/package.sh` makes `dist/wonderwerk-linux-x86_64.run` for 64-bit Linux from about 2022 or
newer, such as MX Linux 23. Copy that one file to the other computer and run it with `sh`, or make it
executable and run it. The first time, it installs the game into `~/.local/share/wonderwerk` and adds it to the menu,
with an icon, under Games; then it plays. Later, start it from the menu; the downloaded file can go.
A newer file installs over the old version the same way. `--install` installs without playing.

If it does not work there, add `--self-test`: it then plays by itself and reports what fails.

The game draws with OpenGL 3.3. If the graphics card is too old for that, it first prints some GLFW
warnings and then starts again by itself, drawing on the processor. That needs Mesa, which nearly every
Linux desktop has. It remembers that, and from then on starts that way straight away.

From a checkout, `bin/install.sh` adds `bin/play.sh` to the menu. The first time, `bin/play.sh`
downloads and compiles for a few minutes and shows how far it is.

### On Windows

The setup program above is for 64-bit Windows 10 or newer. It installs for one user and needs no
administrator. Windows may warn about an unknown publisher, because the program is not signed.

From a checkout, with Julia installed through juliaup, `bin\play.cmd` plays. The first time it downloads
and compiles for a few minutes and shows how far it is. Warnings that a "tarball content" or "tree hash"
does not match are harmless there: Windows lets Julia make no symbolic links without developer mode.

## Developing

Needs [juliaup](https://github.com/JuliaLang/juliaup) with Julia 1.13, or set `JULIA` to the Julia
command to use. The package, `test`, `docs` and `packaging` form one Julia workspace.

| Command | What it does |
|---|---|
| `bin/test.sh` | the fast tests |
| `bin/play.sh --self-test` | plays in a real window by itself |
| `bin/package.sh` | makes the single-file game |
| `bin/test-package.sh` | tries that file in a container without Julia, also as if the graphics card is old; needs podman |
| `julia --project=packaging packaging/package-windows.jl` | on Windows: makes the setup program; needs Inno Setup 6 |
| `julia --project=packaging packaging/test-windows.jl` | on Windows: installs it in a temporary folder and lets it play |
| `julia +1.13 --project=docs docs/make.jl` | builds the docs |

What you did in each quest (solved, crowned, how long and how many tries) is remembered in
`~/.wonderwerk`, one file per quest. Delete that folder to start afresh.

To change how things look, see [Pictures](docs/src/40-pictures.md).

Design notes are in [`docs/src`](docs/src/10-architecture.md). The project layout comes from
[BestieTemplate](https://github.com/JuliaBesties/BestieTemplate.jl).

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE).
