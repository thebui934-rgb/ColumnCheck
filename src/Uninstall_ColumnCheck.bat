@echo off
setlocal
title Uninstall ColumnCheck
set "DEST=%LOCALAPPDATA%\Programs\ColumnCheck"
echo.
echo   This removes ColumnCheck from this computer.
echo   Your licence key and saved work in %APPDATA%\ColumnCheck are kept.
echo.
choice /c YN /m "  Uninstall ColumnCheck"
if errorlevel 2 exit /b 0

powershell -NoProfile -Command "Remove-Item ([Environment]::GetFolderPath('Desktop') + '\ColumnCheck.lnk') -Force -EA 0; Remove-Item ([Environment]::GetFolderPath('Programs') + '\ColumnCheck') -Recurse -Force -EA 0"
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\ColumnCheck" /f >nul 2>nul

rem The program folder holds this .bat, so remove it from a separate process after we exit
start "" /min cmd /c "timeout /t 2 >nul & rmdir /s /q "%DEST%""
echo   ColumnCheck has been removed.
timeout /t 3 >nul
