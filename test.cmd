@echo off
setlocal
cd /d "%~dp0"
call build.cmd || exit /b 1
start "" /wait "bin\CheckLens.exe"
set "result=%errorlevel%"
if not "%result%"=="0" (
 echo FAIL - code %result%. Cases 1 normal, 2 divide, 3 read, 4 overflow, 5 valid division, 6 recovery, 7 reset. Code 10 means path too long.
 exit /b 1
)
echo PASS - six cases, CPU snapshots and post-fault reset
exit /b 0
