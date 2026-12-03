@echo off
title Quaver: Heron Edition - Maps and Assignments
color 0B
REM ============================================================
REM  Copies every map and Academy assignment from Mr. Nam's drive
REM  into the game. Run it after the Fresh Install, and again
REM  anytime new maps come out. Scores and Studio work stay safe:
REM  only new or changed maps get copied.
REM ============================================================

set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen\QuaverHeronEdition\Songs"
set "GAME=%LOCALAPPDATA%\QuaverHeronEdition"
if not exist "%GAME%\Quaver.exe" if exist "%LOCALAPPDATA%\HeronKeys\Quaver.exe" set "GAME=%LOCALAPPDATA%\HeronKeys"

echo.
echo    ======================================================
echo        QUAVER: HERON EDITION  -  MAPS AND ASSIGNMENTS
echo    ======================================================
echo.

if not exist "%GAME%\Quaver.exe" goto nogame
if not exist "%SHARE%" goto noshare

tasklist /FI "IMAGENAME eq Quaver.exe" 2>nul | find /I "Quaver.exe" >nul
if not errorlevel 1 goto running

echo    Copying maps... (first time takes a minute)
robocopy "%SHARE%" "%GAME%\Songs" /E /XO /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul

set COUNT=0
for /d %%D in ("%GAME%\Songs\*") do set /a COUNT+=1
set ACAD=0
for /d %%D in ("%GAME%\Songs\HeronAcademy_*") do set /a ACAD+=1

color 0A
echo.
echo    Done! %COUNT% maps ready (%ACAD% Academy assignments).
echo.
echo    Open the game with the Quaver Heron Edition icon
echo    on your desktop, then search: Academy
echo.
pause
exit /b 0

:running
color 0E
echo    Close Quaver first, then run this again.
echo.
pause
exit /b 1

:nogame
color 0C
echo    The game isn't on this laptop yet.
echo    Run STEP 1: Fresh Install first, then run this again.
echo.
pause
exit /b 1

:noshare
color 0C
echo    Can't reach Mr. Nam's drive.
echo    Make sure you're on school Wi-Fi, then tell Mr. Nam!
echo.
pause
exit /b 1
