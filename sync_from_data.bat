@echo off
setlocal EnableExtensions

set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"
set "EXIT_CODE=0"
set "SCRIPTS=SC_CaptivityQuestScript SC_PlayerAliasScript SC_MCMScript QF_SC_CaptivityQuest_02000D61"

if not exist "%SKYRIM_DATA%\" (
    echo ERROR: Skyrim Data folder not found: "%SKYRIM_DATA%"
    exit /b 1
)

if not exist "%SKYRIM_DATA%\Source\Scripts" mkdir "%SKYRIM_DATA%\Source\Scripts"
if not exist ".\Scripts" mkdir ".\Scripts"
if not exist ".\Scripts\Source" mkdir ".\Scripts\Source"
if not exist ".\SKSE\Acheron\Consequences\Hostile" mkdir ".\SKSE\Acheron\Consequences\Hostile"

echo Deploying .psc source scripts from local repo to Skyrim Data...
for %%S in (%SCRIPTS%) do (
    call :CopyRequired ".\Scripts\Source\%%S.psc" "%SKYRIM_DATA%\Source\Scripts\"
)

echo Syncing compiled .pex scripts from Skyrim Data...
for %%S in (%SCRIPTS%) do (
    call :CopyRequired "%SKYRIM_DATA%\Scripts\%%S.pex" ".\Scripts\"
)

echo Syncing plugin and Acheron YAML from Skyrim Data...
call :CopyRequired "%SKYRIM_DATA%\SimpleCaptivity.esp" ".\"
call :CopyRequired "%SKYRIM_DATA%\SKSE\Acheron\Consequences\Hostile\SimpleCaptivity.yaml" ".\SKSE\Acheron\Consequences\Hostile\"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo Sync completed with errors. Check missing or failed files above.
    exit /b %EXIT_CODE%
)

echo.
echo Sync complete!
exit /b 0

:CopyRequired
if not exist "%~1" (
    echo ERROR: Missing source file: "%~1"
    set "EXIT_CODE=1"
    exit /b 0
)
copy /Y "%~1" "%~2" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy "%~1" to "%~2"
    set "EXIT_CODE=1"
)
exit /b 0