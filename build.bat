@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "SKYRIM_DATA=C:\Games\Steam\steamapps\common\Skyrim Special Edition\Data"
set "CK_ESP_PATH=%SKYRIM_DATA%\SimpleCaptivity.esp"
set "SCRIPTS=SC_CaptivityQuestScript SC_PlayerAliasScript SC_CaptivityMenuListenerAliasScript SC_MCMScript QF_SC_CaptivityQuest_02000D61"
set "DIST_DIR=.\dist\SimpleCaptivity"
set "ZIP_NAME=SimpleCaptivity-v1.5.3.zip"
set "TRANS_SRC=.\Interface\Translations"
set "TRANS_DST=%DIST_DIR%\Interface\Translations"
set "EXIT_CODE=0"

if not exist "%SKYRIM_DATA%\" (
    echo ERROR: Skyrim Data folder not found: "%SKYRIM_DATA%"
    goto :Done
)

if not exist "%CK_ESP_PATH%" (
    echo ERROR: CK_ESP_PATH not found: "%CK_ESP_PATH%"
    set "EXIT_CODE=1"
    goto :Done
)

findstr /i /m /c:"SexLab.esm" "%CK_ESP_PATH%" >nul
if errorlevel 2 (
    echo ERROR: Failed to inspect ESP for the unwanted master.
    set "EXIT_CODE=1"
    goto :Done
)
if not errorlevel 1 (
    echo ERROR: ESP contains an unwanted SexLab.esm dependency.
    set "EXIT_CODE=1"
    goto :Done
)

if not exist ".\Scripts" (
    mkdir ".\Scripts"
    if errorlevel 1 (
        echo ERROR: Failed to create ".\Scripts".
        set "EXIT_CODE=1"
        goto :Done
    )
)

echo Pulling compiled .pex scripts from "%SKYRIM_DATA%\Scripts"...
for %%S in (%SCRIPTS%) do (
    call :CopyRequired "%SKYRIM_DATA%\Scripts\%%S.pex" ".\Scripts\"
)
if not "%EXIT_CODE%"=="0" goto :Done

echo Syncing latest ESP from CK path: "%CK_ESP_PATH%"
copy /Y "%CK_ESP_PATH%" ".\SimpleCaptivity.esp" >nul
if errorlevel 1 (
    echo ERROR: Failed to copy ESP from "%CK_ESP_PATH%" to ".\SimpleCaptivity.esp"
    set "EXIT_CODE=1"
    goto :Done
)

if not exist "%TRANS_SRC%\*.txt" (
    echo ERROR: No translation files found in "%TRANS_SRC%".
    set "EXIT_CODE=1"
    goto :Done
)

for %%F in (".\SimpleCaptivity.esp") do echo Packaging ESP: %%~fF [%%~tF]

if exist "%DIST_DIR%" rmdir /s /q "%DIST_DIR%"
if errorlevel 1 (
    echo ERROR: Failed to clean existing "%DIST_DIR%" directory.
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
    echo ERROR: Failed to copy "%~1" to "%~2"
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