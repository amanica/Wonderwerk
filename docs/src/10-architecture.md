# Architecture

What is decided, and why.

## Layers

```text
screen, mouse, sound  (raylib)
        |
game: parts, machine, puzzles, adventures
        |
physics interface
        |
Chipmunk adapter   (later perhaps: Box2D, or our own engine in Julia)
```

- Each layer knows only the one below it. The game never mentions Chipmunk or raylib.
- The game runs without a window, so puzzles can be tested and solved headless.

| In `src` | Role |
|---|---|
| `physics/` | the physics interface, and Chipmunk behind it |
| `machine/` | the parts and the running machine |
| `puzzles/` | puzzles, reading them from `adventures/` with our own TOML reader, and checking that they are fair |
| `workbench/` | arranging parts, buttons, hints, playing and pausing; `dialog.jl` is the card that the prop pictures and the saved layouts share |
| `progress.jl` | remembering what the player did in each puzzle |
| `saved_layout.jl`, `saves.jl` | layouts the player saved, with the puzzle as it was: the file format, then saving, loading, listing and previewing them |
| `game.jl` | choosing a puzzle and going to the next |
| `screen/` | raylib, drawing, sounds, mouse and keys; only `raylib.jl` calls raylib |
| `self_test.jl`, `command.jl` | the unattended check and the command line |

The folders in `test` match those in `src`.

## World and screen

Everything in the game is in world positions, where `y` points up. Only `workbench/view.jl` knows
which part of the world is on the screen, and converts positions for drawing and for the mouse. The
window can be resized, and the world can be scrolled and zoomed. A level opens with all of it in
view, as large as possible. The panel, the text and the round buttons keep their size. Around a world
that is smaller than the window, the background and the floor simply go on; the edge shows only while
a part is held. When the window is too short for everything in the panel, the panel scrolls up and
down as a whole, with a thin bar along its right edge. A long title, goal or bonus pushes the buttons
and the inventory down; the drawing measures the words, as only it can, and the layout uses that.

A small panel lies on top of the board, in its top right corner, where baskets seldom are, with the zoom buttons, in every
puzzle that has zooming. Whenever not all of the level is in sight, a minimap stands above them. A click
on plus or minus zooms as much as a notch of the wheel; held and dragged, up or right zooms on in, left or
down out. Its border moves the whole panel, but never over a
scroll bar. All planks look alike on the minimap, so that it gives nothing away.

While the machine runs, the view then flies after a ball like a drone: the further the ball is
from the middle, the harder it speeds up, and it brakes before the end of the world. It
stays with that ball until it stops, and only then goes to another that still moves, so it does not
hop about when much happens at once. Scrolling by hand, dragging a scroll bar or empty space, zooming,
or holding the mouse button down stops this, and so does moving the mouse onto something that can be
clicked or explains itself. Moving the mouse over nothing does not, nor does anything in the panel
on the right (playing follows at once), nor moving the minimap. While the minimap is held the view
stays where it points, and follows the ball again once it is let go. Half a second after the last of
the others the view slowly picks it up again.

At a higher speed the game takes more of the same steps for each frame, so a machine ends the same way.

## The preview beside the puzzle list

`src/preview.jl` keeps a workbench of its own for the room beside the list of puzzles (`preview_area`),
zoomed to cover it as a level is when it opens. It stands still for a moment, then runs the puzzle as it starts, without
the player's changes, so it shows what the puzzle is like without how to solve it. It starts at a random puzzle (`random_preview`). Only open puzzles are shown, and the first locked one as a taste of what comes next. After
`PREVIEW_SECONDS` the next of those follows; the puzzle under the mouse plays again instead. Before it
does, the player's newest layouts of the puzzle as it is now (`preview_layouts`) play in turn, oldest first: each moved
part glides into place (`glide!`, `GLIDE_SECONDS` a part) before the machine runs. Drawing
the level takes the top left of the board (`draw_level`), and is clipped to the preview.

## Help

`src/help.jl` keeps whether the help shows (`is_helping`) on the game, so that it can cover the puzzle
list and a puzzle alike. While it shows, the first click or ESC only closes it, and nothing under it reacts
to the mouse or keys, so that it never changes a level by surprise. Its keys come from `help_rows`; the
controls table in [Playing](15-playing.md) lists the same keys in more detail, so change both together.

