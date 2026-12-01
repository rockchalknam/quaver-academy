@echo off
title Quaver: Heron Edition
color 0B
REM ============================================================
REM  Quaver: Heron Edition launcher for VRMS VGD
REM  Built on Quaver (quavergame.com), standalone build by Adri
REM  Copies the game from the shared drive to this laptop,
REM  then opens it. Only new or changed files get copied, so
REM  after the first run it starts fast and keeps scores.
REM ============================================================

REM Shared drive folder with the game
set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen\QuaverHeronEdition"

set "LOCAL=%LOCALAPPDATA%\QuaverHeronEdition"
set "OLDLOCAL=%LOCALAPPDATA%\HeronKeys"

REM ---------- random loading lines and tips ----------
set "Q0=Waking up the herons..."
set "Q1=Polishing your A S K L keys..."
set "Q2=Teaching the notes to fall in a straight line..."
set "Q3=Counting to four. Again. And again. And again..."
set "Q4=Untangling the long notes..."
set "Q5=Hiding Mr. Nam's high score..."
set "Q6=Tuning up the beat..."
set "Q7=Stretching the receptors..."
set "T0=TIP: Watch the line at the bottom, not the top of the screen."
set "T1=TIP: Shake out your hands before every song. Loose hands hit better."
set "T2=TIP: No modifiers on Academy maps. Mr. Nam WILL check."
set "T3=TIP: Missed a few? Find the beat and jump right back in."
set "T4=TIP: Screenshot your results with Win + Shift + S."
set "T5=TIP: Notes too squished? Turn up your scroll speed in Options."
set "T6=TIP: Search Academy on the song screen to find this week's maps."
set "T7=TIP: Headphones on. Your neighbor has their own song."
set /a QN=%RANDOM% %% 8
set /a TN=%RANDOM% %% 8
call set "QUIP=%%Q%QN%%%"
call set "TIP=%%T%TN%%%"

cls
echo.
echo     #####  #   #   ###   #   #  #####  ####
echo    #     # #   #  #   #  #   #  #      #   #
echo    #     # #   #  #####  #   #  ####   ####
echo    #   # # #   #  #   #   # #   #      #  #
echo     ### #   ###   #   #    #    #####  #   #
echo.
echo           ~ ~ ~  H E R O N   E D I T I O N  ~ ~ ~
echo.
echo                 [ A ]  [ S ]  [ K ]  [ L ]
echo.
echo    ======================================================
echo.

if not exist "%SHARE%\Quaver.exe" goto nogame

REM Move last version's folder over so students keep their scores
if exist "%OLDLOCAL%\Quaver.exe" if not exist "%LOCAL%" move "%OLDLOCAL%" "%LOCAL%" >nul

if exist "%LOCAL%\Quaver.exe" goto returning
echo    First flight! Getting the game onto your laptop.
echo    This takes about a minute. Don't close this window.
goto copy
:returning
echo    Welcome back, Heron! Checking for new songs...
:copy
echo.
echo    %QUIP%
echo.

