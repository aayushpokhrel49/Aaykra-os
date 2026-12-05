"""
Welcome/first-run GUI: pages, first-run marker, inline error states.
GTK3 application with stacked pages.
"""
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GLib, GdkPixbuf

from .catalog import get_app_categories, get_driver_categories, get_shortcut_mappings, get_cheatsheet_notes, get_wallpaper_list, get_default_wallpapers
from .common import LOG, AAYKRA_CONFIG_DIR, is_live_session
from .branding import get_product_name, get_version, get_codename, get_homepage, get_bug_report_url, get_live_user_fullname
from .drivers import detect_hardware, get_driver_plan
from .flatpak import is_flathub_enabled, get_installed_apps, install_app, get_catalogue_apps
from .theme import apply_theme, get_accent_colors, load_tokens
from .panel import get_available_layouts, get_current_layout, apply_layout


FIRST_RUN_MARKER = AAYKRA_CONFIG_DIR / "welcome-done"


class WelcomePage(Gtk.Box):
    """Base class for welcome pages."""

    def __init__(self, title: str, subtitle: str = ""):
        super().__init__(orientation=Gtk.Orientation.VERTICAL, spacing=24)
        self.set_margin_top(48)
        self.set_margin_bottom(48)
        self.set_margin_start(64)
        self.set_margin_end(64)

        # Header
        header = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        header.set_halign(Gtk.Align.CENTER)
        self.pack_start(header, False, False, 0)

        title_label = Gtk.Label(label=title)
        title_label.get_style_context().add_class("welcome-title")
        header.pack_start(title_label, False, False, 0)

        if subtitle:
            sub_label = Gtk.Label(label=subtitle)
            sub_label.get_style_context().add_class("welcome-subtitle")
            header.pack_start(sub_label, False, False, 0)

        # Separator
        sep = Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL)
        sep.set_margin_top(16)
        sep.set_margin_bottom(16)
        self.pack_start(sep, False, False, 0)


