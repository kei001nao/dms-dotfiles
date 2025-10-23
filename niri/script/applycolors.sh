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

# Check if the python script ran successfully and produced a non-empty output
if [ -s "$TMP_FILE" ]; then
    # Atomically replace the old config with the new one
    mv "$TMP_FILE" "$BASE_CONFIG"
    if pgrep "kitty" > /dev/null; then
        kill -SIGUSR1 $(pidof kitty)
    fi

    #current_gtk_theme=$(gsettings get org.gnome.desktop.interface gtk-theme)
    #if [ -n "$current_gtk_theme" ]; then
    #    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
    #    sleep 0.5
        #gsettings set org.gnome.desktop.interface gtk-theme "$current_gtk_theme"
    #    gsettings set org.gnome.desktop.interface gtk-theme 'Colloid'
    #    notify-send "OK" "$current_gtk_theme"
    #fi

    #current_kvantum_theme=$(grep -E "^theme=" ~/.config/Kvantum/kvantum.kvconfig | cut -d'=' -f2)
    #if [ -n "$current_kvantum_theme" ]; then
    #    kvantummanager --set "$current_kvantum_theme"
    #fi

    #if command -v xfconf-query &> /dev/null; then
    #    current_xfce_theme=$(xfconf-query -c xsettings -p /Net/ThemeName)
    #    if [ -n "$current_xfce_theme" ]; then
    #        xfconf-query -c xsettings -p /Net/ThemeName -s "Adwaita"
    #        sleep 0.5
    #        xfconf-query -c xsettings -p /Net/ThemeName -s "$current_xfce_theme"
    #    fi
    #fi

    # notify-send "OK" "Configuration updated successfully."
    # echo "Configuration updated successfully."
else
    echo "Error: Update script failed to generate a new config. No changes were made." >&2
    # Clean up the empty temporary file
    rm -f "$TMP_FILE"
    exit 1
fi

exit 0
