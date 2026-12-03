@echo off
title ADB Tools
setlocal
cd /d "%~dp0"

set "DART_EXE="
for /f "delims=" %%D in ('where dart.exe dart.bat 2^>nul') do if not defined DART_EXE set "DART_EXE=%%D"
if not defined DART_EXE (
    echo Dart not found. Install Dart or add it to PATH.
    pause
    exit /b 1
)
for %%D in ("%DART_EXE%") do if exist "%%~dpDcache\dart-sdk\bin\dart.exe" set "DART_EXE=%%~dpDcache\dart-sdk\bin\dart.exe"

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