class WelcomeApp(Gtk.Application):
    """Aaykra Welcome application."""

    def __init__(self):
        super().__init__(
            application_id="org.aaykra.Welcome",
            flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE,
        )
        self.window = None
        self.stack = None
        self.pages = []
        self.current_page = 0
        self.hardware = {}
        self.driver_plan = []
        self.selected_drivers = set()
        self.selected_apps = set()

    def do_activate(self):
        if self.window:
            self.window.present()
            return

        self.window = Gtk.ApplicationWindow(application=self)
        self.window.set_title(f"Welcome to {get_product_name()}")
        self.window.set_default_size(900, 640)
        self.window.set_resizable(False)
        self.window.set_position(Gtk.WindowPosition.CENTER)

        # Main layout
        main_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=0)
        self.window.add(main_box)

        # Sidebar
        sidebar = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        sidebar.set_size_request(240, -1)
        sidebar.get_style_context().add_class("welcome-sidebar")
        main_box.pack_start(sidebar, False, False, 0)

        # Logo
        logo_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        logo_box.set_margin_top(32)
        logo_box.set_margin_bottom(24)
        logo_box.set_margin_start(24)
        logo_box.set_margin_end(24)
        sidebar.pack_start(logo_box, False, False, 0)

        logo_img = Gtk.Image.new_from_icon_name("aaykra-start", Gtk.IconSize.DIALOG)
        logo_box.pack_start(logo_img, False, False, 0)

        product_label = Gtk.Label(label=f"{get_product_name()} {get_version()}")
        product_label.get_style_context().add_class("sidebar-title")
        logo_box.pack_start(product_label, False, False, 0)

        codename_label = Gtk.Label(label=f'"{get_codename()}"')
        codename_label.get_style_context().add_class("sidebar-subtitle")
        logo_box.pack_start(codename_label, False, False, 0)

        # Navigation list
        nav_list = Gtk.ListBox()
        nav_list.set_selection_mode(Gtk.SelectionMode.SINGLE)
        nav_list.get_style_context().add_class("welcome-nav")
        sidebar.pack_start(nav_list, True, True, 0)

        # Pages
        self.pages = [
            ("start", "Start", "view-refresh-symbolic"),
            ("panel", "Panel Layout", "preferences-desktop-layout-symbolic"),
            ("theme", "Theme & Wallpaper", "preferences-desktop-theme-symbolic"),
            ("drivers", "Drivers", "preferences-system-symbolic"),
            ("apps", "Applications", "org.gnome.Software-symbolic"),
            ("shortcuts", "Shortcuts", "input-keyboard-symbolic"),
            ("finish", "Finish", "emblem-ok-symbolic"),
        ]

        self.page_widgets = {}
        for page_id, label, icon in self.pages:
            row = Gtk.ListBoxRow()
            box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
            box.set_margin_top(8)
            box.set_margin_bottom(8)
            box.set_margin_start(16)
            box.set_margin_end(16)

            img = Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.BUTTON)
            box.pack_start(img, False, False, 0)

            lbl = Gtk.Label(label=label)
            lbl.set_xalign(0)
            box.pack_start(lbl, True, True, 0)

            row.add(box)
            nav_list.add(row)
            self.page_widgets[page_id] = row

        nav_list.connect("row-selected", self._on_page_selected)
        nav_list.select_row(self.page_widgets["start"])

        # Stack for pages
        self.stack = Gtk.Stack()
        self.stack.set_transition_type(Gtk.StackTransitionType.SLIDE_LEFT_RIGHT)
        self.stack.set_transition_duration(200)
        main_box.pack_start(self.stack, True, True, 0)

        # Create page content
        self._create_pages()

        # Bottom bar
        bottom_bar = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        bottom_bar.get_style_context().add_class("welcome-bottom")
        bottom_bar.set_margin_top(16)
        bottom_bar.set_margin_bottom(16)
        bottom_bar.set_margin_start(24)
        bottom_bar.set_margin_end(24)
        sidebar.pack_start(bottom_bar, False, False, 0)

        self.back_btn = Gtk.Button(label="Back")
        self.back_btn.connect("clicked", self._on_back)
        self.back_btn.set_sensitive(False)
        bottom_bar.pack_start(self.back_btn, True, True, 0)

        self.next_btn = Gtk.Button(label="Next")
        self.next_btn.get_style_context().add_class("suggested-action")
        self.next_btn.connect("clicked", self._on_next)
        bottom_bar.pack_end(self.next_btn, True, True, 0)

        self.window.show_all()

    def _create_pages(self):
        """Create all page widgets."""
        self._create_start_page()
        self._create_panel_page()
        self._create_theme_page()
        self._create_drivers_page()
        self._create_apps_page()
        self._create_shortcuts_page()
        self._create_finish_page()

    def _create_start_page(self):
        page = WelcomePage("Welcome to Aaykra", "A familiar, polished Debian experience")
        self.stack.add_named(page, "start")

        # Features grid
        grid = Gtk.Grid()
        grid.set_column_spacing(24)
        grid.set_row_spacing(24)
        grid.set_margin_top(24)
        page.pack_start(grid, True, True, 0)

        features = [
            ("Familiar Desktop", "Bottom-centered panel, Whisker menu, system tray", "preferences-desktop-layout-symbolic"),
            ("Essential Apps", "Firefox ESR, Files, Terminal, Media Player, Office", "org.gnome.Software-symbolic"),
            ("Hardware Support", "One-click NVIDIA, Wi-Fi, and firmware installation", "preferences-system-symbolic"),
            ("More via Flathub", "Thousands of sandboxed applications", "org.gnome.Software-symbolic"),
        ]

        for i, (title, desc, icon) in enumerate(features):
            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
            card.get_style_context().add_class("feature-card")
            card.set_margin_top(12)
            card.set_margin_bottom(12)
            card.set_margin_start(12)
            card.set_margin_end(12)

            img = Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.DIALOG)
            card.pack_start(img, False, False, 0)

            lbl_title = Gtk.Label(label=title)
            lbl_title.get_style_context().add_class("feature-title")
            card.pack_start(lbl_title, False, False, 0)

            lbl_desc = Gtk.Label(label=desc)
            lbl_desc.get_style_context().add_class("feature-desc")
            lbl_desc.set_line_wrap(True)
            lbl_desc.set_max_width_chars(30)
            card.pack_start(lbl_desc, False, False, 0)

            grid.attach(card, i % 2, i // 2, 1, 1)

    def _create_panel_page(self):
        page = WelcomePage("Panel Layout", "Choose your preferred panel position and alignment")
        self.stack.add_named(page, "panel")

        layouts = get_available_layouts()
        current = get_current_layout()

        radio_group = None
        for layout_id, xml_file in layouts.items():
            card = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
            card.get_style_context().add_class("layout-card")
            card.set_margin_top(12)
            card.set_margin_bottom(12)
            card.set_margin_start(24)
            card.set_margin_end(24)

            radio = Gtk.RadioButton.new_with_label_from_widget(radio_group, "")
            radio.set_active(layout_id == current)
            radio_group = radio
            card.pack_start(radio, False, False, 0)

            info = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            card.pack_start(info, True, True, 0)

            name = layout_id.replace("-", " ").title()
            lbl_name = Gtk.Label(label=name)
            lbl_name.get_style_context().add_class("card-title")
            lbl_name.set_xalign(0)
            info.pack_start(lbl_name, False, False, 0)

            desc_map = {
                "bottom-center": "Windows 11 style centered panel",
                "bottom-left": "Windows 10 style left-aligned panel",
                "top-center": "macOS/GNOME style top panel",
                "top-left": "Classic top-left panel",
            }
            lbl_desc = Gtk.Label(label=desc_map.get(layout_id, ""))
            lbl_desc.get_style_context().add_class("card-desc")
            lbl_desc.set_xalign(0)
            info.pack_start(lbl_desc, False, False, 0)

            def on_toggled(btn, lid=layout_id):
                if btn.get_active():
                    apply_layout(lid)

            radio.connect("toggled", on_toggled)
            page.pack_start(card, False, False, 0)

    def _create_theme_page(self):
        page = WelcomePage("Theme & Wallpaper", "Choose your color scheme, accent color, and wallpaper")
        self.stack.add_named(page, "theme")

        # Mode selector
        mode_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
        mode_box.set_margin_top(16)
        page.pack_start(mode_box, False, False, 0)

        mode_label = Gtk.Label(label="Mode:")
        mode_label.get_style_context().add_class("section-label")
        mode_box.pack_start(mode_label, False, False, 0)

        mode_group = None
        for mode in ["light", "dark"]:
            radio = Gtk.RadioButton.new_with_label_from_widget(mode_group, mode.title())
            radio.set_active(mode == "light")  # default
            mode_group = radio
            mode_box.pack_start(radio, False, False, 0)

        # Accent selector
        accent_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
        accent_box.set_margin_top(16)
        page.pack_start(accent_box, False, False, 0)

        accent_label = Gtk.Label(label="Accent:")
        accent_label.get_style_context().add_class("section-label")
        accent_box.pack_start(accent_label, False, False, 0)

        for accent in ["blue", "purple", "pink", "green", "orange", "red"]:
            btn = Gtk.RadioButton.new_with_label_from_widget(mode_group, "")  # dummy group
            btn.get_style_context().add_class("accent-btn")
            btn.set_size_request(32, 32)
            # Set background color via CSS
            accent_box.pack_start(btn, False, False, 0)

        # Wallpaper picker
        wall_label = Gtk.Label(label="Wallpaper:")
        wall_label.get_style_context().add_class("section-label")
        wall_label.set_margin_top(16)
        page.pack_start(wall_label, False, False, 0)

        # Flowbox for wallpaper thumbnails
        flow = Gtk.FlowBox()
        flow.set_max_children_per_line(3)
        flow.set_selection_mode(Gtk.SelectionMode.SINGLE)
        flow.set_margin_top(8)
        page.pack_start(flow, True, True, 0)

        wallpapers = get_wallpaper_list()
        for wp in wallpapers:
            thumb_path = wp.get("thumbnail", "")
            if thumb_path:
                try:
                    pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(thumb_path, 160, 90, True)
                    img = Gtk.Image.new_from_pixbuf(pixbuf)
                except Exception:
                    img = Gtk.Image.new_from_icon_name("image-x-generic", Gtk.IconSize.DIALOG)
            else:
                img = Gtk.Image.new_from_icon_name("image-x-generic", Gtk.IconSize.DIALOG)

            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            card.pack_start(img, False, False, 0)

            lbl = Gtk.Label(label=wp.get("name", wp.get("id")))
            lbl.set_max_width_chars(20)
            card.pack_start(lbl, False, False, 0)

            flow.add(card)

    def _create_drivers_page(self):
        page = WelcomePage("Hardware Drivers", "Install proprietary drivers and firmware for your hardware")
        self.stack.add_named(page, "drivers")

        # Detect hardware
        self.hardware = detect_hardware()
        self.driver_plan = get_driver_plan(self.hardware)

        if not self.driver_plan:
            label = Gtk.Label(label="No additional drivers recommended for your hardware.")
            label.set_line_wrap(True)
            label.set_margin_top(24)
            page.pack_start(label, True, True, 0)
            return

        flow = Gtk.FlowBox()
        flow.set_max_children_per_line(1)
        flow.set_selection_mode(Gtk.SelectionMode.NONE)
        flow.set_margin_top(16)
        page.pack_start(flow, True, True, 0)

        for driver in self.driver_plan:
            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
            card.get_style_context().add_class("driver-card")
            card.set_margin_top(12)
            card.set_margin_bottom(12)
            card.set_margin_start(24)
            card.set_margin_end(24)

            header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
            card.pack_start(header, False, False, 0)

            check = Gtk.CheckButton()
            check.set_active(False)
            check.connect("toggled", self._on_driver_toggled, driver["id"])
            header.pack_start(check, False, False, 0)

            info = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            header.pack_start(info, True, True, 0)

            name_lbl = Gtk.Label(label=driver["name"])
            name_lbl.get_style_context().add_class("card-title")
            name_lbl.set_xalign(0)
            info.pack_start(name_lbl, False, False, 0)

            desc_lbl = Gtk.Label(label=driver["description"])
            desc_lbl.get_style_context().add_class("card-desc")
            desc_lbl.set_xalign(0)
            info.pack_start(desc_lbl, False, False, 0)

            pkgs_lbl = Gtk.Label(label=f"Packages: {', '.join(driver['packages'])}")
            pkgs_lbl.get_style_context().add_class("card-desc")
            pkgs_lbl.set_xalign(0)
            info.pack_start(pkgs_lbl, False, False, 0)

            if driver.get("requires_reboot"):
                reboot_lbl = Gtk.Label(label="⚠ Requires reboot")
                reboot_lbl.get_style_context().add_class("warning-label")
                reboot_lbl.set_xalign(0)
                info.pack_start(reboot_lbl, False, False, 0)

            flow.add(card)

    def _create_apps_page(self):
        page = WelcomePage("More Applications", "Browse and install curated apps from Flathub")
        self.stack.add_named(page, "apps")

        # Ensure Flathub is enabled
        is_flathub_enabled()

        categories = get_app_categories()
        notebook = Gtk.Notebook()
        notebook.set_margin_top(16)
        page.pack_start(notebook, True, True, 0)

        for category in categories:
            cat_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
            cat_box.set_margin_top(12)

            flow = Gtk.FlowBox()
            flow.set_max_children_per_line(3)
            flow.set_selection_mode(Gtk.SelectionMode.NONE)
            cat_box.pack_start(flow, True, True, 0)

            for app_id in category.get("apps", []):
                card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
                card.get_style_context().add_class("app-card")
                card.set_margin_top(12)
                card.set_margin_bottom(12)
                card.set_margin_start(12)
                card.set_margin_end(12)

                # Try to get app icon
                try:
                    img = Gtk.Image.new_from_icon_name(app_id, Gtk.IconSize.DIALOG)
                except Exception:
                    img = Gtk.Image.new_from_icon_name("application-x-executable", Gtk.IconSize.DIALOG)
                card.pack_start(img, False, False, 0)

                name = app_id.split(".")[-1].replace("_", " ").title()
                lbl = Gtk.Label(label=name)
                lbl.set_max_width_chars(20)
                card.pack_start(lbl, False, False, 0)

                btn = Gtk.Button(label="Install")
                btn.connect("clicked", self._on_app_install, app_id)
                card.pack_start(btn, False, False, 0)

                flow.add(card)

            notebook.append_page(cat_box, Gtk.Label(label=category.get("name")))

    def _create_shortcuts_page(self):
        page = WelcomePage("Keyboard Shortcuts", "Windows-to-Aaykra shortcut mapping")
        self.stack.add_named(page, "shortcuts")

        shortcuts = get_shortcut_mappings()
        notes = get_cheatsheet_notes()

        # Create scrollable list
        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        scrolled.set_margin_top(16)
        page.pack_start(scrolled, True, True, 0)

        list_box = Gtk.ListBox()
        list_box.set_selection_mode(Gtk.SelectionMode.NONE)
        scrolled.add(list_box)

        # Group by category
        by_category = {}
        for sc in shortcuts:
            cat = sc.get("category", "Other")
            by_category.setdefault(cat, []).append(sc)

        for cat, items in sorted(by_category.items()):
            # Category header
            header = Gtk.ListBoxRow()
            header.get_style_context().add_class("shortcut-category")
            lbl = Gtk.Label(label=cat)
            lbl.get_style_context().add_class("category-title")
            lbl.set_xalign(0)
            header.add(lbl)
            list_box.add(header)

            for sc in items:
                row = Gtk.ListBoxRow()
                box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
                box.set_margin_top(8)
                box.set_margin_bottom(8)
                box.set_margin_start(24)
                box.set_margin_end(24)

                win_lbl = Gtk.Label(label=sc.get("windows", ""))
                win_lbl.get_style_context().add_class("shortcut-key")
                win_lbl.set_size_request(180, -1)
                box.pack_start(win_lbl, False, False, 0)

                arrow = Gtk.Label(label="→")
                arrow.get_style_context().add_class("shortcut-arrow")
                box.pack_start(arrow, False, False, 0)

                aaykra_lbl = Gtk.Label(label=sc.get("aaykra", ""))
                aaykra_lbl.get_style_context().add_class("shortcut-key")
                aaykra_lbl.set_size_request(180, -1)
                box.pack_start(aaykra_lbl, False, False, 0)

                desc_lbl = Gtk.Label(label=sc.get("description", ""))
                desc_lbl.get_style_context().add_class("shortcut-desc")
                box.pack_start(desc_lbl, True, True, 0)

                row.add(box)
                list_box.add(row)

        # Notes
        if notes:
            sep = Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL)
            sep.set_margin_top(16)
            sep.set_margin_bottom(16)
            list_box.add(sep)

            notes_label = Gtk.Label(label="Notes:")
            notes_label.get_style_context().add_class("category-title")
            notes_label.set_xalign(0)
            list_box.add(notes_label)

            for note in notes:
                row = Gtk.ListBoxRow()
                lbl = Gtk.Label(label=f"• {note}")
                lbl.set_line_wrap(True)
                lbl.set_xalign(0)
                lbl.set_margin_start(24)
                lbl.set_margin_end(24)
                lbl.set_margin_top(4)
                lbl.set_margin_bottom(4)
                row.add(lbl)
                list_box.add(row)

    def _create_finish_page(self):
        page = WelcomePage("You're All Set!", "Aaykra is ready to use. Enjoy your new desktop.")
        self.stack.add_named(page, "finish")

        # Links
        links_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        links_box.set_margin_top(24)
        page.pack_start(links_box, False, False, 0)

        links = [
            ("Documentation & Wiki", get_homepage()),
            ("Report an Issue", get_bug_report_url()),
            ("Discussions", f"{get_homepage()}/discussions"),
        ]

        for label, url in links:
            btn = Gtk.LinkButton.new_with_label(url, label)
            links_box.pack_start(btn, False, False, 0)

        # Finish button
        finish_btn = Gtk.Button(label="Start Using Aaykra")
        finish_btn.get_style_context().add_class("suggested-action")
        finish_btn.set_size_request(200, 48)
        finish_btn.connect("clicked", self._on_finish)
        finish_btn.set_margin_top(32)
        page.pack_start(finish_btn, False, False, 0)

    def _on_page_selected(self, listbox, row):
        if row:
            page_id = None
            for pid, widget in self.page_widgets.items():
                if widget == row:
                    page_id = pid
                    break
            if page_id:
                self.stack.set_visible_child_name(page_id)
                self._update_navigation(page_id)

    def _update_navigation(self, page_id: str):
        page_order = [p[0] for p in self.pages]
        idx = page_order.index(page_id)
        self.current_page = idx

        self.back_btn.set_sensitive(idx > 0)
        if idx == len(page_order) - 1:
            self.next_btn.set_label("Finish")
        else:
            self.next_btn.set_label("Next")

    def _on_back(self, _):
        if self.current_page > 0:
            self.current_page -= 1
            page_id = self.pages[self.current_page][0]
            self.stack.set_visible_child_name(page_id)
            self.page_widgets[page_id].select()
            self._update_navigation(page_id)

    def _on_next(self, _):
        if self.current_page < len(self.pages) - 1:
            self.current_page += 1
            page_id = self.pages[self.current_page][0]
            self.stack.set_visible_child_name(page_id)
            self.page_widgets[page_id].select()
            self._update_navigation(page_id)
        else:
            self._on_finish(_)

    def _on_driver_toggled(self, check, driver_id: str):
        if check.get_active():
            self.selected_drivers.add(driver_id)
        else:
            self.selected_drivers.discard(driver_id)

    def _on_app_install(self, btn, app_id: str):
        btn.set_sensitive(False)
        btn.set_label("Installing...")

        def progress(line):
            pass  # Could show progress

        def done():
            success = install_app(app_id)
            GLib.idle_add(lambda: self._on_install_done(btn, app_id, success))

        import threading
        threading.Thread(target=done, daemon=True).start()

    def _on_install_done(self, btn, app_id: str, success: bool):
        if success:
            btn.set_label("Installed")
            btn.get_style_context().add_class("success")
        else:
            btn.set_label("Failed")
            btn.set_sensitive(True)
            btn.get_style_context().add_class("error")

    def _on_finish(self, _):
        # Mark first-run done
        FIRST_RUN_MARKER.parent.mkdir(parents=True, exist_ok=True)
        FIRST_RUN_MARKER.write_text("1\n", encoding="utf-8")
        self.window.destroy()

    def do_command_line(self, command_line):
        self.activate()
        return 0


def run_welcome() -> int:
    """Run the Welcome application."""
    import gi
    gi.require_version("Gio", "2.0")
    from gi.repository import Gio

    app = WelcomeApp()
    return app.run(sys.argv)


def is_first_run() -> bool:
    """Check if this is the first run for the current user."""
    return not FIRST_RUN_MARKER.exists()