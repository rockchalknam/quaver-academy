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

REM Students download this file from Flock. Save a copy on the laptop,
REM then make a desktop shortcut to that copy (gets new songs too),
REM remove the old HeronKeys shortcut, and clear the "downloaded from
REM the internet" flag so Windows doesn't warn every time.
if /I not "%~f0"=="%LOCAL%\Play_QuaverHeronEdition.bat" copy /Y "%~f0" "%LOCAL%\Play_QuaverHeronEdition.bat" >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "Unblock-File -LiteralPath '%LOCAL%\Play_QuaverHeronEdition.bat' -ErrorAction SilentlyContinue; $d=[Environment]::GetFolderPath('Desktop'); Remove-Item (Join-Path $d 'HeronKeys.lnk') -ErrorAction SilentlyContinue; $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Quaver Heron Edition.lnk')); $s.TargetPath='%LOCAL%\Play_QuaverHeronEdition.bat'; $s.WorkingDirectory='%LOCAL%'; $s.IconLocation='%LOCAL%\Quaver.exe,0'; $s.Save()" >nul 2>&1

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
