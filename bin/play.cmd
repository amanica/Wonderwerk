@echo off
rem Plays the game from this checkout on Windows. Arguments go to the game; see docs/src/15-playing.md.
cd /d "%~dp0\.."
julia +1.13 --startup-file=no --project packaging\get-ready.jl || exit /b 1
julia +1.13 --startup-file=no --project -m Wonderwerk %*
