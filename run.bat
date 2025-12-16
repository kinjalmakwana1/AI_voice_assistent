@echo off
SETLOCAL ENABLEDELAYEDEXPANSION

REM ============================================
REM  Auto Setup and Run Script (Windows)
REM  
REM  Automatically sets up environment and runs the application
REM  Compatible with RTX 3050, 3080, and 5080
REM ============================================

echo.
echo ============================================
echo   Restaurant AI Voice Assistant
echo   Auto Setup and Run
echo ============================================
echo.

REM --- Check conda or miniconda ---
where conda >nul 2>&1
IF ERRORLEVEL 1 (
    where miniconda >nul 2>&1
    IF ERRORLEVEL 1 (
        echo [ERROR] conda or miniconda not found in PATH.
        echo Please install Anaconda or Miniconda, or open "Anaconda Prompt".
        echo.
        pause
        EXIT /B 1
    )
)

REM --- Get script directory (absolute path) ---
SET SCRIPT_DIR=%~dp0
for %%I in ("%SCRIPT_DIR%") do set "SCRIPT_DIR_ABS=%%~fI"

REM --- Detect GPU ---
echo [INFO] Detecting hardware configuration...
nvidia-smi >nul 2>&1
IF ERRORLEVEL 1 (
    echo [INFO] No GPU detected. Using CPU environment.
    SET ENV_TYPE=cpu
    SET ENV_FILE=cpu_env.yml
    SET ENV_NAME=voice_assistant_cpu
    GOTO :CHECK_ENV
)

REM Get GPU name (skip header line, use csv format)
SET GPU_NAME=
FOR /F "skip=1 tokens=*" %%i IN ('nvidia-smi --query-gpu^=name --format^=csv 2^>nul') DO (
    SET GPU_NAME=%%i
    GOTO :PROCESS_GPU
)

:PROCESS_GPU
IF "!GPU_NAME!"=="" (
    echo [WARN] GPU detected but could not determine model.
    SET ENV_TYPE=gpu3080
    SET ENV_FILE=gpu3080_env.yml
    SET ENV_NAME=voice_assistant_gpu3080
    GOTO :CHECK_ENV
)

REM Remove quotes if present
SET GPU_NAME=!GPU_NAME:"=!

IF "!GPU_NAME!"=="" (
    echo [WARN] GPU detected but could not determine model.
    SET ENV_TYPE=gpu3080
    SET ENV_FILE=gpu3080_env.yml
    SET ENV_NAME=voice_assistant_gpu3080
    GOTO :CHECK_ENV
)

echo [INFO] GPU detected: !GPU_NAME!

REM Check for RTX 3050
echo !GPU_NAME! | findstr /i "3050" >nul
IF NOT ERRORLEVEL 1 (
    echo [INFO] RTX 3050 detected.
    SET ENV_TYPE=gpu3050
    SET ENV_FILE=gpu3050_env.yml
    SET ENV_NAME=voice_assistant_gpu3050
    GOTO :CHECK_ENV
)

REM Check for RTX 3080
echo !GPU_NAME! | findstr /i "3080" >nul
IF NOT ERRORLEVEL 1 (
    echo [INFO] RTX 3080 detected.
    SET ENV_TYPE=gpu3080
    SET ENV_FILE=gpu3080_env.yml
    SET ENV_NAME=voice_assistant_gpu3080
    GOTO :CHECK_ENV
)

REM Check for RTX 5080
echo !GPU_NAME! | findstr /i "5080" >nul
IF NOT ERRORLEVEL 1 (
    echo [INFO] RTX 5080 detected.
    SET ENV_TYPE=gpu5080
    SET ENV_FILE=gpu5080_env.yml
    SET ENV_NAME=voice_assistant_gpu5080
    GOTO :CHECK_ENV
)

REM Check for other 30 series (3060, 3070 - use 3080 config)
echo !GPU_NAME! | findstr /i "3060 3070" >nul
IF NOT ERRORLEVEL 1 (
    echo [INFO] RTX 30 series detected. Using RTX 3080 configuration.
    SET ENV_TYPE=gpu3080
    SET ENV_FILE=gpu3080_env.yml
    SET ENV_NAME=voice_assistant_gpu3080
    GOTO :CHECK_ENV
)

REM Default to RTX 3080 for unknown GPUs
echo [WARN] Unknown GPU model: !GPU_NAME!
echo [INFO] Using RTX 3080 configuration (CUDA 11.8 compatible).
SET ENV_TYPE=gpu3080
SET ENV_FILE=gpu3080_env.yml
SET ENV_NAME=voice_assistant_gpu3080

:CHECK_ENV
echo.
echo ============================================
echo   Environment: %ENV_NAME%
echo ============================================
echo.

REM --- Check if environment exists ---
call conda env list | findstr /C:"%ENV_NAME%" >nul
IF NOT ERRORLEVEL 1 (
    echo [OK] Environment "%ENV_NAME%" exists.
    GOTO :ACTIVATE_ENV
)

REM --- Environment doesn't exist, create it ---
echo [INFO] Environment "%ENV_NAME%" not found.
SET /P CREATE_ENV="Create environment? (y/n): "
IF /I NOT "!CREATE_ENV!"=="y" (
    echo [INFO] Setup cancelled. Please create environment manually.
    pause
    EXIT /B 1
)

SET ENV_FILE_PATH=%SCRIPT_DIR_ABS%env\%ENV_FILE%

IF NOT EXIST "%ENV_FILE_PATH%" (
    echo [ERROR] Environment file not found: %ENV_FILE_PATH%
    pause
    EXIT /B 1
)

echo.
echo [INFO] Creating environment (this may take several minutes)...
call conda env create -f "%ENV_FILE_PATH%"
IF ERRORLEVEL 1 (
    echo [ERROR] Failed to create environment.
    pause
    EXIT /B 1
)

