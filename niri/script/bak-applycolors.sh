#!/bin/bash

# This script updates the niri config with the specified color scheme.

# Get the absolute path of the directory where the script is located
SCRIPT_DIR="$HOME/.config/niri/script"
CONFIG_DIR="$HOME/.config/niri"

BASE_CONFIG="$CONFIG_DIR/config.kdl"
COLOR_CONFIG="$CONFIG_DIR/dms/colors.kdl"
PYTHON_SCRIPT="$SCRIPT_DIR/update_config.py"
TMP_FILE="$CONFIG_DIR/config.kdl.tmp"

sleep 1.0

# --- Pre-flight checks ---
for file in "$BASE_CONFIG" "$COLOR_CONFIG" "$PYTHON_SCRIPT"; do
    if [ ! -f "$file" ]; then
        echo "Error: Required file not found: $file" >&2
        exit 1
    fi
done

# --- Execution ---
echo "Updating $BASE_CONFIG with theme from $COLOR_CONFIG..."

# Run the python script and redirect output to a temporary file
# Use python3 explicitly for better compatibility
python3 "$PYTHON_SCRIPT" "$BASE_CONFIG" "$COLOR_CONFIG" > "$TMP_FILE"
PYTHON_EXIT_STATUS=$? # Capture the exit status of the python command

# Check if the python script ran successfully and produced a non-empty output
if [ $PYTHON_EXIT_STATUS -ne 0 ]; then
    echo "Error: Python script '$PYTHON_SCRIPT' failed with exit status $PYTHON_EXIT_STATUS." >&2
    rm -f "$TMP_FILE" # Clean up any potentially created (but possibly empty/corrupted) temp file
    exit 1
elif [ ! -s "$TMP_FILE" ]; then # Check if file exists and is not empty
    echo "Error: Update script failed to generate a new config or produced an empty output. No changes were made." >&2
    rm -f "$TMP_FILE" # Clean up the empty temporary file
    exit 1
else
    # Atomically replace the old config with the new one
    mv "$TMP_FILE" "$BASE_CONFIG"
    if pgrep "kitty" > /dev/null; then
        kill -SIGUSR1 $(pidof kitty)
    fi
    # notify-send "OK" "Configuration updated successfully."
    # echo "Configuration updated successfully."
fi

exit 0
