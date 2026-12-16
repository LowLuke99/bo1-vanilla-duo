@echo off
title Black Ops Zombies - Plutonium LAN mode (no account)
rem Starts Black Ops 1 through Plutonium in LAN mode: no forum account or login.
rem Join a host with the console (~):  connect HOST-IP

set "GAME=C:\Program Files (x86)\Steam\steamapps\common\Call of Duty Black Ops"
set "PLUT=%LOCALAPPDATA%\Plutonium"

if not exist "%GAME%\BlackOps.exe" (
    echo Black Ops not found in:
    echo   %GAME%
    echo Edit this file in Notepad and change the GAME= line to your Black Ops folder.
    pause
    exit /b 1
)
if not exist "%PLUT%\bin\plutonium-bootstrapper-win32.exe" (
    echo Plutonium is not installed yet. Download plutonium.exe from https://plutonium.pw
    echo and run it once so it downloads its files ^(no login needed for that^).
    pause
    exit /b 1
)

set /p NAME=Your in-game name: 
if "%NAME%"=="" set "NAME=Survivor"

cd /d "%PLUT%"
start "" "%PLUT%\bin\plutonium-bootstrapper-win32.exe" t5sp "%GAME%" -lan -name "%NAME%"
