@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

REM Check Python
python --version >nul 2>nul
if errorlevel 1 (
  echo Error: Python is not installed or not in PATH.
  echo Please install Python 3.10+ from https://www.python.org/
  pause
  exit /b 1
)

REM Install/upgrade PyInstaller
echo Installing build tools...
python -m pip install --upgrade pyinstaller >nul 2>nul
if errorlevel 1 (
  echo Error: Failed to install PyInstaller
  pause
  exit /b 1
)

REM Licensing needs the cryptography package (Ed25519 signatures, AES-GCM)
python -m pip install --upgrade cryptography >nul 2>nul
python -c "import cryptography" >nul 2>nul
if errorlevel 1 (
  echo Error: Failed to install the cryptography package needed for licensing.
  pause
  exit /b 1
)

REM Refuse to build an exe that nobody could activate
python -c "import sys; from phx.services import license_config as c; sys.exit(0 if c.is_configured() else 1)"
if errorlevel 1 (
  echo.
  echo Error: Keygen licensing is not configured.
  echo Fill in ACCOUNT_ID and PUBLIC_KEY_HEX in phx\services\license_config.py
  echo from your Keygen dashboard, then run this script again.
  pause
  exit /b 1
)

REM Clean previous build
if exist build rmdir /s /q build
if exist dist rmdir /s /q dist
if exist *.spec del *.spec 2>nul

REM App icon: build assets\phoebix.ico from the logo if needed
set "ICON_ARGS="
if exist "assets\phoebix.png" if not exist "assets\phoebix.ico" (
  python -m pip install --upgrade pillow >nul 2>nul
  python tools\make_icon.py
)
if exist "assets\phoebix.ico" (
  set "ICON_ARGS=--icon assets\phoebix.ico --add-data assets;assets"
) else (
  echo Warning: assets\phoebix.ico not found - the exe will use the default icon.
)

REM Build executable
echo.
echo Building Phoebix.exe - this may take a minute...
echo.
python tools\make_version_info.py build\version_info.txt
if errorlevel 1 (
  echo Error: could not write the version information.
  pause
  exit /b 1
)
python -m PyInstaller --noconfirm --clean --onefile --windowed ^
  --name "Phoebix" ^
  --version-file "build\version_info.txt" ^
  --add-data "sample_state.json;." ^
  !ICON_ARGS! ^
  --distpath "dist" ^
  --workpath "build" ^
  main.py

if errorlevel 1 (
  echo.
  echo Build failed. Check the errors above.
  pause
  exit /b 1
)

REM Verify build
if not exist "dist\Phoebix.exe" (
  echo.
  echo Build failed: Phoebix.exe not found in dist directory.
  pause
  exit /b 1
)

REM Copy sample_state.json to dist folder
if exist "sample_state.json" (
  copy "sample_state.json" "dist\sample_state.json" >nul
)

echo.
echo ========================================================================
echo Build successful!
echo.
echo Release: dist\Phoebix.exe
echo Size:
for %%A in ("dist\Phoebix.exe") do echo   %%~sA bytes
echo.
echo To deploy on a new computer:
echo  1. Copy dist\Phoebix.exe to the target computer
echo  2. Double-click Phoebix.exe to run
echo  3. On first launch:
echo     - Database will be created in %%LOCALAPPDATA%%\Phoebix\
echo     - It starts empty: add products through Purchases or Inventory
echo     - Set a new password for the admin account
echo  4. Ready to use!
echo.
echo Login credentials (before password change):
echo   Username: admin, Password: admin123
echo   Username: cashier, Password: cashier123
echo ========================================================================
echo.
pause
