@echo off
title HeronKeys Launcher
REM ============================================================
REM  HeronKeys (Quaver standalone) launcher for VRMS VGD
REM  Copies the game from the shared drive to this laptop,
REM  then opens it. Only new or changed files get copied, so
REM  after the first run it starts fast and keeps scores.
REM ============================================================

REM Shared drive folder with the game
set "SHARE=\\FILESERVER\student$\VRMS\VRMS Tech\Nguyen\QuaverHeronEdition"

set "LOCAL=%LOCALAPPDATA%\HeronKeys"

if not exist "%SHARE%\Quaver.exe" (
  echo.
  echo  Can't find HeronKeys on the shared drive.
  echo  Looked in: %SHARE%
  echo  Tell Mr. Nguyen!
  echo.
  pause
  exit /b 1
)

echo.
echo  Getting HeronKeys ready... (first time takes a minute)
echo.

REM /E = include subfolders, /XO = skip files that are older than
REM the laptop's copy (keeps each student's own scores and settings)
REM /XD skips the Academy maps. Students get those from the Academy page.
robocopy "%SHARE%" "%LOCAL%" /E /XO /XD "HeronAcademy_*" /NFL /NDL /NJH /NJS /NP /R:1 /W:1 >nul

if not exist "%LOCAL%\Quaver.exe" (
  echo  Copy didn't finish. Try again or tell Mr. Nguyen.
  pause
  exit /b 1
)

REM Make a desktop shortcut that runs this launcher (gets new songs too)
copy /Y "%~f0" "%LOCAL%\Play_HeronKeys.bat" >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'HeronKeys.lnk')); $s.TargetPath='%LOCAL%\Play_HeronKeys.bat'; $s.WorkingDirectory='%LOCAL%'; $s.IconLocation='%LOCAL%\Quaver.exe,0'; $s.Save()" >nul 2>&1

start "" /D "%LOCAL%" "%LOCAL%\Quaver.exe"
exit /b 0
