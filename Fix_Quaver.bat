@echo off
title Quaver: Heron Edition - Fix My Game
color 0B
REM ============================================================
REM  Quaver: Heron Edition FIX MY GAME for VRMS VGD
REM  (Same commands as the Fresh Install Sophos already allowed, plus maps.)
REM  One double-click:
REM    1. Erases every old Quaver / HeronKeys file and icon
REM    2. Copies a clean game (Quaver.exe) from Mr. Nam's drive
REM    3. Puts ONE icon on the desktop that opens Quaver.exe
REM    4. Copies all the maps, Academy maps included
REM  Built on Quaver (quavergame.com), standalone build by Adri
REM ============================================================

set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen\QuaverHeronEdition"
set "LOCAL=%LOCALAPPDATA%\QuaverHeronEdition"
set "OLDLOCAL=%LOCALAPPDATA%\HeronKeys"
set "ME=%~f0"

cls
echo.
echo    ======================================================
echo        QUAVER: HERON EDITION  -  FIX MY GAME
echo    ======================================================
echo.

REM Check the drive FIRST, so we never erase a working game
REM and then have nothing to replace it with.
if not exist "%SHARE%\Quaver.exe" goto noshare

REM ---------- Step 1: erase ----------
echo    [1/4] Erasing old Quaver files...
taskkill /F /IM Quaver.exe >nul 2>&1
timeout /t 2 /nobreak >nul
if exist "%OLDLOCAL%" rmdir /S /Q "%OLDLOCAL%" >nul 2>&1
if exist "%LOCAL%" rmdir /S /Q "%LOCAL%" >nul 2>&1
if exist "%LOCAL%\Quaver.exe" goto lockedfiles

call :finddesktop
REM Old desktop icons and launchers (skips this file if it's on the desktop)
for %%P in ("*HeronKeys*" "*Quaver*" "*Heron Edition*" "Play_*" "Get_AcademyMaps*") do call :cleanfolder "%DESK%" %%P
REM Old launchers sitting in Downloads
for %%P in ("Play_HeronKeys*" "Play_QuaverHeronEdition*" "Get_AcademyMaps*") do call :cleanfolder "%USERPROFILE%\Downloads" %%P
echo          Done.
echo.

REM ---------- Step 2: game ----------
echo    [2/4] Copying a fresh Quaver.exe and game files...
echo          (about a minute, don't close this window)
REM Everything except the Songs folder (step 4), launchers, scores, and logs
robocopy "%SHARE%" "%LOCAL%" /E /XD Songs Logs r /XF *.bat quaver.db *.log /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul
if not exist "%LOCAL%\Quaver.exe" goto nocopy
REM Mr. Nam's starting settings, if he left any on the drive
if exist "%SHARE%\quaver.cfg" copy /Y "%SHARE%\quaver.cfg" "%LOCAL%\quaver.cfg" >nul
echo          Done.
echo.

REM ---------- Step 3: one desktop icon ----------
echo    [3/4] Making your desktop icon...
call :makeicon
echo.

REM ---------- Step 4: maps ----------
echo    [4/4] Copying maps and assignments... (a few minutes)
robocopy "%SHARE%\Songs" "%LOCAL%\Songs" /E /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul
set COUNT=0
for /d %%D in ("%LOCAL%\Songs\*") do set /a COUNT+=1
set ACAD=0
for /d %%D in ("%LOCAL%\Songs\HeronAcademy_*") do set /a ACAD+=1
echo          %COUNT% maps ready (%ACAD% Academy maps).
echo.

color 0A
echo    ======================================================
echo     All set! From now on, open the game with the
echo     Quaver Heron Edition icon on your desktop.
echo     In the game, search: Academy
echo    ======================================================
echo.
timeout /t 3 /nobreak >nul
start "" /D "%LOCAL%" "%LOCAL%\Quaver.exe"
exit /b 0

REM ============================================================
:noshare
color 0C
echo    Can't reach Mr. Nam's drive, so nothing was erased.
echo    Make sure you're on school Wi-Fi, then tell Mr. Nam!
echo.
pause
exit /b 1

:lockedfiles
color 0C
echo    Some old game files are still in use.
echo    Restart the laptop, then run this again.
echo.
pause
exit /b 1

:nocopy
color 0C
echo    The copy didn't finish. Run this again.
echo    Still broken? Tell Mr. Nam!
echo.
pause
exit /b 1

REM ============================================================
REM  Deletes files matching a pattern in a folder, except this script
REM ============================================================
:cleanfolder
if not exist "%~1\" exit /b 0
for %%F in ("%~1\%~2") do (
  if /I not "%%~fF"=="%ME%" if not exist "%%~fF\" call :delshortcut "%%~fF"
)
exit /b 0
REM Only removes icons and launchers (.lnk .bat .url), never a student's own files
:delshortcut
if /I "%~x1"==".lnk" del /F /Q "%~1" >nul 2>&1
if /I "%~x1"==".bat" del /F /Q "%~1" >nul 2>&1
if /I "%~x1"==".url" del /F /Q "%~1" >nul 2>&1
exit /b 0

REM ============================================================
REM  Desktop icon that opens Quaver.exe directly (no .bat needed
REM  to play). Tries PowerShell, then Windows Script Host.
REM ============================================================
:makeicon
set "LNK=%DESK%\Quaver Heron Edition.lnk"
set "EXE=%LOCAL%\Quaver.exe"
set "VBS=%TEMP%\qhe_icon.vbs"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut($env:LNK); $s.TargetPath=$env:EXE; $s.WorkingDirectory=$env:LOCAL; $s.IconLocation=$env:EXE+',0'; $s.Save()" >nul 2>&1
if exist "%LNK%" goto iconok

> "%VBS%" echo Set s = CreateObject("WScript.Shell")
>>"%VBS%" echo Set l = s.CreateShortcut("%LNK%")
>>"%VBS%" echo l.TargetPath = "%EXE%"
>>"%VBS%" echo l.WorkingDirectory = "%LOCAL%"
>>"%VBS%" echo l.IconLocation = "%EXE%,0"
>>"%VBS%" echo l.Save
cscript //nologo //B "%VBS%" >nul 2>&1
del /f /q "%VBS%" >nul 2>&1
if exist "%LNK%" goto iconok

echo          Couldn't make the icon. Tell Mr. Nam.
exit /b 0
:iconok
echo          Desktop icon ready: Quaver Heron Edition
exit /b 0

REM Finds the real Desktop, even when OneDrive moved it
:finddesktop
set "DESK="
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v Desktop 2^>nul ^| find /i "REG_"') do set "DESK=%%B"
if defined DESK call set "DESK=%DESK%"
if defined DESK if not exist "%DESK%\" set "DESK="
if not defined DESK if defined OneDrive if exist "%OneDrive%\Desktop\" set "DESK=%OneDrive%\Desktop"
if not defined DESK set "DESK=%USERPROFILE%\Desktop"
if not exist "%DESK%\" mkdir "%DESK%" >nul 2>&1
exit /b 0
