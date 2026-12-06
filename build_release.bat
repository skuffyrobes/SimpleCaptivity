@echo off
setlocal
cd /d "%~dp0"

set "DIST_DIR=.\dist\SimpleCaptivity"
set "ZIP_NAME=SimpleCaptivity-v1.1.1.zip"

:: Set this to where Creation Kit reads/writes SimpleCaptivity.esp
if not defined CK_ESP_PATH set "CK_ESP_PATH=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data\SimpleCaptivity.esp"

if defined CK_ESP_PATH (
    if not exist "%CK_ESP_PATH%" (
        echo ERROR: CK_ESP_PATH not found: "%CK_ESP_PATH%"
        pause
        exit /b 1
    )
    echo Syncing latest ESP from CK path: "%CK_ESP_PATH%"
    copy /Y "%CK_ESP_PATH%" ".\SimpleCaptivity.esp" >nul
)

if not exist ".\SimpleCaptivity.esp" (
    echo ERROR: SimpleCaptivity.esp not found in %CD%
    pause
    exit /b 1
)

for %%F in (".\SimpleCaptivity.esp") do echo Packaging ESP: %%~fF [%%~tF]

if exist ".\dist" rmdir /s /q ".\dist"
mkdir "%DIST_DIR%"

copy /Y ".\SimpleCaptivity.esp" "%DIST_DIR%\" >nul
if exist ".\Scripts" xcopy /E /I /Y ".\Scripts" "%DIST_DIR%\Scripts" >nul
if exist ".\SKSE" xcopy /E /I /Y ".\SKSE" "%DIST_DIR%\SKSE" >nul
if exist ".\MCM" xcopy /E /I /Y ".\MCM" "%DIST_DIR%\MCM" >nul
if exist ".\fomod" xcopy /E /I /Y ".\fomod" "%DIST_DIR%\fomod" >nul

powershell -NoProfile -Command "Compress-Archive -Path '%DIST_DIR%\*' -DestinationPath '.\dist\%ZIP_NAME%' -Force"

echo.
echo Release archive created at %CD%\dist\%ZIP_NAME%
pause