#!/bin/bash

# ============================================================
# convert-images-to-jpg.sh
# Converts all images in a folder to JPG and reduces size.
# Just run it and follow the prompts!
# Requires ImageMagick (auto-installed via Homebrew if missing).
# ============================================================

echo ""
echo " =========================================="
echo "  Image to JPG Converter"
echo " =========================================="
echo ""

# --- Auto-install ImageMagick via Homebrew if missing ---
if ! command -v magick &>/dev/null && ! command -v convert &>/dev/null; then
    echo " [INFO] ImageMagick not found. Attempting to install via Homebrew..."
    if ! command -v brew &>/dev/null; then
        echo " [ERROR] Homebrew not found. Install it from https://brew.sh, then re-run this script."
        exit 1
    fi
    brew install imagemagick
    if [ $? -ne 0 ]; then
        echo " [ERROR] ImageMagick installation failed. Install it manually: https://imagemagick.org"
        exit 1
    fi
    echo " [INFO] ImageMagick installed successfully."
    echo ""
fi

# Use 'magick' if available (v7+), fall back to 'convert' (v6)
MAGICK_CMD="magick"
command -v magick &>/dev/null || MAGICK_CMD="convert"

# --- Ask for source folder ---
while true; do
    echo -n " Folder with your images (drag and drop it here): "
    read TARGET_PATH

    # Strip surrounding quotes and trailing slash
    TARGET_PATH="${TARGET_PATH%/}"
    TARGET_PATH="${TARGET_PATH#\"}"
    TARGET_PATH="${TARGET_PATH%\"}"
    TARGET_PATH="${TARGET_PATH/\\ / }"   # fix drag-and-drop escaped spaces on macOS

    if [ -z "$TARGET_PATH" ]; then
        echo "  Please enter a folder path."
        continue
    fi
    if [ ! -d "$TARGET_PATH" ]; then
        echo "  Folder not found. Please check the path and try again."
        continue
    fi
    break
done

echo ""

# --- Ask for quality ---
while true; do
    echo -n " Image quality - enter a number from 1 to 100 (press Enter for default 80): "
    read QUALITY
    QUALITY="${QUALITY:-80}"

    if ! [[ "$QUALITY" =~ ^[0-9]+$ ]] || [ "$QUALITY" -lt 1 ] || [ "$QUALITY" -gt 100 ]; then
        echo "  Please enter a number between 1 and 100."
        continue
    fi
    break
done

echo ""

# --- Ask for resize ---
RESIZE_DIM=""
echo -n " Resize images? Type Y for yes or press Enter to skip: "
read RESIZE_ANSWER

if [[ "${RESIZE_ANSWER,,}" == "y" ]]; then
    echo ""
    echo "  Enter the maximum size in pixels."
    echo "  For example:"
    echo "    1920x1080  (landscape, e.g. photos for a TV or monitor)"
    echo "    1080x1920  (portrait, e.g. phone wallpapers)"
    echo "    1920x1920  (any orientation, longest side capped at 1920)"
    echo ""
    while true; do
        echo -n "  Max size (e.g. 1920x1920): "
        read RESIZE_DIM
        if [ -z "$RESIZE_DIM" ]; then
            echo "  Please enter a size."
            continue
        fi
        break
    done
fi

echo ""

# --- Create output folder ---
OUT_DIR="${TARGET_PATH}/converted"
mkdir -p "$OUT_DIR"

echo " =========================================="
echo "  Starting conversion..."
echo " =========================================="
echo "  Source  : $TARGET_PATH"
echo "  Output  : $OUT_DIR"
echo "  Quality : ${QUALITY}%"
if [ -n "$RESIZE_DIM" ]; then
    echo "  Max size: $RESIZE_DIM"
else
    echo "  Resize  : none"
fi
echo ""

COUNT=0
SKIPPED=0

# --- Process supported image formats ---
shopt -s nullglob nocaseglob
for SRC in "$TARGET_PATH"/*.{png,bmp,gif,tiff,tif,webp,jpeg,jpg}; do
    NAME=$(basename "${SRC%.*}")
    EXT="${SRC##*.}"
    DEST="$OUT_DIR/${NAME}.jpg"

    # Skip .jpg files if output equals source folder (loop prevention)
    if [[ "${EXT,,}" == "jpg" || "${EXT,,}" == "jpeg" ]] && [ "$OUT_DIR" = "$TARGET_PATH" ]; then
        ((SKIPPED++))
        continue
    fi

    echo "  Converting: $(basename "$SRC")  ->  ${NAME}.jpg"

    if [ -n "$RESIZE_DIM" ]; then
        $MAGICK_CMD "$SRC" -quality "$QUALITY" -resize "${RESIZE_DIM}>" "$DEST"
    else
        $MAGICK_CMD "$SRC" -quality "$QUALITY" "$DEST"
    fi

    if [ $? -ne 0 ]; then
        echo "  [WARN] Failed to convert: $SRC"
    else
        ((COUNT++))
    fi
done
shopt -u nullglob nocaseglob

echo ""
echo " =========================================="
echo "  Done! Converted ${COUNT} image(s)."
echo "  Your JPG files are saved in:"
echo "  $OUT_DIR"
echo " =========================================="
echo ""
