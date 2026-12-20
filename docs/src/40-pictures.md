# Pictures

Planks are drawn with the pictures in `pictures/`. Change one, run `bin/play.sh`, and the game shows
it. The files are built into the packaged game, so run `bin/package.sh` before sharing it.

| File | Shown on |
|---|---|
| `wood.png` | ramps and seesaws |
| `steel.png` | nothing yet; meant for steel parts, see the plans in [Architecture](10-architecture.md) |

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
- Do not use colour alone to show what can be moved. The game adds the blue outline and the bolts
  itself, so leave them out of the picture.