## Mouse and touch

raylib reports one finger as a mouse. A press on the board is a tap until it slips more than a few pixels:
then it becomes a drag of the part or of the view. A tap selects, which keeps the round buttons of a part
without hovering, and does not rewind the machine.

## No overlapping parts

`machine/outlines.jl` describes where each part is solid, and `workbench/fitting.jl` uses that when the player lets
go of a part, turns it or drags its end. A dropped part that hangs over the edge of the world first
comes wholly inside, however far that is; then it slides up to 30 pixels to the nearest place where it fits,
kept inside the edges too, or else it goes back. A turned part slides that far too (a brick that lies on something cannot turn
without rising), or else it does not turn. A red turn arrow only warns that the part will have to move. The physics engine is not asked, as nothing moves yet.
Planks are round at their ends, so two that meet at an angle would leave a dip; the last 1.2 thicknesses
of a plank's end may therefore lie on another plank's end, never on its middle.

## Scrolling at the edge

While parts are arranged or edited, a mouse that rests near the edge of the board (`workbench/edge_scrolling.jl`)
scrolls the view that way after 0.4 seconds, picking up speed. It holds still within a few pixels, so
moving along the edge does not scroll. Not while the machine runs, when the view follows a ball, nor
over the minimap or the editor's windows.

## Physics interface

The interface uses the game's terms and plain numbers; no pointers or engine types cross it.
Today it covers fixed surfaces, balls, planks that turn around their middle, and reading back
position, angle and speed. Ropes, pulleys, gears and motors come when a puzzle needs them.

Balls grip what they roll on, and a little rolling resistance stops them on a level surface after about
a screen width. The hinge of a seesaw is stiff: it stays where it is put, and where it stops,
until the weights on it are clearly out of balance, so bricks that land on both sides at the right
moments can hold it level. Chipmunk has neither, so its adapter puts a brake on the spin of balls and
planks.

An engine is one concrete world type that implements these functions. `test/physics` compares simple
scenes with theory through this interface only, so a second engine can be put through the same tests.

Engines may give slightly different motion. A puzzle is therefore only known to be solvable with
the engine it was tested on, and changing engine means solving all puzzles again.

## Rules that protect replays

- Physics advances in fixed steps, whatever the screen's refresh rate.
- The same machine always gives the same result. No randomness and no clock in the game layer.

## Small compiled programs

`bin/package.sh` compiles the game with `juliac --trim=safe`. That asks for concrete types, and for
loading the C libraries by name, because the `_jll` packages could not be trimmed on Julia 1.13.
The preference `bundled_libraries`, set only in `packaging/Project.toml`, switches to loading by
name. It also sets `IS_TRIMMED`, which leaves out what cannot be trimmed and the packaged game does
not need, such as reading the puzzle files again.

### The single file

`bin/package.sh` makes `dist/wonderwerk-linux-x86_64.run`, for 64-bit Linux from about 2022 or newer,
such as MX Linux 23: an unpacking script with the packed game behind it. The first time, it installs the
game into `~/.local/share/wonderwerk` and adds it to the menu, with an icon, under Games; then it plays.
A newer file installs over the old version the same way.
`packaging/uninstall.sh`, reached with `--uninstall` on the launcher or the downloaded file, or from
the menu item's Uninstall action, takes it out again. Saved progress and logs are the player's, so
it asks about them, as the Windows uninstaller does (`installer.iss`); quietly that one keeps them.

On GitHub, the Tests workflow runs the tests on Linux and Windows. Only on `main`, only once they pass,
and only when more than the docs changed, it goes on to make the Linux file and the Windows setup
program (`linux.yml`, `windows.yml`, which can also be started by hand) and offers them at the "latest"
release.

The game draws with OpenGL 3.3. When the graphics card is too old for that, `packaging/on-any-card.sh`
starts it again drawing on the processor with Mesa, which nearly every Linux desktop has, and remembers
to start that way from then on.