echo.
echo [SUCCESS] Environment created!

:ACTIVATE_ENV
echo.
echo [INFO] Activating environment: %ENV_NAME%
call conda activate %ENV_NAME%
IF ERRORLEVEL 1 (
    echo [ERROR] Failed to activate environment.
    pause
    EXIT /B 1
)

:VERIFY_PACKAGES
echo.
echo [INFO] Verifying required packages...

REM Check critical packages
SET MISSING_PACKAGES=

python -c "import torch" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! torch
)

python -c "import transformers" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! transformers
)

python -c "import faster_whisper" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! faster-whisper
)

python -c "import TTS" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! TTS
)

python -c "import sounddevice" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! sounddevice
)

python -c "import soundfile" >nul 2>&1
IF ERRORLEVEL 1 (
    SET MISSING_PACKAGES=!MISSING_PACKAGES! soundfile
)

IF NOT "!MISSING_PACKAGES!"=="" (
    echo [WARN] Missing packages detected: !MISSING_PACKAGES!
    echo [INFO] Installing missing packages...
    pip install !MISSING_PACKAGES!
    IF ERRORLEVEL 1 (
        echo [ERROR] Failed to install packages.
        echo [INFO] Try installing manually: pip install !MISSING_PACKAGES!
        pause
        EXIT /B 1
    )
    echo [SUCCESS] Packages installed!
) ELSE (
    echo [OK] All critical packages are installed.
)

:CHECK_FILES
echo.
echo [INFO] Checking required files...

REM --- Get project root (parent of voice_platform) ---
for %%I in ("%SCRIPT_DIR_ABS%..") do set "PROJECT_ROOT=%%~fI"

REM Check for restaurant_data.json in project root
SET DATA_FILE=%PROJECT_ROOT%\data\restaurant_data.json
SET DATA_FILE_ALT=%SCRIPT_DIR_ABS%data\restaurant_data.json

IF EXIST "%DATA_FILE%" (
    echo [OK] Found restaurant_data.json: %DATA_FILE%
    GOTO :CHECK_VOICE
) ELSE IF EXIST "%DATA_FILE_ALT%" (
    echo [WARN] Found restaurant_data.json in voice_platform/data/ (should be in project root)
    echo [INFO] Copying to correct location...
    IF NOT EXIST "%PROJECT_ROOT%\data" mkdir "%PROJECT_ROOT%\data"
    copy "%DATA_FILE_ALT%" "%DATA_FILE%" >nul
    IF ERRORLEVEL 1 (
        echo [ERROR] Failed to copy file. Please copy manually.
        pause
        EXIT /B 1
    )
    echo [OK] File copied to correct location: %DATA_FILE%
    GOTO :CHECK_VOICE
) ELSE (
    echo [ERROR] Required file not found: %DATA_FILE%
    echo.
    echo Please create the data folder and add restaurant_data.json:
    echo   1. Create folder: %PROJECT_ROOT%\data
    echo   2. Place restaurant_data.json in that folder
    echo   3. Create folder: %PROJECT_ROOT%\data\saved_voices
    echo   4. Place refe2.wav in saved_voices folder
    echo.
    pause
    EXIT /B 1
)

:CHECK_VOICE
REM Check for voice clone file
SET VOICE_FILE=%PROJECT_ROOT%\data\saved_voices\refe2.wav
SET VOICE_FILE_ALT=%SCRIPT_DIR_ABS%data\saved_voices\refe2.wav

IF EXIST "%VOICE_FILE%" (
    echo [OK] Found voice clone file: %VOICE_FILE%
) ELSE IF EXIST "%VOICE_FILE_ALT%" (
    echo [WARN] Found voice file in voice_platform/data/ (should be in project root)
    echo [INFO] Copying to correct location...
    IF NOT EXIST "%PROJECT_ROOT%\data\saved_voices" mkdir "%PROJECT_ROOT%\data\saved_voices"
    copy "%VOICE_FILE_ALT%" "%VOICE_FILE%" >nul
    IF ERRORLEVEL 1 (
        echo [WARN] Failed to copy voice file. Application may not work correctly.
    ) ELSE (
        echo [OK] Voice file copied to correct location: %VOICE_FILE%
    )
) ELSE (
    echo [WARN] Voice clone file not found: %VOICE_FILE%
    echo [INFO] Application may not work correctly without voice file.
    echo [INFO] Continuing anyway (you can add the file later)...
)

echo [OK] File checks complete.

:RUN_APP
echo.
echo ============================================
echo   Starting Application
echo ============================================
echo.

REM --- Navigate to voice_platform directory ---
cd /d "%SCRIPT_DIR_ABS%"

REM --- Add project root to PYTHONPATH ---
set "PYTHONPATH=%PROJECT_ROOT%;%PYTHONPATH%"

REM --- Run application ---
echo [INFO] Running application in environment: %ENV_NAME%
echo [INFO] Working directory: %CD%
echo [INFO] PYTHONPATH: %PYTHONPATH%
echo.

REM Run directly from voice_platform directory (main.py handles imports)
REM If Whisper model fails, it will automatically clear cache and re-download
python main.py

IF ERRORLEVEL 1 (
    echo.
    echo [ERROR] Application failed to run.
    echo.
    echo Troubleshooting:
    echo   1. Check if environment is correct: conda env list
    echo   2. Verify packages: pip list ^| findstr "torch transformers faster-whisper TTS"
    echo   3. Try manual activation: conda activate %ENV_NAME%
    echo   4. Then run: cd voice_platform ^&^& python main.py
    echo   5. Check for import errors in the output above
    echo.
    pause
    EXIT /B 1
)

ENDLOCAL
