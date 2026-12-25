# Adventures

An adventure is a series of puzzles with a theme and its own parts. A puzzle is a goal, some
parts that are fixed in place, and an inventory of parts the player may add.

Puzzles are played in order: each one opens once all before it are solved. The tutorial, Oupa's workshop, comes first. The other themes are ideas, not decisions.

A themed adventure tells its story in two ways. Each puzzle has a simple background picture behind the
level, such as a kitchen wall or a workbench, faint enough that the parts stand out. And its goal is
written in the theme's own words: "Wake the cat before the toast burns", not "Get the ball into the
basket". Like every goal, it still never says how to solve the puzzle.

The tutorial is Oupa's workshop: the player helps Oupa, who builds wonder machines and has lost his
marbles all over his workshop, backyard and attic, the three backgrounds its puzzles share. Goals and
hints speak of Oupa's marbles, planks and bricks; the parts keep their own names.

The hints tell part of the story too. The bonus is a side quest with a reason of its own: where a
ball has to touch a crown, something Oupa lost lies there as a prop, "Oupa has dropped his glasses
too", and the crown over it only marks the spot, so the words need not name it. Bonus goals that count
parts or broken bricks get a reason as well: "Oupa needs the other bricks for the garden wall".

## Oupa's workshop, the tutorial

Only simple parts. Each puzzle teaches one thing, with hints that move on once the player has done
what they say. Without input for ten seconds the next hint shows instead. Controls stay hidden until a puzzle needs them, so that the screen starts simple.
`adventure.toml` says which puzzle unlocks which control, for itself and every puzzle after it. It can
also unlock `precision`: from then on a solution needs only 5 pixels of wiggle room instead of 10, so
the player has to place parts more carefully. A puzzle that is meant to be fiddly can ask for less
itself, with `wiggle_room = 2` for instance; "In the way", where bricks must land at the right moment,
does. Making
bricks shorter is kept for a later puzzle.

Every puzzle has a bonus goal, which earns a crown in the puzzle list. Mostly a ball has to touch a faint crown
on its way, which the obvious solution misses; in brick puzzles it is fewer bricks, in Too big
breaking both bricks, and in The gate a brick dropped past a crown high up. Earning it makes a crown grow out of the middle of the screen.
When the goal counts parts, a crown beside the word Inventory stays lit while the player is within it.
Once a brick breaks, a count shows in the top left of the board; with a goal of breaking bricks, a
crown beside it lights up when enough have broken. The crown counts only
for balls, because a brick could simply be dropped onto it, and no part can be placed against it.

