@echo off
title HeronKeys Academy Maps
REM ============================================================
REM  Adds the Quaver: Heron Edition Academy maps to this laptop.
REM  Run Play_HeronKeys.bat first so the game is installed.
REM  Only new or changed maps get copied, so Studio work is safe.
REM ============================================================

set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen\QuaverHeronEdition\Songs"
set "GAME=%LOCALAPPDATA%\HeronKeys"
if not exist "%GAME%\Quaver.exe" set "GAME=%LOCALAPPDATA%\QuaverHeronEdition"

echo.
echo  HeronKeys Academy Maps
echo  ======================
echo.

if not exist "%GAME%\Quaver.exe" goto nogame
if not exist "%SHARE%" goto noshare

tasklist /FI "IMAGENAME eq Quaver.exe" 2>nul | find /I "Quaver.exe" >nul
if not errorlevel 1 goto running

echo  Copying the Academy maps...
echo.
set COUNT=0
for /d %%D in ("%SHARE%\HeronAcademy_*") do (
  robocopy "%%D" "%GAME%\Songs\%%~nxD" /E /XO /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul
  set /a COUNT+=1
)

if "%COUNT%"=="0" goto nomaps
echo  Done! %COUNT% Academy maps are ready.
echo.
echo  Open the game with the HeronKeys icon and search: Academy
echo.
pause
exit /b 0

:running
echo  Close Quaver first, then run this again.
echo.
pause
exit /b 1

:nogame
echo  The game isn't on this laptop yet.
echo  Run Play_HeronKeys.bat first, then run this again.
echo.
pause
exit /b 1

:noshare
echo  Can't reach Mr. Nguyen's shared drive.
echo  Make sure you're on the school Wi-Fi, then tell Mr. Nguyen!
echo.
pause
exit /b 1

:nomaps
echo  No Academy maps found on the shared drive yet.
echo  Tell Mr. Nguyen!
echo.
pause
exit /b 1
