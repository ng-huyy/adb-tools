@echo off
title ADB Tools
setlocal
cd /d "%~dp0"

where dart >nul 2>&1
if errorlevel 1 (
    echo Dart not found. Install Dart or add it to PATH.
    pause
    exit /b 1
)
set "DART_EXE=dart"

if not exist "icon.ico" (
    echo icon.ico not found.
    pause
    exit /b 1
)
call "%DART_EXE%" compile exe main.dart -o main.exe
if errorlevel 1 (
    echo Build failed. If main.exe is running, close it and try again.
    pause
    exit /b 1
)

call "%DART_EXE%" run set_icon.dart main.exe icon.ico
if errorlevel 1 (
    echo Failed to embed the icon.
    pause
    exit /b 1
)

echo Created EXE with icon: "%~dp0main.exe"
pause
exit /b 0
