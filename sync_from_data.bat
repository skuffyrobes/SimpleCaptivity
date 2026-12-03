@echo off
set "SKYRIM_DATA=C:\Program Files (x86)\Steam\steamapps\common\Skyrim Special Edition\Data"

copy "%SKYRIM_DATA%\SimpleCaptivity.esp" ".\SimpleCaptivity.esp" /Y
copy "%SKYRIM_DATA%\Scripts\SC_*.pex" ".\Scripts\" /Y
copy "%SKYRIM_DATA%\Source\Scripts\SC_*.psc" ".\Source\Scripts\" /Y

echo Sync complete! Ready to commit in VS Code.
pause