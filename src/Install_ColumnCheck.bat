@echo off
setlocal
title ColumnCheck installer
echo.
echo   ColumnCheck - RC column design to AS 3600
echo   Installs for this Windows user only (no admin rights needed).
echo.

rem Run from the unzipped package: install the files next to this .bat
if exist "%~dp0app\ColumnCheck.html" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
  goto end
)

rem Run on its own: download the latest package from GitHub first
set "BASE=__UPDATE_BASE__"
set "TMPI=%TEMP%\ColumnCheck_install"
echo   Downloading the latest ColumnCheck ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol='Tls12'; $t=$env:TMPI; if(Test-Path $t){Remove-Item $t -Recurse -Force}; New-Item -ItemType Directory $t | Out-Null; Invoke-WebRequest ($env:BASE + '/ColumnCheck.zip') -OutFile (Join-Path $t 'cc.zip') -UseBasicParsing; Expand-Archive (Join-Path $t 'cc.zip') $t -Force"
if errorlevel 1 (
  echo.
  echo   Download failed. Check the internet connection, or unzip the full
  echo   ColumnCheck package and run Install_ColumnCheck.bat from inside it.
  pause
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%TMPI%\ColumnCheck\install.ps1"

:end
echo.
timeout /t 5 >nul
