@echo off
setlocal enabledelayedexpansion

:: ============================================================
:: convert-images-to-jpg.bat
:: Converts all images in a folder to JPG and reduces size.
:: Just double-click and follow the prompts!
:: Requires ImageMagick (auto-installed if missing).
:: ============================================================

echo.
echo  ==========================================
echo   Image to JPG Converter
echo  ==========================================
echo.

:: --- Ask for source folder ---
:ask_path
set "TARGET_PATH="
set /p "TARGET_PATH= Folder with your images (drag and drop it here): "

:: Strip surrounding quotes and trailing backslash
set "TARGET_PATH=!TARGET_PATH:"=!"
if "!TARGET_PATH:~-1!"=="\" set "TARGET_PATH=!TARGET_PATH:~0,-1!"

if "!TARGET_PATH!"=="" (
    echo   Please enter a folder path.
    goto ask_path
)
if not exist "!TARGET_PATH!" (
    echo   Folder not found. Please check the path and try again.
    goto ask_path
)

echo.

:: --- Ask for quality ---
:ask_quality
set "QUALITY="
set /p "QUALITY= Image quality - enter a number from 1 to 100 (press Enter for default 80): "
if "!QUALITY!"=="" set "QUALITY=80"

:: Validate it's a number between 1 and 100
set /a "Q_CHECK=!QUALITY!" 2>nul
if "!Q_CHECK!"=="0" if not "!QUALITY!"=="0" (
    echo   Please enter a number between 1 and 100.
    goto ask_quality
)
if !Q_CHECK! LSS 1 (
    echo   Please enter a number between 1 and 100.
    goto ask_quality
)
if !Q_CHECK! GTR 100 (
    echo   Please enter a number between 1 and 100.
    goto ask_quality
)

echo.

:: --- Ask for resize ---
set "RESIZE_DIM="
set "RESIZE_ANSWER="
set /p "RESIZE_ANSWER= Resize images? Type Y for yes or press Enter to skip: "
if /i "!RESIZE_ANSWER!"=="Y" (
    echo.
    echo   Enter the maximum size in pixels.
    echo   For example:
    echo     1920x1080  ^(landscape, e.g. photos for a TV or monitor^)
    echo     1080x1920  ^(portrait, e.g. phone wallpapers^)
    echo     1920x1920  ^(any orientation, longest side capped at 1920^)
    echo.
    :ask_resize
    set "RESIZE_DIM="
    set /p "RESIZE_DIM=   Max size (e.g. 1920x1920): "
    if "!RESIZE_DIM!"=="" (
        echo   Please enter a size or press Enter without Y to skip.
        goto ask_resize
    )
)

echo.

:: Check ImageMagick is installed, auto-install via winget if missing
where magick >nul 2>&1
if errorlevel 1 (
    echo [INFO] ImageMagick not found. Attempting to install via winget...
    where winget >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] winget not found. Install ImageMagick manually: https://imagemagick.org
        pause
        exit /b 1
    )
    winget install ImageMagick.ImageMagick --silent --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo [ERROR] ImageMagick installation failed. Install it manually: https://imagemagick.org
        pause
        exit /b 1
    )
    :: Refresh PATH so magick is available in this session
    for /f "tokens=*" %%P in ('powershell -NoProfile -Command "[System.Environment]::GetEnvironmentVariable(\"PATH\",\"Machine\")"') do set "PATH=%%P;%PATH%"
    where magick >nul 2>&1
    if errorlevel 1 (
        echo [WARN] ImageMagick installed but magick not on PATH yet. Please re-run this script.
        pause
        exit /b 1
    )
    echo [INFO] ImageMagick installed successfully.
)

:: Create output folder (always saves to a 'converted' subfolder)
set "OUT_DIR=!TARGET_PATH!\converted"
if not exist "!OUT_DIR!" mkdir "!OUT_DIR!"

echo.
echo  ==========================================
echo   Starting conversion...
echo  ==========================================
echo   Source  : !TARGET_PATH!
echo   Output  : !OUT_DIR!
echo   Quality : !QUALITY!%%
if defined RESIZE_DIM (
    echo   Max size: !RESIZE_DIM!
) else (
    echo   Resize  : none
)
echo.

set "COUNT=0"
set "SKIPPED=0"

:: Process supported image formats (case-insensitive on Windows FS)
for %%E in (png bmp gif tiff tif webp jpeg jpg) do (
    for %%F in ("!TARGET_PATH!\*.%%E") do (
        set "SRC=%%~fF"
        set "NAME=%%~nF"
        set "EXT=%%~xF"
        set "SKIP=0"

        :: Skip .jpg files when writing to the same folder to avoid loops
        if /i "!EXT!"==".jpg" if /i "!OUT_DIR!"=="!TARGET_PATH!" set "SKIP=1"

        if "!SKIP!"=="1" (
            set /a SKIPPED+=1
        ) else (
            set "DEST=!OUT_DIR!\!NAME!.jpg"
            echo Converting: %%~nxF  -^>  !NAME!.jpg
            magick "!SRC!" -quality !QUALITY! -resize "!RESIZE_DIM!>" "!DEST!"
            if errorlevel 1 (
                echo [WARN] Failed to convert: !SRC!
            ) else (
                set /a COUNT+=1
            )
        )
    )
)

echo.
echo  ==========================================
echo   Done! Converted !COUNT! image(s).
echo   Your JPG files are saved in:
echo   !OUT_DIR!
echo  ==========================================
echo.
pause
endlocal
