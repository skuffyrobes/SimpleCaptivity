@echo off
setlocal
set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"

if not exist ".\Scripts" mkdir ".\Scripts"
if not exist ".\Scripts\Source" mkdir ".\Scripts\Source"
if not exist ".\SKSE\Acheron\Consequences\Hostile" mkdir ".\SKSE\Acheron\Consequences\Hostile"
if not exist ".\MCM\Config\SimpleCaptivity" mkdir ".\MCM\Config\SimpleCaptivity"

echo Syncing compiled .pex scripts...
copy /Y "%SKYRIM_DATA%\Scripts\SC_CaptivityQuestScript.pex" ".\Scripts\"
copy /Y "%SKYRIM_DATA%\Scripts\SC_PlayerAliasScript.pex" ".\Scripts\"
copy /Y "%SKYRIM_DATA%\Scripts\SC_MCMScript.pex" ".\Scripts\"
copy /Y "%SKYRIM_DATA%\Scripts\QF_SC_CaptivityQuest_02000D61.pex" ".\Scripts\"

echo Syncing .psc source scripts...
copy /Y "%SKYRIM_DATA%\Source\Scripts\SC_CaptivityQuestScript.psc" ".\Scripts\Source\"
copy /Y "%SKYRIM_DATA%\Source\Scripts\SC_PlayerAliasScript.psc" ".\Scripts\Source\"
copy /Y "%SKYRIM_DATA%\Source\Scripts\SC_MCMScript.psc" ".\Scripts\Source\"
copy /Y "%SKYRIM_DATA%\Source\Scripts\QF_SC_CaptivityQuest_02000D61.psc" ".\Scripts\Source\"

echo Syncing plugin, Acheron YAML, and MCM config...
copy /Y "%SKYRIM_DATA%\SimpleCaptivity.esp" ".\"
copy /Y "%SKYRIM_DATA%\SKSE\Acheron\Consequences\Hostile\SimpleCaptivity.yaml" ".\SKSE\Acheron\Consequences\Hostile\"
copy /Y "%SKYRIM_DATA%\MCM\Config\SimpleCaptivity\config.json" ".\MCM\Config\SimpleCaptivity\"

echo.
echo Sync complete!
pause
