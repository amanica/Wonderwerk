# Ideas

New parts and puzzle ideas that came up along the way, kept for when an adventure has a place for them.
Once one is used, it moves to [Adventures](20-adventures.md).

## Parts

- **Heavy ball**, like a bowling ball. A normal ball is far too light to push a brick off a ledge or
  tip one over, so a heavy one opens chain reactions where a ball sets a brick going.
- **Domino**: a thin block, about 16 by 80, that tips over far more easily than a brick on its end, so
  that a row of them falls one after another. Bricks stand too firmly for that.
- **Rope, pulley, belt**: one at a time, each with its own puzzle.
- **Shorter bricks** made by the player, not only the half bricks the inventory gives.
- **Spikes the player can place**, to pop a balloon on purpose.

## Puzzles

- **Knock it over**: a heavy ball rolls into a brick standing on its end at the edge of a ledge, and
  it falls onto something below.
- **Bouncing off balloons**: a brick or ball that bounces off a big balloon a few times, like a
  trampoline. Tried: with a bouncier contact (0.9) between loose parts and balloons, a half brick
  bounces about 50 px off a balloon of radius 55. Free balloons get knocked aside, so they would need
  to be tied to a peg on a string.
- **Small balloons pop more easily**: the squeeze that pops one counts per unit of its mass, so a
  smaller balloon needs a gentler squash.
- **Balloon as a counterweight**: a balloon trapped under one arm of a seesaw holds the other end
  down. "Shut tight" uses it to hold a gate shut; it could as well hold up a lid, a bridge
  or a trapdoor.
- **A bank shot**: a ramp as a backboard that sends a hard throw back down. "Shut tight" uses
  a gently sloped one for its crown; a puzzle could be built around it.
- **Timed gates**: "The gate" has one. Learned: a seesaw end that dips into the ball's lane blocks it
  only when the ball meets it from outside, as that pushes the seesaw against its stop; met from under
  the seesaw, the ball lifts the end and gets through. A second seesaw could make a longer sequence of
  drops.
- **Obstacles in a building puzzle** that make it harder without letting the player skip
  interleaving the bricks.

## Decoys

Parts that look useful but are not, so that the way to solve a puzzle is less obvious. "Shut tight"
already has hints that ask instead of tell, a spare ramp, and a look-alike seesaw whose balloon pops
easily but opens nothing. Not used yet:

- spikes near a balloon that look like the way to pop it but cannot reach it
- one brick too many, that jams a seesaw when it is dropped on the wrong arm

## Screens

- Puzzles open when the mouse button is let go instead of pressed, so that the list can be dragged.
- A yellow or orange goal flag, so that a red one is not mistaken for the ball.
- Small movements: buttons that grow under the mouse, a fade between the puzzle list and a puzzle,
  a banner that slides in when a puzzle is solved.
- Dust when a brick breaks, shreds when a balloon pops, sparkles when a puzzle is solved.
- A faint paper grid or darker corners on the board.
- Fewer colours, now that some are nearly the same.
- A level editor.
- Kermis, a day at the fair, as a later theme: ring-toss buckets, the balloon stand, the gate at
  closing time.

## Rating the puzzles

`difficulty` gives each puzzle a percentage. Whatever else turns out to make a puzzle hard goes into it
as one more factor, for instance:

- how few random arrangements of the inventory solve it (the cheat searches used while designing
  puzzles are a start; a few minutes per puzzle, so not in every test run);
- how much wiggle room its solutions have beyond what is asked;
- timing: parts that have to land or meet at the right moment.
- how much there is to search in a big world: faults that only show up close, as in "The long way
  down" (its size already counts).

## Points for how a puzzle was solved

Points, or a second kind of crown, for the way a puzzle was solved rather than only that it was: few
parts and few moves for a neat solve, or many parts touched in one long chain for a grand one. A start:
count the parts the player placed and the parts that moved during the run, and show both with the solve
(the saved layouts already count the placed parts). Then decide whether a puzzle names its own par, like
golf, or the game compares the player only with themselves.

## Players' stats

Each puzzle file in `~/.wonderwerk` notes how long a player battled with a puzzle, and how many runs it
took to solve it and to earn its crown. Gathered from many players, that shows which puzzles are hard
and where the adventure is out of order, and could become a factor in `difficulty`. Ways to gather it,
always by the player's choice and without names:

- **Copy by hand:** for now, copy the folder from the computers the kids play on.
- **A button that opens a GitHub issue** with the numbers filled in, which the player can read before
  sending. It needs no secret in the game, but a GitHub account.
- **A form or small web service** that takes the numbers without an account. It needs somewhere to run.