| Puzzle | Teaches |
|---|---|
| Oupa's lost marbles | dragging, turning, play and reset, with a single ramp |
| Mind the gap | taking a part from the inventory |
| Out of reach | making planks longer and shorter |
| Up it goes | the seesaw: a heavy ball lands on it and throws a light one onto a shelf |
| The wall | bricks: one dropped on a seesaw throws a ball over a wall, and a ramp brings it to the basket |
| Far side | stacking bricks to fill a gap |
| Too big | hard and soft: a brick only breaks when it falls far onto steel or another brick; its rubble pours through a funnel that stops a whole one |
| Over the top | half bricks, and covering the gaps between bricks: a tower of a whole and a half brick per layer |
| The long way down | zooming, scrolling and making time go faster, to find two faults that hardly show from afar, and a missing ramp to put in. A big level that can frustrate, so it waits until the player is hooked |
| Up the chimney | balloons, and balance: a wall that leans over a rising balloon, with its gaps covered and weight on the right, carries it past hanging spikes to the opening |
| Shut tight | a chain reaction, and squashing a balloon: one brick throws the ball onto a shelf, where a seesaw gate that a trapped balloon holds shut stops it; the other brick lands on the gate and pops the balloon, and the gate opens. The balloon sits just above a plank: a brick resting on the gate cannot squash it enough, so one has to fall from high up to pop it, and the gate stays shut until it does. The crown is for throwing high and catching the ball with the ramp. Decoys: a look-alike seesaw whose balloon pops easily but opens nothing, and hints that ask instead of tell |
| In the way | balancing: a seesaw starts tilted over the ball's lane, and either end that dips blocks the ball. Equal weight does not turn it and its hinge is stiff, so the player drops bricks from different heights: weight on the high side turns it, and weight landing on the other side as it comes level stops it there. A post over the hinge leaves no room for a brick in the middle. The bonus is a brick near the middle against one half twice as far out |
| The gate | timing: a seesaw gate shuts the lane; a brick has to tip it as the ball arrives. One brick on the gate and the other dropped from far up, or both bricks balanced on the gate; both found by playing it. Little wiggle room (3 pixels). The crown hangs high up, for a dropped brick to touch, and is four times the usual size so that it shows with the whole tall level in sight. Decoys: a spare ramp too short to carry the ball over the gate, and hints that ask instead of tell |
| One thing leads to another | chain reactions: moving a shelf drops a brick onto a seesaw gate, which lets a heavy marble go; it has to be helped onto a seesaw that throws the last marble, which has to be caught into the basket. The brick has to be caught too, or it lands on that seesaw first and flings the last marble away. The bonus sends the brick on down the shelf and a steel ramp to Oupa's crate; that way leaves the heavy marble a narrow path, so the puzzle asks for 4 pixels of wiggle room |
| Over the top again | wedges, bricks cut from corner to corner: four planks bring the marble down from high on the left, then it has to climb a slope of bricks and wedges over a wall that one wedge cannot clear, into a basket right behind it. The bonus, Oupa's keys above the wall, needs an upright brick and the small wedge at the top |
| later | see [Ideas](25-ideas.md) |

### The journey

The tutorial is the player's journey from "what can I touch?" to "I can build a machine". Each stage
gives a quick win first, then asks a little more of the same thing, and the next stage starts gently
again.

