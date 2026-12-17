@echo off
setlocal

set "GODOT=D:\Game\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"

if not "%GODOT_PATH%"=="" (
    set "GODOT=%GODOT_PATH%"
)

if /i "%GODOT:~-12%"=="_console.exe" (
    if exist "%GODOT:~0,-12%.exe" (
        set "GODOT=%GODOT:~0,-12%.exe"
    )
)

if not exist "%GODOT%" (
    where godot >nul 2>&1
    if not errorlevel 1 (
        set "GODOT=godot"
    ) else (
        echo Could not find Godot at:
        echo   %GODOT%
        echo.
        echo Install Godot 4.7.2 or set GODOT_PATH to your Godot executable.
        pause
        exit /b 1
    )
)

for %%I in ("%~dp0..") do set "PROJECT_DIR=%%~fI"

start "" "%GODOT%" --path "%PROJECT_DIR%" %*
