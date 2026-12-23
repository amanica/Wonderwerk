@echo off
rem Plays the game from this checkout on Windows. On main it first fetches the newest version, if there is
rem one; set WONDERWERK_UPDATE=no to skip that. Arguments go to the game; see docs/src/35-developing.md.
cd /d "%~dp0\.."
rem In one block, which cmd reads whole, so that an update of this file itself does no harm.
(
    powershell -NoProfile -ExecutionPolicy Bypass -File packaging\update.ps1
    julia +1.13 --startup-file=no --project packaging\get-ready.jl || exit /b 1
    julia +1.13 --startup-file=no --project -m Wonderwerk %*
)