1. **Hands on** (Oupa's lost marbles, Mind the gap, Out of reach, Up it goes): move, turn, take and
   stretch a part, and see a seesaw throw. Every puzzle is solved within a minute or two, so the
   player is hooked before anything gets hard.
2. **Bricks** (The wall, Far side, Too big, Over the top): a brick as a weight, a step, something
   that breaks, and a wall that has to hold together. The skill grows from dropping one brick to
   building a tower with the gaps covered.
3. **Looking closely** (The long way down): a world bigger than the screen, zooming, scrolling and
   time going faster, to find faults that hardly show from afar. It is fiddly, so it waits until the
   player is committed. Zooming and going faster are there from the first puzzle, as a level opens
   zoomed in to cover the board.
4. **Weight and air** (Up the chimney, Shut tight, In the way): balloons that rise, chains of
   cause and effect, and weight that has to be balanced. From here on parts have to be placed more
   precisely; these puzzles use everything learned so far.
5. **One thing leads to another**: a machine of several steps, which the player starts and mends
   link by link.

A new puzzle joins the stage whose skill it practises, or starts a new stage if it brings something
new. The puzzles page shows a small rev counter for every puzzle the player has played, green on the
left and red on the right, with its needle at the puzzle's `difficulty`, so the climb can be seen
without spoiling a puzzle beforehand. Pointing at it says how hard the puzzle is in a word or two, from
"easy" to "super hard", and no more. Once every puzzle of an adventure is solved, its name turns green
with a tick beside it, and a crown joins it once every bonus goal is met too.

### Keeping the puzzles in order

An adventure is a journey in which the player learns skills, one at a time, and then uses them together.
Puzzles that share a new part or skill stay together: the first one introduces it gently, and the next ones
build on it. So the difficulty climbs overall, but may dip where something new is introduced; "Far side",
the first puzzle about stacking bricks, is easier than "The wall" before it, and stays there. A new puzzle is
put where it fits, not at the end: check what it teaches, its controls, its wiggle room and how many steps
its chain has against its neighbours.

`difficulty(puzzle)` rates a puzzle from 0 to 100%, and the tests warn (without failing) when a puzzle is more
than 5 points easier than the one before; such a warning asks for a look, and a puzzle that introduces
something new may well stay where it is. It mixes how many changes the simplest solution makes (25%), how
many parts move by themselves (20%), how little wiggle room it allows, from 10 pixels down to none (20%),
how big its world is, counting in full from five times the usual (15%), how many controls there are (10%)
and how many parts the player can choose from (10%). It is a rough guide: counting changes makes
brick laying look hard, and it cannot see how hard a chain reaction is to work out. Factors still to
add are in [Ideas](25-ideas.md#Rating-the-puzzles).

### Why a narrow post teaches interleaving

Bricks in a wall should cover the gaps of the layer below. In "Over the top" each layer of the tower is a whole
and a half brick, and the post under it is narrower than that. Gap on gap makes two separate columns that both
hang over the edge, so they split apart. Swapping whole and half in each layer ties them together. The ball
starts far away, so that a loose tower has fallen before it arrives. Ideas that were simulated and dropped:

- **The same tower on flat ground:** gap on gap stands just as well, even 9 layers high under a heavy ball.
- **Wind:** two bricks wide, interleaving only helps clearly from 7 layers on; one and a half wide, from 9.
- **A heavy ball that rolls into a wall, or drops on it:** loose towers are as strong as an interleaved wall.
- **Mortar:** if it also sticks to the brick beside, it takes the difference away.

## Puzzle files

Each puzzle is a file in `adventures/<adventure>/`, played in the order of the file names. They are read
while the game is compiled, so the packaged game needs no extra files. Played from a checkout, the game
reads them again whenever it goes back to the list of puzzles or a puzzle is started over, so a change
shows without restarting the game; a file it cannot read leaves the puzzles as they were and prints why. `oupas-workshop/01-oupas-lost-marbles.toml` is
a complete example. A wedge is a brick cut from corner to corner, `kind = "wedge"`, with an optional
`length` like a brick; lying flat, its slope rises to the right.

The files are TOML, but only the part of it they need: names, text in double quotes, numbers, `true` and
`false`, lists, `{ inline = "tables" }`, `[table]` and `[[list of tables]]`, and comments.
`src/puzzles/toml_reader.jl` reads that part into values of one type, because the packaged game reads
puzzles too, the ones kept with saved layouts, and a general TOML reader cannot be trimmed.

Played from a checkout, the game also logs what the player does, in a file for each puzzle and day in
`~/.wonderwerk/log/`, such as `20261223-the-gate.log`: an action a line after the time, as
`2026-12-23T10:37:19 take "brick 1" to [612, 340]`. The actions are `open`, `take`, `move`, `turn`,
`resize`, `put back`, `play`, `solved`, `reset` and `close`. After `solved` and `reset` a `where` line
says where every ball, brick and balloon was then, such as `where ball 1 [100, 32], brick 1 [300, 26] turned 0`; a part is logged once it is let go, not
while it is dragged. Puzzle titles in an adventure are different, as these files and the progress files
are named after them. A puzzle or adventure can still be renamed: progress that is not under the new
name is looked for by the puzzle's hash, and moved.

| Section | Holds |
|---|---|
| `title`, `goal` | what the player reads |
| `world` | width and height of the level; `[900, 600]` if left out |
| `background` | a drawing from the adventure's `backgrounds` folder, or `adventure/name` for another's, drawn faintly behind the level; none if left out |
| `draft` | `true` while the puzzle is still being made: it is always open, says "draft" on its card, can be changed in the game's editor, and is left out of the fairness and order checks and of the packaged game |
| `controls` | what the player can do besides dragging and playing: `turning`, `inventory`, `resizing`, `zooming`, `speeding`. In an adventure only those this puzzle alone has, besides what `adventure.toml` unlocks; on its own all of them if left out |
| `[bonus]` | `goal` in words, and `crown` (where a ball has to touch it; a brick instead with `crown_for = "brick"`; bigger with `crown_size`, 10 if left out), `most_parts` (how many parts the player may place or change) or `broken_bricks` (how many have to break first) |
| `[[hint]]` | advice, shown until the player has `moved`, `turned`, `taken`, `started`, `reset`, `resized`, `selected` a part, `zoomed` in or `sped_up`; without `until` it stays until the puzzle is solved |
| `[[fixed]]` | parts the player cannot change; planks get bolts |
| `[[movable]]` | named parts on the board that the player may change, drawn with a green outline |
| `[[inventory]]` | named parts the player may add; copies that share a name are numbered, `ramp #1`, `ramp #2`, and a step may name one copy or, by the shared name, the next one |
| `[[solution]]` | named steps: `move` and `take` with `to`, `turn` with `clockwise` or `anticlockwise`, `resize` with the new `length` (the left end stays in place) |

Positions work as in a graph: `[0, 0]` is the bottom left of the world, and `y` points up. Angles are
in degrees, and positive is anticlockwise, so a ramp that goes down to the right has a negative
angle. One turn is 7.5 degrees, or 45 for a brick, and a seesaw can start at most three turns from level. Players make
planks 40 to 600 long, in steps of 20; a puzzle may start with another length. Seesaws keep theirs.
A ramp is wood, or steel with `material = "steel"`. Bricks are 80 by 40, and
can be made shorter: 60 or 40; one that nothing holds up falls once the machine runs.
A brick that falls more than 300 in one go onto something hard breaks into rubble. Steel, bricks, baskets
and the floor are hard; wood, seesaws and balls are not.
When it lands with the middle third of its length on an edge, 150 is enough.
A `balloon` (with `radius`) rises and slides along the underside of whatever is above it. It flies
away through an `opening` (with `width`), which solves the puzzle as a basket does, and pops on
`spikes` (with `length`), which point down, or when it is squashed: a brick that lands on it, or
rests on it, against the floor or anything else. A blow from one side alone only pops it when it is
very hard, such as a brick falling from about 2000 pixels up. Spikes are steel and as solid as a
plank: other parts land on them, and nothing can be placed on them.
A `prop` is a drawn object of the theme, from the adventure's `props` folder (or another's, as
`adventure/name`), with `picture`, `width`, `height`, and `at` the middle of its bottom. An `angle`
turns it anticlockwise around its middle, in degrees, solid box and all. With
`solid = true` it is in the way like a fixed part: a soft box of that size that parts land on and
cannot be placed into, drawn in full colour. Otherwise it is only to look at, drawn a little faint,
and does not change the puzzle, so its player's progress stays when it is added or moved. Props let a
background be shared by many puzzles while each tells its own bit of the story.

### Editing a draft in the game

Run from a checkout, a draft puzzle has an **Edit** button below Restart (or press TAB). The editor shows every
part on the board where the file puts it: fixed parts as when playing, movable ones outlined in green with
their name. The player's inventory is the **inventory editor**, a window on top of the board: drag it by its
title bar, which turns blue under the mouse, and fold it away with its button.

- Drag any part, or the bonus crown, to move it; parts land on whole pixels. Drag empty space to look
  elsewhere; the wheel, the zoom buttons and the minimap work as when playing, also in a puzzle that has not
  unlocked zooming yet. The floor stays along the bottom, and a level has only one: the floor box selects it.
- **Drag in parts** in the panel is an endless box, with a picture of each kind of part: drag one onto the
  board, or straight into the inventory editor. A part dragged off the board, onto the panel, is taken out
  of the puzzle.
- Click a part to select it. Round buttons above it turn it, make it smaller or larger, and take it out;
  Q/E, - and + and DEL or X do the same. Hold a size button and drag: up or right does more, left or down
  less. Hold a turn button and drag as if pulling a wheel round: up on the left one turns clockwise, up on
  the right one anticlockwise. M, or the button under Play, makes it movable or fixed again.
- Ctrl+click adds a part to the selection, or takes a selected one out of it. With Shift held, drag a box:
  everything it touches is selected, but the floor. Parts selected together move together when one is
  dragged, turn around their middle in the steps of a plank, all grow or shrink as much as the one with the
  round buttons and spread out or close up as much, so that what fits together still does, and are taken
  out together. Bricks among them keep their size, and take the angle a brick can have nearest to where
  they would have turned.
- The arrow buttons beside the help button, or Ctrl+Z and Ctrl+Shift+Z (or Ctrl+Y), undo and redo the
  changes; a drag is one change. Resting the mouse near the edge of the board scrolls the level that way.
- A prop also has a picture button, which opens every picture its adventure has, to scroll through with the
  wheel and pick one; a scroll bar shows when they do not all fit, and its X button or ESC closes them. Drag the card by its title, which turns blue, to see what it covers. A selected prop or basket has square handles: the one on its side
  changes the width, the one on top the height, the corner both. A prop keeps its middle, around which it
  turns; a basket keeps its bottom.
- In the inventory editor each kind of part has a row with how many there are, which its - and + buttons
  change. A part dropped there joins the row of one just like it, or gets a row and a name of its own. Drag a
  part out of a row to put one on the board as a movable part. A selected row has round buttons beside the
  window that turn or resize all its copies.
- **Play** (TAB) plays the edits without saving them; **Edit** comes back to them. The panel says whether
  they are saved. The disk button beside the help button, or Ctrl+S, saves the file; **Reset** forgets the edits and goes back to the file
  as last saved.

Until they are saved, edits are kept in a copy of the puzzle's file in the system's temporary folder
(`wonderwerk-edits`), so leaving the puzzle, or the game, does not lose them, and the puzzle list and
Restart play them too. Saving or Reset removes the copy.

Saving rewrites only the `[[fixed]]`, `[[movable]]` and `[[inventory]]` sections, where the first of them was,
each part with the comment that was above it, and the crown's place in `[bonus]`. Everything else in the file
stays as it is: title, goal, hints, solutions and other comments. A part that becomes movable is named after
its kind; solutions name parts, so rename it in the file if a solution needs it.

## What makes a puzzle fair

`problems(puzzle)` in `src/puzzles/fairness.jl` checks this, and the tests demand that it finds nothing:

- It does not solve itself.
- No movable part overlaps another part at the start, and no fixed ball or brick starts inside
  another part.
- No hint or solution needs a control that the puzzle hides.
- It has two solutions that differ in which parts they change, or how. The same part in a nearby
  place does not count; more than 100 pixels away, as a brick dropped from far higher up, it does.
- Each solution is carried out with the player's own actions, from the starting position, and works.
- If it has a bonus goal, one solution meets it and another does not.
- Each solution has wiggle room: every part in it can be 5 and 10 pixels off, in eight directions,
  and it still works; after `precision` is unlocked, only 5, and less where the puzzle says so.

Not checked, but asked of every new puzzle:

- Its title and goal say what to achieve, never how. "Get the ball into the basket" is a goal;
  "Keep it level" or "Drop a brick" gives the answer away. Titles stay vague, and only hints may
  point the way.
- Once the tutorial has taught the basics, at least one decoy: a part that looks useful but is not,
  so that the way to solve it is not obvious at a glance. [Ideas](25-ideas.md) lists kinds of decoys.
- From here on, a chain reaction: the player sets one thing going, which sets off the next, and so
  on, several steps before the goal; see below.

## Chain reactions

The fun of a contraption is watching one thing lead to another: a brick drops, a gate opens, a marble
rolls, falls, and throws another. New puzzles should have several such steps between what the player
does and the goal, and the player's part should be to start the chain or to mend a link in it, not to
carry the ball the whole way. [Planned puzzles](26-planned-puzzles.md) keeps the ones being worked on.

A good puzzle is like a maze. Each stage the player gets working leads to the next, and the way
there has a dead end or two: something that seems to work but sends the chain the wrong way, or a fix
for one stage that has to be adjusted once the next one runs. In "One thing leads to another" the
brick that opens the gate lands on the last seesaw and spoils the throw, so the player has to go back
and catch it.

What carries a chain in the physics as it is, learned while building "One thing leads to another":

- **Falling is what gives a link its strength.** A brick or heavy marble that falls onto a seesaw
  throws a lighter one; the thrown one only rises a few hundred pixels and lands gently, too gently to
  throw a third. Put a fall between two throws: a shelf, a ramp and a long drop.
- **Balls do not move bricks.** A marble rolls over or stops at a brick, flat or on its end, however
  fast it comes. A brick standing on its end tips only past about 27 degrees, so a row of them does
  not fall like dominoes. A brick does not slide off a tilted seesaw either. Bricks move by falling.
- **Gates and balloons** are good middle links: a seesaw gate that a falling brick opens ("The
  gate"), a balloon that a brick pops ("Shut tight").
- **Shut off the shortcut.** A loose brick from the inventory can usually be dropped straight onto
  the last link, which skips the chain. Start the chain with fixed parts instead, such as a brick held
  up by a plank the player moves away, and give the player the parts that mend a later link.
- `bin/puzzle.sh` traces a run and sweeps a part over many places, which finds what works far
  faster than trying by hand.
- Keep each part that has done its work out of the way of the next: a brick that opened a gate needs
  somewhere to land that is not in the marble's path.

## Our own work only

No names, pictures, sounds or puzzles from any other source. Anything that
comes from outside needs a licence that fits GPL 3, and is listed in `packaging/THIRD-PARTY.md`.

## Around the house

Pets and household objects. Each animal is a part with simple, predictable habits:

| Part | Possible behaviour |
|---|---|
| Cat | runs at a mouse; jumps away from noise and knocks things over |
| Mouse | runs to cheese, away from a cat |
| Dog | chases balls; its bark scares the cat |
| Bird | flies up when startled, lifting whatever hangs from its perch |
| Snake | hides when seeing movement, strikes when cornered, may sneak up on mouse or birds, flee from cats and dogs |
| Electric guitar | needs power and something to hit the strings; the noise startles animals and shakes loose parts |

Sound then becomes a way to pass a signal, like a push or a rope.

## Garage and drag racing

Design an engine, then race it. Possible steps:

1. Make a crankshaft turn: pistons, rods and a flywheel.
2. Time it: valves and spark driven by a belt.
3. Choose gears and weight for a drag strip.
4. Race it, side by side with real opponents: a friend's saved engine, or rivals built for the game.

This needs fast rotating joints, which are harder to keep stable than falling balls. A small
prototype should come before any puzzle design. Combustion would be a simple timed push, not real
thermodynamics.

## Science lab

Each step adds one idea, learned by using it.

| Idea | Parts | How hard to build |
|---|---|---|
| Levers and mechanical advantage | seesaws with a movable pivot | easy |
| Pulleys | ropes, single and double pulleys | fairly easy |
| Gears and belts | gears, cranks, motors | fairly easy |
| Simple circuits | battery, switch, lamp, motor, buzzer | easy; on or off is enough at first |
| Pneumatics | bellows, balloon, piston, air cannon | medium; pressure as one number per container |
| Hydraulics | two pistons joined by a pipe | medium; the same idea, but liquid does not squeeze |
| Chemical reactions | vinegar and baking soda, a fizzing bottle rocket | medium; a mix that makes gas, which then pushes |

Real flowing water is hard and slow to simulate, so pipes only pass on pressure and amounts.

## Suggested order

Levers, pulleys and gears from the science lab first, since every other theme uses them. Then
around the house, then the garage.
