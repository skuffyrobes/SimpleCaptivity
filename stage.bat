@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"
set "SRC_DIR=.\Scripts\Source"
set "DST_DIR=%SKYRIM_DATA%\Source\Scripts"
set "SCRIPTS=SC_CaptivityQuestScript SC_PlayerAliasScript SC_MCMScript SC_CaptivityMenuListenerAliasScript QF_SC_CaptivityQuest_02000D61"
set "EXIT_CODE=0"

if not exist "%SKYRIM_DATA%\" (
    echo ERROR: Skyrim Data folder not found: "%SKYRIM_DATA%"
    exit /b 1
)

if not exist "%SRC_DIR%\" (
    echo ERROR: Local source scripts folder not found: "%SRC_DIR%"
    exit /b 1
)

if not exist "%DST_DIR%" mkdir "%DST_DIR%"
if errorlevel 1 (
    echo ERROR: Failed to create destination folder: "%DST_DIR%"
    exit /b 1
)

echo Staging .psc source files to "%DST_DIR%"...
for %%S in (%SCRIPTS%) do (
    call :CopyRequired "%SRC_DIR%\%%S.psc" "%DST_DIR%\"
)

if not "%EXIT_CODE%"=="0" (
    echo.
    echo Staging failed with errors. Fix missing or locked files before compiling.
    exit /b %EXIT_CODE%
)

echo.
echo --------------------------------------------------
echo !!! Compile scripts in Papyrus Script Manager. !!! 
echo --------------------------------------------------
exit /b 0

:CopyRequired
if not exist "%~1" (
    echo ERROR: Missing required source file: "%~1"
    set "EXIT_CODE=1"
    exit /b 0
)
copy /Y "%~1" "%~2" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy "%~1" to "%~2"
    set "EXIT_CODE=1"
)
exit /b 0