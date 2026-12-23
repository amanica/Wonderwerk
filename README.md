# Wonderwerk

![A puzzle halfway through: a balloon, seesaws, bricks and a ball on its way to the basket](docs/src/assets/screenshot.png)

A ball sits on a plank. A basket waits far below. In between: a seesaw, a brick, a balloon, a gap.
You have a few parts in your pocket. Put them in, press play, and watch what happens.

Usually it does not work. The ball rolls off the wrong side, the brick lands too late, the seesaw tips
the other way. So you nudge a plank, turn a brick, try again, until one day everything falls into place
and the ball drops into the basket.

Wonderwerk (Afrikaans for "miracle", literally "wonder work") is a free puzzle game about building contraptions from balls,
planks, seesaws, bricks and balloons.

It is early days: there is a tutorial adventure, Oupa's workshop, so far with many puzzles, and a new one added almost every day at the moment.

## Playing

Drag parts from the inventory into the level, press SPACE to play, and R to rewind and try again. In
the game, the **?** button or H shows all the controls. [Playing](docs/src/15-playing.md) has the
details.

## Installing

### Linux

Download [wonderwerk-linux-x86_64.run](https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-linux-x86_64.run)
and run it with `sh`. Or, in a terminal:

```sh
curl -LO https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-linux-x86_64.run
sh wonderwerk-linux-x86_64.run
```

It installs the game in your home folder, adds it to the menu under Games, and starts it. It runs on
64-bit Linux from about 2022 or newer; no Julia needed.

### Windows

Download and run [wonderwerk-windows-x86_64-setup.exe](https://github.com/amanica/Wonderwerk/releases/download/latest/wonderwerk-windows-x86_64-setup.exe),
for 64-bit Windows 10 or newer. Windows may warn about an unknown publisher, because the program is not
signed.

### From source

Install [juliaup](https://github.com/JuliaLang/juliaup), get the code, and double-click `wonderwerk.sh` on
Linux or `wonderwerk.cmd` on Windows. Or, in a terminal:

```sh
git clone https://github.com/amanica/Wonderwerk.git
cd Wonderwerk
./wonderwerk.sh
```

The first time it adds Wonderwerk to the menu, with its icon, and downloads and compiles for a few
minutes. After that it fetches the newest version each time it starts.

### Uninstalling

On Windows through Settings, Apps; on Linux right-click Wonderwerk in the menu. It asks whether to keep
your saved progress. See [Uninstalling](docs/src/15-playing.md#uninstalling).

## Developing

`bin/test.sh` runs the tests. [Developing](docs/src/35-developing.md) lists the other scripts, and
the [design notes](docs/src/10-architecture.md) explain how it fits together.

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE).
