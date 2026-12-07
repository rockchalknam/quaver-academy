@echo off
title Quaver: Heron Edition - Fix My Game
color 0B
REM ============================================================
REM  Quaver: Heron Edition FIX MY GAME
REM  Gets QuaverHeronEdition.zip from a flash drive (if this file
REM  is on one) or from Mr. Nam's shared drive, then:
REM    1. Copies the zip to the laptop
REM    2. Erases every old Quaver / HeronKeys file and icon
REM    3. Installs a fresh game with all maps and assignments
REM    4. Puts ONE Quaver Heron Edition shortcut on the desktop
REM ============================================================

set "LOCAL=%LOCALAPPDATA%\QuaverHeronEdition"
set "OLDLOCAL=%LOCALAPPDATA%\HeronKeys"
set "WORK=%TEMP%\QuaverInstall"
set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen"
set "ZIP="
if exist "%~dp0QuaverHeronEdition.zip" set "ZIP=%~dp0QuaverHeronEdition.zip"
if not defined ZIP if exist "%SHARE%\QuaverHeronEdition.zip" set "ZIP=%SHARE%\QuaverHeronEdition.zip"
if not defined ZIP if exist "%SHARE%\QuaverHeronEdition\QuaverHeronEdition.zip" set "ZIP=%SHARE%\QuaverHeronEdition\QuaverHeronEdition.zip"

if /I "%~1"=="local" goto install

REM ---------- Running from the flash drive ----------
cls
echo.
echo    ======================================================
echo        QUAVER: HERON EDITION  -  FIX MY GAME
echo        Installing for: %USERNAME%
echo    ======================================================
echo.
if defined ZIP goto fromzip
if exist "%~dp0QuaverHeronEdition\Quaver.exe" goto fromfolder
color 0C
echo    Can't find the game zip. Nothing was changed on this laptop.
echo    Make sure you're on school Wi-Fi, then tell Mr. Nam!
echo.
pause
exit /b 1

