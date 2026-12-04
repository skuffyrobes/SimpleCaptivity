@echo off
setlocal
set "DIST_DIR=.\dist\SimpleCaptivity"
set "ZIP_NAME=SimpleCaptivity-v1.0.0.zip"

if exist ".\dist" rmdir /s /q ".\dist"
mkdir "%DIST_DIR%"

copy /Y ".\SimpleCaptivity.esp" "%DIST_DIR%\"
xcopy /E /I /Y ".\Scripts" "%DIST_DIR%\Scripts"
xcopy /E /I /Y ".\SKSE" "%DIST_DIR%\SKSE"
xcopy /E /I /Y ".\MCM" "%DIST_DIR%\MCM"
xcopy /E /I /Y ".\fomod" "%DIST_DIR%\fomod"

powershell -Command "Compress-Archive -Path '%DIST_DIR%\*' -DestinationPath '.\dist\%ZIP_NAME%' -Force"

echo.
echo Release archive created at .\dist\%ZIP_NAME%
pause
