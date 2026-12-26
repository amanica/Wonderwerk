# Playing

How the game behaves, in more detail than the README. How it is built is in
[Developing](35-developing.md) and [Architecture](10-architecture.md). In the game, the **?** button in a puzzle, the
**Help** button on the puzzle list, or H or F1 show the controls.

## Puzzles

Each puzzle has a goal, mostly to get the ball into the basket, and an inventory of parts to do it with.
Puzzles open one after another: a puzzle opens once all before it are solved.

Where the window has room, a level plays by itself beside the list of puzzles, one after another, as it
is before anything is changed: the open puzzles and the next locked one. Pointing at one of those shows it.
It starts at a random one. After a puzzle as it is, your three newest layouts of it play too, oldest
first: the parts glide slowly into place one by one, then the machine runs.

## Parts

Parts with a green outline can be dragged; the others are fixed. Blue marks the part under the mouse or
chosen. Point at one for its round buttons, or click or tap it to keep them there until you click beside
it. Drag the handles at the ends of a plank to make it longer or shorter.

Parts cannot overlap: one that is dropped a little into another slides out of it, or else goes back.
Planks may meet end to end, so that a slope of several is smooth. Rest the mouse near the edge of the
board, also while holding a part, and the view slowly scrolls that way.
Nor can a part hang over the edge of the level: one dropped there comes back inside. While a part is in
the way or over the edge its outline is red, and so is a turn arrow when the part would run into another.
Turning it anyway moves it out of the way too, or else it does not turn. Changing a part rewinds by
itself.

A faint crown in a level is a bonus: get a ball to touch it on its way. A crown that is filled means the
bonus goal is met so far.

With a finger, buttons and handles react to a wider area around them.

## Large levels

When zoomed in, the view follows the ball while playing. It starts at once when you press play, waits
while you scroll, drag or point at something, and goes on half a second later. Moving the mouse over
nothing, using the panel on the right or moving the minimap does not stop it; while you hold the minimap
the view stays where you point. In large levels a slider makes time go up to eight times faster.

## Controls

Rest the mouse on a button for half a second and a tip says what it does.

| Key | Does |
|---|---|
| SPACE | play or pause; play again once everything has stopped |
| R, or click the background | rewind, keeping your changes; right after starting over, R or the rewind button brings your build back |
| double-click the background | play from the start |
| BACKSPACE | start the level over |
| Q, E | turn the plank or brick under the mouse, or else the selected one, anticlockwise, clockwise |
| X | put the part under the mouse, or else the selected one, in the inventory |
| N | next puzzle |
| Ctrl+S | save how your parts are laid out |
| ESC | close the help, or else go back to the puzzles |
| H, F1 | show or hide the help; any click also hides it |
| mouse wheel, arrow keys | scroll the list of puzzles (or drag its bar), or the level when it is larger than the window; Shift and the wheel go sideways. The scroll bars and the empty space can be dragged too. Over the panel on the right, the wheel scrolls that when the window is short |
| Ctrl and mouse wheel, Ctrl+0 | zoom, show the whole level; also with the buttons in the top right of the board, under the minimap when there is one; hold plus or minus and drag up or down to zoom further. When zoomed in, click or drag on the minimap to look elsewhere; drag its border to move it with the buttons |

## Progress

What you did in each puzzle (solved, crowned, how long and how many tries) is remembered in
`~/.wonderwerk`, one file per puzzle. Delete that folder to start afresh.

### Players

Several people can play on one computer, each with their own progress and saved layouts. At first you play
as the computer's user; the **Player** button beside Help on the puzzle list says who is playing. Click it
to pick someone else, or **+ New player** to type a name and press ENTER. The game starts as whoever played
last. The computer's user keeps `~/.wonderwerk` itself; everyone else gets `~/.wonderwerk/players/<name>/`.
The red cross on a player's row deletes them with all their progress, once you confirm with **Delete**;
**Keep**, a click elsewhere or ESC leaves them be. The computer's user cannot be deleted, and deleting
whoever is playing switches back to the computer's user.

## Saved layouts

The disk button at the top of the panel, or Ctrl+S, saves how your parts are laid out, solved or not;
it blinks blue whenever a layout is saved, and the folder button when one is loaded; both sound like an
old floppy drive. When a solve saves itself, the drive waits for the fanfare's last chord. The folder button left of it lists the layouts saved for the puzzle: any you
saved, and every layout that solved it, saved by itself and marked "(auto save)". Each shows when it was saved, whether it
solved the puzzle (with a crown for the bonus) and how many parts you placed. Point at one to see it on
the board, click it to lay the parts out like that again; the red X deletes it. Drag the list by its
title to see what it covers. The same layout is saved only once.

A layout keeps the puzzle as it was, in `~/.wonderwerk/<adventure>/saves/<puzzle>/`. When the puzzle has
changed since, the list says "an older puzzle", and clicking it opens the puzzle as it was then, which
counts for nothing.

## Updates

The puzzle list shows which version runs. When there is a newer one, it says so. In the downloaded game,
click that to update: it downloads while you play on, and once you are back on the list of puzzles it
closes, installs the new version and starts it. Playing from source, start the game again to get it.

## Uninstalling

On Windows, uninstall it like any program: Settings, Apps, Wonderwerk. On Linux, right-click Wonderwerk
in the menu and choose Uninstall Wonderwerk, or run the game or the downloaded file with `--uninstall`.
Both ask whether to keep your saved progress and the logs of how you played, in `~/.wonderwerk`.

## When it does not start

Run the downloaded file with `--self-test`: it then plays by itself and reports what fails. With
`--install` it installs without playing.

On an old graphics card the game first prints some GLFW warnings and then starts again by itself,
drawing more slowly on the processor. From then on it starts that way straight away.

On Windows, a warning about an unknown publisher is expected: the program is not signed.
