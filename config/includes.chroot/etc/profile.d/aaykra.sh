#!/bin/sh
# Aaykra terminal-session environment matching /etc/X11/Xsession.d

# Ensure XDG vars are set for non-login shells
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-XFCE}"
export XDG_SESSION_DESKTOP="${XDG_SESSION_DESKTOP:-xfce}"
export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-x11}"
export XDG_CONFIG_DIRS="/etc/xdg/xdg-xfce:/etc/xdg"
export XDG_DATA_DIRS="/usr/share/xfce4:/usr/local/share:/usr/share:/var/lib/snapd/desktop:/var/lib/flatpak/exports/share"

# GTK/Qt theme consistency
export GTK_THEME="${GTK_THEME:-Aaykra}"
export QT_QPA_PLATFORMTHEME="${QT_QPA_PLATFORMTHEME:-gtk3}"

# Make sure DBUS is available
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && [ -S "/run/user/$(id -u)/bus" ]; then
  DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
  export DBUS_SESSION_BUS_ADDRESS
fi