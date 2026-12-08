@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "DIST_DIR=.\dist\SimpleCaptivity"
set "ZIP_NAME=SimpleCaptivity-v1.3.0.zip"
set "EXIT_CODE=0"
set "TRANS_SRC=.\Interface\Translations"
set "TRANS_DST=%DIST_DIR%\Interface\Translations"

:: Set this to where Creation Kit reads/writes SimpleCaptivity.esp
if not defined CK_ESP_PATH set "CK_ESP_PATH=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data\SimpleCaptivity.esp"

if defined CK_ESP_PATH (
    if not exist "%CK_ESP_PATH%" (
        echo ERROR: CK_ESP_PATH not found: "%CK_ESP_PATH%"
        set "EXIT_CODE=1"
        goto :Done
    )
    echo Syncing latest ESP from CK path: "%CK_ESP_PATH%"
    copy /Y "%CK_ESP_PATH%" ".\SimpleCaptivity.esp" >nul
    if errorlevel 1 (
        echo ERROR: Failed to copy ESP from "%CK_ESP_PATH%" to ".\SimpleCaptivity.esp"
        set "EXIT_CODE=1"
        goto :Done
    )
)

if not exist ".\SimpleCaptivity.esp" (
    echo ERROR: SimpleCaptivity.esp not found in %CD%
    set "EXIT_CODE=1"
    goto :Done
)

if not exist "%TRANS_SRC%\*.txt" (
    echo ERROR: No translation files found in "%TRANS_SRC%".
    set "EXIT_CODE=1"
    goto :Done
)

for %%F in (".\SimpleCaptivity.esp") do echo Packaging ESP: %%~fF [%%~tF]

if exist ".\dist" rmdir /s /q ".\dist"
if errorlevel 1 (
    echo ERROR: Failed to clean existing ".\dist" directory.
    set "EXIT_CODE=1"
    goto :Done
)

mkdir "%DIST_DIR%"
if errorlevel 1 (
    echo ERROR: Failed to create "%DIST_DIR%".
    set "EXIT_CODE=1"
    goto :Done
)

mkdir "%TRANS_DST%"
if errorlevel 1 (
    echo ERROR: Failed to create "%TRANS_DST%".
    set "EXIT_CODE=1"
    goto :Done
)

copy /Y "%TRANS_SRC%\*.txt" "%TRANS_DST%\" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy translation files from "%TRANS_SRC%" to "%TRANS_DST%".
    set "EXIT_CODE=1"
    goto :Done
)

call :CopyRequired ".\SimpleCaptivity.esp" "%DIST_DIR%\"
call :CopyDirRequired ".\Scripts" "%DIST_DIR%\Scripts"
call :CopyDirRequired ".\SKSE" "%DIST_DIR%\SKSE"
if exist ".\fomod" (
    xcopy /E /I /Y ".\fomod" "%DIST_DIR%\fomod" >nul
    if errorlevel 1 (
        echo ERROR: Failed to copy ".\fomod" to "%DIST_DIR%\fomod".
        set "EXIT_CODE=1"
        goto :Done
    )
)

if not "%EXIT_CODE%"=="0" goto :Done

powershell -NoProfile -Command "$ErrorActionPreference = 'Stop'; Compress-Archive -Path '%DIST_DIR%\*' -DestinationPath '.\dist\%ZIP_NAME%' -Force"
if errorlevel 1 (
    echo ERROR: Failed to create archive ".\dist\%ZIP_NAME%".
    set "EXIT_CODE=1"
    goto :Done
)

echo.
echo Release archive created at %CD%\dist\%ZIP_NAME%

:Done
if not "%EXIT_CODE%"=="0" (
    echo.
    echo Release build failed with exit code %EXIT_CODE%.
)
exit /b %EXIT_CODE%

:CopyRequired
if not exist "%~1" (
    echo ERROR: Missing required file: "%~1"
    set "EXIT_CODE=1"
    exit /b 0
)
copy /Y "%~1" "%~2" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy "%~1" to "%~2".
    set "EXIT_CODE=1"
)
exit /b 0

:CopyDirRequired
if not exist "%~1\" (
    echo ERROR: Missing required directory: "%~1"
    set "EXIT_CODE=1"
    exit /b 0
)
xcopy /E /I /Y "%~1" "%~2" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy directory "%~1" to "%~2".
    set "EXIT_CODE=1"
)
exit /b 0