"""
Quick Settings popup: Wi-Fi, Bluetooth, volume, brightness, night light, battery, mode.
GTK3 anchored popup for panel launcher.
"""
import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gtk, Gdk, GLib

from .common import LOG, get_desktop_mode, set_desktop_mode, get_desktop_accent, set_desktop_accent
from .compositor import get_compositor_status, set_compositor
from .flatpak import is_flathub_enabled
from .panel import get_available_layouts, get_current_layout, apply_layout


class QuickSettings(Gtk.Window):
    """Anchored quick settings popup."""

    def __init__(self, anchor_widget: Gtk.Widget = None):
        super().__init__(type=Gtk.WindowType.POPUP)
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)

        # Position relative to anchor
        if anchor_widget:
            self.set_transient_for(anchor_widget.get_toplevel())
            self.set_position(Gtk.WindowPosition.CENTER_ON_PARENT)

        self.set_default_size(360, 480)

        # Main container
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        box.get_style_context().add_class("aaykra-quick-settings")
        self.add(box)

        # Header
        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        header.set_margin_top(16)
        header.set_margin_bottom(8)
        header.set_margin_start(16)
        header.set_margin_end(16)
        box.pack_start(header, False, False, 0)

        title = Gtk.Label(label="Quick Settings")
        title.get_style_context().add_class("heading")
        header.pack_start(title, True, True, 0)

        close_btn = Gtk.Button.new_from_icon_name("window-close-symbolic", Gtk.IconSize.BUTTON)
        close_btn.set_relief(Gtk.ReliefStyle.NONE)
        close_btn.connect("clicked", lambda _: self.destroy())
        header.pack_end(close_btn, False, False, 0)

        # Separator
        sep = Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL)
        box.pack_start(sep, False, False, 0)

        # Content area
        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        content.set_margin_top(8)
        content.set_margin_bottom(16)
        content.set_margin_start(16)
        content.set_margin_end(16)
        box.pack_start(content, True, True, 0)

        # Network
        content.pack_start(self._create_network_section(), False, False, 0)

        # Bluetooth
        content.pack_start(self._create_bluetooth_section(), False, False, 0)

        # Volume
        content.pack_start(self._create_volume_section(), False, False, 0)

        # Brightness
        content.pack_start(self._create_brightness_section(), False, False, 0)

        # Night Light
        content.pack_start(self._create_night_light_section(), False, False, 0)

        # Battery
        content.pack_start(self._create_battery_section(), False, False, 0)

        # Separator
        sep2 = Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL)
        content.pack_start(sep2, False, False, 0)

        # Mode toggle (light/dark)
        content.pack_start(self._create_mode_section(), False, False, 0)

        # Composer toggle
        content.pack_start(self._create_compositor_section(), False, False, 0)

        # Settings button
        settings_row = self._create_action_row(
            "Settings",
            "preferences-system-symbolic",
            lambda _: self._open_settings()
        )
        content.pack_start(settings_row, False, False, 0)

        self.show_all()

    def _create_section_header(self, title: str, icon: str) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        img = Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.BUTTON)
        box.pack_start(img, False, False, 0)
        label = Gtk.Label(label=title)
        label.get_style_context().add_class("section-title")
        box.pack_start(label, True, True, 0)
        return box

    def _create_network_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Network", "network-wireless-symbolic")
        box.pack_start(header, False, False, 0)

        # Wi-Fi toggle
        wifi_switch = Gtk.Switch()
        wifi_switch.set_active(self._get_wifi_enabled())
        wifi_switch.connect("notify::active", self._on_wifi_toggled)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        row.pack_start(Gtk.Label(label="Wi-Fi"), True, True, 0)
        row.pack_end(wifi_switch, False, False, 0)
        box.pack_start(row, False, False, 0)

        # Network list (placeholder)
        net_label = Gtk.Label(label="Click to open NetworkManager")
        net_label.get_style_context().add_class("dim-label")
        net_label.set_xalign(0)
        net_label.set_margin_top(4)
        box.pack_start(net_label, False, False, 0)

        return box

    def _create_bluetooth_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Bluetooth", "bluetooth-symbolic")
        box.pack_start(header, False, False, 0)

        bt_switch = Gtk.Switch()
        bt_switch.set_active(self._get_bluetooth_enabled())
        bt_switch.connect("notify::active", self._on_bluetooth_toggled)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        row.pack_start(Gtk.Label(label="Bluetooth"), True, True, 0)
        row.pack_end(bt_switch, False, False, 0)
        box.pack_start(row, False, False, 0)

        return box

    def _create_volume_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Volume", "audio-volume-high-symbolic")
        box.pack_start(header, False, False, 0)

        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
        scale.set_value(self._get_volume())
        scale.set_draw_value(False)
        scale.connect("value-changed", self._on_volume_changed)
        box.pack_start(scale, False, False, 0)

        mute_check = Gtk.CheckButton(label="Mute")
        mute_check.set_active(self._get_mute())
        mute_check.connect("toggled", self._on_mute_toggled)
        box.pack_start(mute_check, False, False, 0)

        return box

    def _create_brightness_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Brightness", "display-brightness-symbolic")
        box.pack_start(header, False, False, 0)

        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
        scale.set_value(self._get_brightness())
        scale.set_draw_value(False)
        scale.connect("value-changed", self._on_brightness_changed)
        box.pack_start(scale, False, False, 0)

        return box

    def _create_night_light_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Night Light", "weather-clear-night-symbolic")
        box.pack_start(header, False, False, 0)

        nl_switch = Gtk.Switch()
        nl_switch.set_active(self._get_night_light())
        nl_switch.connect("notify::active", self._on_night_light_toggled)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        row.pack_start(Gtk.Label(label="Night Light"), True, True, 0)
        row.pack_end(nl_switch, False, False, 0)
        box.pack_start(row, False, False, 0)

        return box

    def _create_battery_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Battery", "battery-full-symbolic")
        box.pack_start(header, False, False, 0)

        level, charging = self._get_battery_status()
        label = Gtk.Label(label=f"{level}% {'(Charging)' if charging else ''}")
        label.get_style_context().add_class("dim-label")
        label.set_xalign(0)
        box.pack_start(label, False, False, 0)

        return box

    def _create_mode_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Appearance", "preferences-desktop-theme-symbolic")
        box.pack_start(header, False, False, 0)

        mode = get_desktop_mode()
        light_btn = Gtk.RadioButton.new_with_label_from_widget(None, "Light")
        dark_btn = Gtk.RadioButton.new_with_label_from_widget(light_btn, "Dark")
        light_btn.set_active(mode == "light")
        dark_btn.set_active(mode == "dark")

        def on_mode_toggled(btn):
            if btn.get_active():
                set_desktop_mode("light" if btn == light_btn else "dark")

        light_btn.connect("toggled", on_mode_toggled)
        dark_btn.connect("toggled", on_mode_toggled)

        mode_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
        mode_box.pack_start(light_btn, True, True, 0)
        mode_box.pack_start(dark_btn, True, True, 0)
        box.pack_start(mode_box, False, False, 0)

        return box

    def _create_compositor_section(self) -> Gtk.Box:
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header = self._create_section_header("Compositor", "preferences-desktop-effects-symbolic")
        box.pack_start(header, False, False, 0)

        status = get_compositor_status()
        picom_btn = Gtk.RadioButton.new_with_label_from_widget(None, "picom + alttab (rounded corners, shadows)")
        xfwm4_btn = Gtk.RadioButton.new_with_label_from_widget(picom_btn, "xfwm4 native (lighter, no previews)")
        picom_btn.set_active(status["active"] == "picom")
        xfwm4_btn.set_active(status["active"] == "xfwm4")

        def on_comp_toggled(btn):
            if btn.get_active():
                set_compositor("picom" if btn == picom_btn else "xfwm4")

        picom_btn.connect("toggled", on_comp_toggled)
        xfwm4_btn.connect("toggled", on_comp_toggled)

        box.pack_start(picom_btn, False, False, 0)
        box.pack_start(xfwm4_btn, False, False, 0)

        return box

    def _create_action_row(self, label: str, icon: str, callback) -> Gtk.Button:
        btn = Gtk.Button()
        btn.set_relief(Gtk.ReliefStyle.NONE)
        hbox = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        img = Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.BUTTON)
        hbox.pack_start(img, False, False, 0)
        lbl = Gtk.Label(label=label)
        lbl.set_xalign(0)
        hbox.pack_start(lbl, True, True, 0)
        btn.add(hbox)
        btn.connect("clicked", callback)
        return btn

    def _open_settings(self):
        import subprocess
        subprocess.Popen(["xfce4-settings-manager"])
        self.destroy()

    # Hardware state getters/setters (implement with actual system calls)
    def _get_wifi_enabled(self) -> bool:
        try:
            import subprocess
            result = subprocess.run(["nmcli", "-t", "-f", "WIFI", "radio"], capture_output=True, text=True)
            return result.stdout.strip() == "enabled"
        except Exception:
            return True

    def _on_wifi_toggled(self, switch, gparam):
        import subprocess
        enabled = switch.get_active()
        subprocess.run(["nmcli", "radio", "wifi", "on" if enabled else "off"])

    def _get_bluetooth_enabled(self) -> bool:
        try:
            import subprocess
            result = subprocess.run(["bluetoothctl", "show"], capture_output=True, text=True)
            return "Powered: yes" in result.stdout
        except Exception:
            return False

    def _on_bluetooth_toggled(self, switch, gparam):
        import subprocess
        enabled = switch.get_active()
        subprocess.run(["bluetoothctl", "power", "on" if enabled else "off"])

    def _get_volume(self) -> int:
        try:
            import subprocess
            result = subprocess.run(["pactl", "get-sink-volume", "@DEFAULT_SINK@"], capture_output=True, text=True)
            # Parse "Volume: front-left: 65536 / 100% / 0.00 dB"
            for part in result.stdout.split("/"):
                if "%" in part:
                    return int(part.strip().replace("%", ""))
        except Exception:
            pass
        return 50

    def _on_volume_changed(self, scale):
        import subprocess
        value = int(scale.get_value())
        subprocess.run(["pactl", "set-sink-volume", "@DEFAULT_SINK@", f"{value}%"])

    def _get_mute(self) -> bool:
        try:
            import subprocess
            result = subprocess.run(["pactl", "get-sink-mute", "@DEFAULT_SINK@"], capture_output=True, text=True)
            return "yes" in result.stdout.lower()
        except Exception:
            return False

    def _on_mute_toggled(self, check):
        import subprocess
        subprocess.run(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])

    def _get_brightness(self) -> int:
        try:
            import subprocess
            result = subprocess.run(["brightnessctl", "g"], capture_output=True, text=True)
            current = int(result.stdout.strip())
            result = subprocess.run(["brightnessctl", "m"], capture_output=True, text=True)
            max_bright = int(result.stdout.strip())
            return int((current / max_bright) * 100)
        except Exception:
            return 50

    def _on_brightness_changed(self, scale):
        import subprocess
        value = int(scale.get_value())
        subprocess.run(["brightnessctl", "set", f"{value}%"])

    def _get_night_light(self) -> bool:
        # GNOME night light or redshift/gammastep
        try:
            import subprocess
            result = subprocess.run(["gsettings", "get", "org.gnome.settings-daemon.plugins.color", "night-light-enabled"], capture_output=True, text=True)
            return "true" in result.stdout
        except Exception:
            return False

    def _on_night_light_toggled(self, switch, gparam):
        import subprocess
        enabled = switch.get_active()
        subprocess.run(["gsettings", "set", "org.gnome.settings-daemon.plugins.color", "night-light-enabled", str(enabled).lower()])

    def _get_battery_status(self) -> tuple:
        try:
            import subprocess
            result = subprocess.run(["upower", "-i", "/org/freedesktop/UPower/devices/battery_BAT0"], capture_output=True, text=True)
            level = 0
            charging = False
            for line in result.stdout.splitlines():
                if "percentage" in line:
                    level = int(line.split(":")[1].strip().replace("%", ""))
                if "state" in line and "charging" in line:
                    charging = True
            return level, charging
        except Exception:
            return 0, False


def show_quick_settings(anchor_widget: Gtk.Widget = None) -> QuickSettings:
    """Create and show quick settings popup."""
    popup = QuickSettings(anchor_widget)
    popup.show_all()
    return popup