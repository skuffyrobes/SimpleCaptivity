@echo off
set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"

if not exist ".\Scripts" mkdir ".\Scripts"
if not exist ".\Scripts\Source" mkdir ".\Scripts\Source"
if not exist ".\SKSE\Acheron\Consequences\Hostile" mkdir ".\SKSE\Acheron\Consequences\Hostile"

REM Copy compiled .pex files
copy "%SKYRIM_DATA%\Scripts\SC_CaptivityQuestScript.pex" ".\Scripts\" /Y
copy "%SKYRIM_DATA%\Scripts\SC_PlayerAliasScript.pex" ".\Scripts\" /Y
copy "%SKYRIM_DATA%\Scripts\QF_SC_CaptivityQuest_02000D61.pex" ".\Scripts\" /Y

REM Copy .psc source files
copy "%SKYRIM_DATA%\Source\Scripts\SC_CaptivityQuestScript.psc" ".\Scripts\Source\" /Y
copy "%SKYRIM_DATA%\Source\Scripts\SC_PlayerAliasScript.psc" ".\Scripts\Source\" /Y
copy "%SKYRIM_DATA%\Source\Scripts\QF_SC_CaptivityQuest_02000D61.psc" ".\Scripts\Source\" /Y

REM Copy plugin and Acheron YAML
copy "%SKYRIM_DATA%\SimpleCaptivity.esp" ".\" /Y
copy "%SKYRIM_DATA%\SKSE\Acheron\Consequences\Hostile\SimpleCaptivity.yaml" ".\SKSE\Acheron\Consequences\Hostile\" /Y

echo Sync complete!
pause
