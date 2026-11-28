@echo off
cd /d "%~dp0"
for /f "delims=" %%I in ('dir /b /s "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot_v*_win64.exe" 2^>nul') do (
    start "" "%%I" --path "%~dp0."
    exit /b 0
)
where godot >nul 2>&1 && (
    start "" godot --path "%~dp0."
    exit /b 0
)
echo Godot 4 nao encontrado. Abra o arquivo project.godot diretamente no Godot 4.
pause