:fromzip
echo    [1/4] Downloading the game... (a few minutes, don't close this window)
echo          From: %ZIP%
if exist "%WORK%" rmdir /S /Q "%WORK%" >nul 2>&1
mkdir "%WORK%" >nul 2>&1
copy /Y "%ZIP%" "%WORK%\game.zip" >nul
if not exist "%WORK%\game.zip" goto copyfail
copy /Y "%~f0" "%WORK%\Install_Quaver_USB.bat" >nul
color 0A
echo.
echo    *** Download done! Installing now... ***
echo.
start "Quaver Installer" cmd /c ""%WORK%\Install_Quaver_USB.bat" local"
timeout /t 2 /nobreak >nul
exit /b 0

:fromfolder
REM Slow backup: no zip, so copy the folder. Drive must stay plugged in.
echo    No zip found, copying the folder instead (slower).
echo    LEAVE THE FLASH DRIVE PLUGGED IN.
echo.
if exist "%WORK%" rmdir /S /Q "%WORK%" >nul 2>&1
robocopy "%~dp0QuaverHeronEdition" "%WORK%\QuaverHeronEdition" /E /MT:16 /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul
if not exist "%WORK%\QuaverHeronEdition\Quaver.exe" goto copyfail
copy /Y "%~f0" "%WORK%\Install_Quaver_USB.bat" >nul
color 0A
echo    *** Download done! Installing now... ***
echo.
start "Quaver Installer" cmd /c ""%WORK%\Install_Quaver_USB.bat" local"
timeout /t 2 /nobreak >nul
exit /b 0

:copyfail
color 0C
echo    The download didn't finish. Nothing was erased.
echo    Close this window and run it again. Still stuck? Tell Mr. Nam!
echo.
pause
exit /b 1

REM ============================================================
REM  Running from the laptop (flash drive can be gone now)
REM ============================================================
:install
cls
echo.
echo    ======================================================
echo        QUAVER: HERON EDITION  -  Installing for %USERNAME%
echo    ======================================================
echo.

REM Unzip first, so nothing gets erased if the zip is bad
if exist "%WORK%\game.zip" (
  echo    Unpacking the game...
  mkdir "%WORK%\x" >nul 2>&1
  tar -xf "%WORK%\game.zip" -C "%WORK%\x" >nul 2>&1
  if not exist "%WORK%\x\QuaverHeronEdition\Quaver.exe" if not exist "%WORK%\x\Quaver.exe" powershell -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath (Join-Path $env:WORK 'game.zip') -DestinationPath (Join-Path $env:WORK 'x') -Force" >nul 2>&1
)
set "GAMESRC="
if exist "%WORK%\x\QuaverHeronEdition\Quaver.exe" set "GAMESRC=%WORK%\x\QuaverHeronEdition"
if not defined GAMESRC if exist "%WORK%\x\Quaver.exe" set "GAMESRC=%WORK%\x"
if not defined GAMESRC if exist "%WORK%\QuaverHeronEdition\Quaver.exe" set "GAMESRC=%WORK%\QuaverHeronEdition"
if not defined GAMESRC goto badzip

REM ---------- Step 2: erase ----------
echo    [2/4] Erasing old Quaver files and icons...
taskkill /F /IM Quaver.exe >nul 2>&1
timeout /t 2 /nobreak >nul
if exist "%OLDLOCAL%" rmdir /S /Q "%OLDLOCAL%" >nul 2>&1
if exist "%LOCAL%" rmdir /S /Q "%LOCAL%" >nul 2>&1
if exist "%LOCAL%\Quaver.exe" goto lockedfiles
call :finddesktop
for %%P in ("*HeronKeys*" "*Quaver*" "*Heron Edition*" "Play_*" "Get_AcademyMaps*" "Reset_*") do call :cleanfolder "%DESK%" %%P
for %%P in ("Play_HeronKeys*" "Play_QuaverHeronEdition*" "Get_AcademyMaps*" "Reset_QuaverHeronEdition*" "Fix_Quaver*") do call :cleanfolder "%USERPROFILE%\Downloads" %%P
call :removeheronkeys
echo          Done.
echo.

REM ---------- Step 3: install (a move on the same disk is instant) ----------
echo    [3/4] Installing the game, maps, and assignments...
move "%GAMESRC%" "%LOCAL%" >nul 2>&1
if not exist "%LOCAL%\Quaver.exe" robocopy "%GAMESRC%" "%LOCAL%" /E /MT:16 /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul
if not exist "%LOCAL%\Quaver.exe" goto nocopy
REM No launchers, no one else's scores, no old logs
del /F /Q "%LOCAL%\*.bat" "%LOCAL%\quaver.db" "%LOCAL%\*.log" >nul 2>&1
if exist "%LOCAL%\Logs" rmdir /S /Q "%LOCAL%\Logs" >nul 2>&1
set COUNT=0
for /d %%D in ("%LOCAL%\Songs\*") do set /a COUNT+=1
set ACAD=0
for /d %%D in ("%LOCAL%\Songs\HeronAcademy_*") do set /a ACAD+=1
echo          %COUNT% maps ready (%ACAD% Academy assignments).
echo.

REM ---------- Step 4: shortcut ----------
echo    [4/4] Making the desktop shortcut...
call :makeicon
echo.

REM Clean up the zip (this file goes too, once the window closes)
if exist "%WORK%\x" rmdir /S /Q "%WORK%\x" >nul 2>&1
del /F /Q "%WORK%\game.zip" >nul 2>&1

color 0A
echo    ======================================================
echo     ALL DONE! Open the Quaver Heron Edition icon
echo     on your desktop and search: Academy
echo    ======================================================
timeout /t 5 >nul
exit /b 0

:badzip
color 0C
echo    The game zip didn't unpack. Nothing was erased.
echo    Run Fix_Quaver again.
echo.
pause
exit /b 1

:lockedfiles
color 0C
echo    Some old game files are still in use.
echo    Restart the laptop, then run Fix_Quaver again.
echo.
pause
exit /b 1

:nocopy
color 0C
echo    The install didn't finish. Run Fix_Quaver again.
echo.
pause
exit /b 1

REM ============================================================
REM  Removes every trace of the old HeronKeys version
REM ============================================================
:removeheronkeys
for %%G in ("%LOCALAPPDATA%\HeronKeys" "%APPDATA%\HeronKeys" "%USERPROFILE%\HeronKeys") do if exist "%%~G" rmdir /S /Q "%%~G" >nul 2>&1
for %%D in ("%DESK%" "%USERPROFILE%\Desktop" "%OneDrive%\Desktop" "%PUBLIC%\Desktop" "%USERPROFILE%\Downloads" "%APPDATA%\Microsoft\Windows\Start Menu\Programs" "%APPDATA%\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar") do call :hkfolder "%%~D"
set "HKLEFT="
if exist "%LOCALAPPDATA%\HeronKeys" set "HKLEFT=1"
if exist "%DESK%\HeronKeys.lnk" set "HKLEFT=1"
if defined HKLEFT (echo          Heads up: some HeronKeys files are still in use.) else (echo          HeronKeys fully removed.)
exit /b 0
:hkfolder
if "%~1"=="" exit /b 0
if "%~1"=="\Desktop" exit /b 0
if not exist "%~1\" exit /b 0
REM Files: shortcuts, launchers, zips, anything named HeronKeys
for %%F in ("%~1\*HeronKeys*") do if not exist "%%~fF\" del /F /Q "%%~fF" >nul 2>&1
REM Folders named HeronKeys (old game copies)
for /d %%F in ("%~1\*HeronKeys*") do rmdir /S /Q "%%~fF" >nul 2>&1
exit /b 0

REM Deletes matching icons and launchers (.lnk .bat .url) in a folder
:cleanfolder
if not exist "%~1\" exit /b 0
for %%F in ("%~1\%~2") do (
  if not exist "%%~fF\" call :delshortcut "%%~fF"
)
exit /b 0
:delshortcut
if /I "%~x1"==".lnk" del /F /Q "%~1" >nul 2>&1
if /I "%~x1"==".bat" del /F /Q "%~1" >nul 2>&1
if /I "%~x1"==".url" del /F /Q "%~1" >nul 2>&1
exit /b 0

REM Desktop shortcut straight to Quaver.exe. Tries PowerShell, then Windows Script Host.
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
color 0E
echo          Couldn't make the shortcut on this laptop.
exit /b 0
:iconok
echo          Shortcut ready: Quaver Heron Edition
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
