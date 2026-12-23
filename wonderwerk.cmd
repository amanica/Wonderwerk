@echo off
rem Double-click to play on Windows: it updates, gets ready and plays. The first time it also puts a
rem Wonderwerk shortcut with the game's icon beside this file and in the Start menu.
cd /d "%~dp0"
rem In one block, which cmd reads whole, so that an update of this file itself does no harm.
(
    where julia >nul 2>nul || (
        echo Wonderwerk needs Julia. Install it from https://julialang.org/install/ and try again.
        pause
        exit /b 1
    )
    if not exist "Wonderwerk.lnk" powershell -NoProfile -ExecutionPolicy Bypass -File packaging\add-shortcuts.ps1
    call bin\play.cmd %*
    if errorlevel 1 pause
)
