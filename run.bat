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

call "%DART_EXE%" run main.dart
set "RUN_EXIT_CODE=%ERRORLEVEL%"
pause
exit /b %RUN_EXIT_CODE%
