@echo off
setlocal
cd /d "%~dp0"
if /i "%VSCMD_ARG_TGT_ARCH%"=="x86" goto tools
if exist "E:\Community\VC\Auxiliary\Build\vcvars32.bat" (
 call "E:\Community\VC\Auxiliary\Build\vcvars32.bat"
 goto tools
)
set "VSROOT="
if not exist "%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" goto tools
for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%i"
if defined VSROOT call "%VSROOT%\VC\Auxiliary\Build\vcvars32.bat"
:tools
cd /d "%~dp0"
for %%i in (ml.exe link.exe rc.exe) do (
 where %%i >nul 2>nul || goto missing
)
if not exist bin mkdir bin
if not exist bin exit /b 1
call :makeCase 1 NormalApp || exit /b 1
call :makeCase 2 DivideByZero || exit /b 1
call :makeCase 3 InvalidMemory || exit /b 1
call :makeCase 4 OverflowTest || exit /b 1
call :makeCase 5 ValidDivision || exit /b 1
call :makeCase 6 HandledSignal || exit /b 1
rc /nologo /fo bin\Dashboard.res Dashboard.rc || exit /b 1
call :makeTool CrashLens || exit /b 1
call :makeTool CheckLens /DCHECK_MODE=1 || exit /b 1
echo Build complete.
exit /b 0
:makeCase
ml /nologo /c /coff /DCASE_ID=%1 /Fobin\%2.obj Cases.asm || exit /b 1
link /nologo /machine:x86 /subsystem:windows /out:bin\%2.exe bin\%2.obj kernel32.lib || exit /b 1
exit /b 0
:makeTool
ml /nologo /c /coff %2 /Fobin\%1.obj CrashLens.asm || exit /b 1
link /nologo /machine:x86 /subsystem:windows /out:bin\%1.exe bin\%1.obj bin\Dashboard.res kernel32.lib user32.lib comdlg32.lib gdi32.lib || exit /b 1
exit /b 0
:missing
echo Open the x86 Native Tools prompt with Visual Studio and Windows SDK installed.
exit /b 1
