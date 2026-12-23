# Pictures

Planks are drawn with the pictures in `pictures/`; backgrounds and the icon are drawings, see below. Change one, run `bin/play.sh`, and the game shows
it. The files are built into the packaged game, so run `bin/package.sh` before sharing it.

| File | Shown on |
|---|---|
| `wood.png` | wooden ramps and seesaws |
| `steel.png` | steel ramps |
| `adventures/<adventure>/backgrounds/*.svg` | behind a level whose puzzle file names it, such as `background = "workbench"` |
| `adventures/<adventure>/props/*.svg` | props, the theme's objects, placed in a level like fixed parts |
| `packaging/wonderwerk.svg` | the menu's icon, and the window's |

## Drawings

Only the SVG drawings are kept in git. While the game compiles, `src/pictures.jl` renders each new or
changed one to PNG with `pictures/render.jl` (librsvg, in its own small project) and keeps it in
`pictures/cache`, named after the drawing's contents; that folder can be deleted at any time.

Backgrounds and props belong to the adventure whose folder holds them; another adventure may use them too. A puzzle names one of its own
adventure's by name, `background = "workbench"`, or another adventure's by both,
`background = "oupas-workshop/workbench"`, and any number of puzzles can share one. Draw a background 1800 by
1200, twice the usual level; the game draws it faintly behind the parts, and a level of another shape
shows the middle of its bottom part, cut rather than stretched. A new drawing shows once the game is
started again.

Make something a prop only when it has to be in different places in different puzzles, such as
whatever the side quest asks the player to find; anything that stays put, such as a wall clock, belongs
in the background. A prop is rendered 480 pixels wide, or as wide as its SVG says when that is more, as for the phone line
across the whole of The gate. Draw a prop as big as it fills its picture, with no margin; it is stretched to the `width` and
`height` the puzzle gives it, so keep those in its own proportions.

Keep the middle of a background calm, where the parts go, and leave out anything that looks like a part of the game:
the first try had a pile of bricks behind real bricks, and a shelf a ball seems to land on.

## Changing a plank picture

1. Open the file in a drawing program such as GIMP, Krita or Pixelorama.
2. Keep it 24 pixels high. The game shows it at half size, which keeps it sharp.
3. Draw over it. Dark lines of 3 pixels along the top and bottom make the edge of the plank.
4. Make the left and right ends match, because the picture repeats along a long plank. In GIMP,
   Layer > Transform > Offset by half the width puts the join in the middle, where you can paint
   over it.
5. Export as PNG under the same name.

The width is free; 256 pixels means that the pattern repeats every 128 pixels in the game.

## Rules

- Only our own drawings, or pictures with a licence that fits GPL 3; list those in
  `packaging/THIRD-PARTY.md`. The current ones were made for this game.
- Do not use colour alone to show what can be moved. The game adds the green outline and the bolts
  itself, so leave them out of the picture.