The Windows setup program installs for one user and needs no administrator. GitHub builds it, because
JuliaC cannot compile for Windows from Linux, and tries it with `packaging/test-windows.jl`. Its build
machine has no graphics card, and Windows' own OpenGL cannot draw the game, so the pipeline puts Mesa's
`opengl32.dll` and `libgallium_wgl.dll` from [mesa-dist-win](https://github.com/pal1000/mesa-dist-win)
next to the game there, at a fixed version with its checksum. The old Mesa that comes with Julia's
packages could not draw there either.

The compiler gives `wonderwerk.exe` no icon, so `package-windows.jl` puts `packaging/wonderwerk.ico`
into it with [rcedit](https://github.com/electron/rcedit), at a fixed version with its checksum. The
window's own icon, as in the taskbar, is rendered from `packaging/wonderwerk.svg` while the game
compiles, like the backgrounds (see [Pictures](40-pictures.md)).

### Asking GitHub for a newer build

On the puzzle list the game asks GitHub, at most once an hour, which commit the newest build is from, and
offers a link when it is another. Julia's `Downloads` and `HTTP.jl` cannot be trimmed on Julia 1.13:
they call functions they only know at run time (`invokelatest`, fields typed `Function`). So
`src/asking.jl` calls libcurl itself, through the multi interface, a little in each frame. The packaged
game carries libcurl and what it needs from Julia's own folder (`packaging/copy-curl.jl`). Once
`Downloads` or `HTTP.jl` can be trimmed, use that instead.

### Updating itself

A click on the news of a newer build makes the packaged game download it the same way
(`src/updating.jl`), into a `.part` file that is renamed once complete, so that half a download is never
installed. Once it is there and the player is on the puzzle list, the game closes with code 75
(`UPDATING`):

- On Linux the launcher, which `bin/package.sh` writes, tells the game where to put it
  (`WONDERWERK_UPDATE_FILE`, in `~/.cache/wonderwerk/update.run`). On code 75, and also whenever it
  starts and finds one there, it installs it with `--install` and starts the current version. An
  update that cannot be installed is deleted, and the old version plays.
- On Windows a running program cannot be replaced, so the game starts the setup program with
  `/SILENT /UPDATE=yes` and closes. Setup shows only a bar, and with `/UPDATE=yes` starts the game
  again when done; without it, as in the pipeline's test, it does not.

Without a launcher that says where to put it, such as the program started by hand on Linux, the click
opens the download page instead.

## Ropes

Chipmunk has straight ropes, conveyor belts and geared wheels. Ropes over pulleys are ours. Ropes
made of links stretch badly under heavy loads, so they are for light things and decoration.

## Remembering what the player did

Each puzzle the player has played has its own file, `~/.wonderwerk/<adventure>/<puzzle>.txt`, named
after the titles in lower case with dashes. That is for the computer's user; any other player has the same
under `~/.wonderwerk/players/<name>/`, with a `name.txt`, and `~/.wonderwerk/player.txt` names who played
last (`players.jl`). It has one `key value` per line, which a person can read:

```text
title In the way
puzzle 4f1c9a0e2b7d6c35
bonus 9e0b1d2c3a4f5e6d
solved yes
crowned no
seconds 812.4
runs 23
seconds_to_solve 640.2
runs_to_solve 17
seconds_to_crown 0.0
runs_to_crown 0
check 1a2b3c4d5e6f7a8b
```

`seconds` is how long the puzzle was open and `runs` how often its machine was started; the same is
noted when it was first solved and when its crown was first earned (0 until then). These show how
hard players find a puzzle. The last line is a check of all the others: a file that was changed by hand
is ignored, and the puzzle starts afresh. Anyone can read how the check is made, so it only stops casual
changes; without a secret, which open source cannot keep, nothing stops more.

The puzzle hash covers the size of the world and all parts with their positions, and no words; the
bonus hash also covers the bonus goal. So a puzzle has to be solved again only if the puzzle itself
changed, and its crown earned again only if the bonus goal changed. A file whose puzzle hash does not
match is ignored. Older versions kept lists of hashes in `solved`, `crowned` (once `starred`) and
`tried`; the game moves them into the puzzle files and removes them. A new kind of part, or a new property of one, has
to be added to `numbers` in `progress.jl`; doing that for an existing kind changes the hashes.

## Later

- **Materials:** steel is hard and wood is not, which only matters to a falling brick. They could also get
  their own weight, bounce and grip, so that what a part looks like tells the player what it does.
