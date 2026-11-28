@echo off
REM Package Phoebix for customers: run build_exe.bat first.
REM
REM Creates release\Phoebix-<version>\ with
REM   Phoebix-Setup-<version>.exe         installer (shortcuts, upgrade, uninstall) - for download or USB
REM   Phoebix-<version>-portable.zip      Phoebix.exe + README, no installation needed
REM   README.txt                          getting started for the pharmacy
REM   SHA256SUMS.txt                      checksums to publish next to the downloads
REM
REM Pass /quiet to skip the final pause (for scripted builds).

setlocal enabledelayedexpansion
cd /d "%~dp0"

if not exist "dist\Phoebix.exe" (
  echo Error: dist\Phoebix.exe not found. Run build_exe.bat first.
  goto :fail
)

for /f "usebackq delims=" %%v in (`python -c "from phx import __version__; print(__version__)"`) do set "VERSION=%%v"
if "%VERSION%"=="" (
  echo Error: could not read the version from phx\__init__.py.
  goto :fail
)

set "ISCC="
for %%p in ("%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" "%ProgramFiles%\Inno Setup 6\ISCC.exe") do (
  if exist %%p if not defined ISCC set "ISCC=%%~p"
)
if not defined ISCC (
  echo Error: Inno Setup 6 is not installed.
  echo Install it with:  winget install --id JRSoftware.InnoSetup -e --scope user
  goto :fail
)

set "OUT=%CD%\release\Phoebix-%VERSION%"
if exist "%OUT%" rmdir /s /q "%OUT%"
mkdir "%OUT%"

echo Building installer for Phoebix %VERSION%...
"%ISCC%" /Q /DAppVersion=%VERSION% "/DOutDir=%OUT%" "installer\phoebix.iss"
if errorlevel 1 (
  echo Error: the installer could not be built.
  goto :fail
)

echo Building portable zip...
set "PORTABLE=%OUT%\Phoebix-%VERSION%-portable"
mkdir "%PORTABLE%"
copy /y "dist\Phoebix.exe" "%PORTABLE%\" >nul
copy /y "installer\README-client.txt" "%PORTABLE%\README.txt" >nul
powershell -NoProfile -Command "Compress-Archive -Path '%PORTABLE%\*' -DestinationPath '%OUT%\Phoebix-%VERSION%-portable.zip' -Force"
if errorlevel 1 (
  echo Error: the portable zip could not be created.
  goto :fail
)
rmdir /s /q "%PORTABLE%"
copy /y "installer\README-client.txt" "%OUT%\README.txt" >nul

echo Writing checksums...
powershell -NoProfile -Command "Get-ChildItem '%OUT%' -File -Include *.exe,*.zip -Recurse | ForEach-Object { '{0}  {1}' -f (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower(), $_.Name } | Set-Content -Encoding ascii '%OUT%\SHA256SUMS.txt'"

echo.
echo ========================================================================
echo  Phoebix %VERSION% packaged in:
echo    %OUT%
echo ========================================================================
dir /b "%OUT%"
echo.
echo  Download / USB:  Phoebix-Setup-%VERSION%.exe  (recommended)
echo  No install:      Phoebix-%VERSION%-portable.zip
echo  Publish SHA256SUMS.txt next to the downloads.
echo.
if /i not "%~1"=="/quiet" pause
exit /b 0

:fail
if /i not "%~1"=="/quiet" pause
exit /b 1