REM /E  = include subfolders
REM /XO = skip files older than the laptop's copy
REM /XF = never copy over each student's own scores, settings, or logs,
REM       and never copy launcher files (this one could be overwritten
REM       while it's running, which breaks it)
REM /XD = never copy replays or logs from the share
robocopy "%SHARE%" "%LOCAL%" /E /XO /XF quaver.db quaver.cfg *.log *.bat /XD Logs r /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul

REM First run only: give new students Mr. N's starting settings, if any
if not exist "%LOCAL%\quaver.cfg" if exist "%SHARE%\quaver.cfg" copy /Y "%SHARE%\quaver.cfg" "%LOCAL%\quaver.cfg" >nul

if not exist "%LOCAL%\Quaver.exe" goto nocopy

REM Students download this file from the Academy page. Save a copy on the laptop,
REM then make a desktop icon that opens that copy (gets new songs too).
if /I not "%~f0"=="%LOCAL%\Play_QuaverHeronEdition.bat" copy /Y "%~f0" "%LOCAL%\Play_QuaverHeronEdition.bat" >nul
call :makeicon

echo    Songs loaded. Fingers on A S K L.
echo.
echo    %TIP%
echo.
echo    ======================================================
echo.
echo                        3...
timeout /t 1 /nobreak >nul
echo                           2...
timeout /t 1 /nobreak >nul
echo                              1...
timeout /t 1 /nobreak >nul
color 0E
echo.
echo                  *** DROP THE BEAT ***
echo.
start "" /D "%LOCAL%" "%LOCAL%\Quaver.exe"
timeout /t 2 /nobreak >nul
exit /b 0

:nogame
color 0C
echo    Uh oh. The herons can't find the game on the shared drive.
echo.
echo    Looked in: %SHARE%
echo.
echo    Make sure you're on the school Wi-Fi, then tell Mr. Nam!
echo.
pause
exit /b 1

:nocopy
color 0C
echo    Hmm, the copy didn't finish. The notes got stuck in traffic.
echo.
echo    Close this window and try the launcher again.
echo    Still broken? Tell Mr. Nam!
echo.
pause
exit /b 1

REM ============================================================
REM  Desktop icon. School laptops often block one way of making
REM  shortcuts, so this tries three ways and checks each one.
REM ============================================================
:makeicon
call :finddesktop
set "LNK=%DESK%\Quaver Heron Edition.lnk"
set "LAUNCH=%LOCAL%\Play_QuaverHeronEdition.bat"
set "VBS=%TEMP%\qhe_icon.vbs"

REM Clean up the old HeronKeys icon and last time's plain backup icon
if exist "%DESK%\HeronKeys.lnk" del /f /q "%DESK%\HeronKeys.lnk" >nul 2>&1
set "PLAIN=%DESK%\Quaver Heron Edition.bat"
set "RUNNING_PLAIN="
if /I "%~f0"=="%PLAIN%" set "RUNNING_PLAIN=1"
if not defined RUNNING_PLAIN if exist "%PLAIN%" del /f /q "%PLAIN%" >nul 2>&1

REM Clear the "downloaded from the internet" flag so Windows stops warning
powershell -NoProfile -ExecutionPolicy Bypass -Command "Unblock-File -LiteralPath $env:LAUNCH -ErrorAction SilentlyContinue" >nul 2>&1

REM Way 1: PowerShell
if exist "%LNK%" del /f /q "%LNK%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut($env:LNK); $s.TargetPath=$env:LAUNCH; $s.WorkingDirectory=$env:LOCAL; $s.IconLocation=$env:LOCAL+'\Quaver.exe,0'; $s.Save()" >nul 2>&1
if exist "%LNK%" goto iconok

REM Way 2: Windows Script Host
> "%VBS%" echo Set s = CreateObject("WScript.Shell")
>>"%VBS%" echo Set l = s.CreateShortcut("%LNK%")
>>"%VBS%" echo l.TargetPath = "%LAUNCH%"
>>"%VBS%" echo l.WorkingDirectory = "%LOCAL%"
>>"%VBS%" echo l.IconLocation = "%LOCAL%\Quaver.exe,0"
>>"%VBS%" echo l.Save
cscript //nologo //B "%VBS%" >nul 2>&1
del /f /q "%VBS%" >nul 2>&1
if exist "%LNK%" goto iconok

REM Way 3: put a copy of this launcher right on the desktop (no heron icon, but it works)
if not defined RUNNING_PLAIN copy /Y "%LAUNCH%" "%PLAIN%" >nul 2>&1
if exist "%PLAIN%" goto iconplain
echo    Heads up: could not put an icon on your desktop.
echo    Tell Mr. Nam. For today, open this file from Downloads.
echo.
exit /b 0
:iconok
echo    Desktop icon ready: Quaver Heron Edition
echo.
exit /b 0
:iconplain
echo    Desktop launcher ready: Quaver Heron Edition (plain icon)
echo.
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
