@echo off
setlocal
cd /d "%~dp0"
call build.cmd || exit /b 1
start "" "bin\CrashLens.exe"
