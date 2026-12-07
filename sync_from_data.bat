@echo off
setlocal EnableExtensions

set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"
set "EXIT_CODE=0"

if not exist "%SKYRIM_DATA%\" (
    echo ERROR: Skyrim Data folder not found: "%SKYRIM_DATA%"
    exit /b 1
)

if not exist ".\Scripts" mkdir ".\Scripts"
if not exist ".\Scripts\Source" mkdir ".\Scripts\Source"
if not exist ".\SKSE\Acheron\Consequences\Hostile" mkdir ".\SKSE\Acheron\Consequences\Hostile"

echo Syncing compiled .pex scripts...
call :CopyRequired "%SKYRIM_DATA%\Scripts\SC_CaptivityQuestScript.pex" ".\Scripts\"
call :CopyRequired "%SKYRIM_DATA%\Scripts\SC_PlayerAliasScript.pex" ".\Scripts\"
call :CopyRequired "%SKYRIM_DATA%\Scripts\SC_MCMScript.pex" ".\Scripts\"
call :CopyRequired "%SKYRIM_DATA%\Scripts\QF_SC_CaptivityQuest_02000D61.pex" ".\Scripts\"

echo Syncing .psc source scripts...
call :CopyRequired "%SKYRIM_DATA%\Source\Scripts\SC_CaptivityQuestScript.psc" ".\Scripts\Source\"
call :CopyRequired "%SKYRIM_DATA%\Source\Scripts\SC_PlayerAliasScript.psc" ".\Scripts\Source\"
call :CopyRequired "%SKYRIM_DATA%\Source\Scripts\SC_MCMScript.psc" ".\Scripts\Source\"
call :CopyRequired "%SKYRIM_DATA%\Source\Scripts\QF_SC_CaptivityQuest_02000D61.psc" ".\Scripts\Source\"

echo Syncing plugin and Acheron YAML...
call :CopyRequired "%SKYRIM_DATA%\SimpleCaptivity.esp" ".\"
call :CopyRequired "%SKYRIM_DATA%\SKSE\Acheron\Consequences\Hostile\SimpleCaptivity.yaml" ".\SKSE\Acheron\Consequences\Hostile\"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo Sync completed with errors. Check missing files above.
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
