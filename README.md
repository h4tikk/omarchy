# Omarchy Panel

A standalone Quickshell panel for Wayland with a separate application launcher, panel settings and an optional greetd greeter. Derived from Omarchy at 79f3a4a.

## Run

Build with `nix-build` using a local nixpkgs, then run `./result/bin/omarchy-panel` inside a Wayland session with layer-shell. Start the panel once from the session. A second panel or notification daemon can compete for screen space or the notifications bus name.

| Command | Action |
| --- | --- |
| `omarchy-launcher` | Toggle installed applications only. Search by name, ID, generic name or keywords. Use arrows, Enter or a click. Escape closes it. |
| `omarchy-settings` | Edit the palette, edge, size, transparency, widget placement and wallpaper |
| `omarchy-panel-ctl toggle control` | Open system and media controls |
| `omarchy-panel-ctl toggle audio` | Adjust output and microphone volume and select an output device |
| `omarchy-panel-ctl toggle network` | Manage Wi-Fi, Bluetooth and VPN connections |
| `omarchy-panel-ctl toggle clock` | Calendar and optional weather |
| `omarchy-panel-ctl toggle notifications` | Recent notifications and do-not-disturb |
| `omarchy-panel-ctl toggle power` | Power actions, each requiring a second click |
| `omarchy-panel-ctl close` | Close the current panel window |

Commands use the running panel's IPC endpoint. Use executables from the same package build as the running panel. For Umbriel an example shortcut in the existing bindings section is `"Mod+Space" = { action = "spawn omarchy-launcher", repeat = false }`.

The launcher uses Quickshell DesktopEntries. It does not interpret typed shell commands. Application history stores up to 30 desktop IDs. The active application icon requires foreign-toplevel support. Right or middle click on the icon closes that window. Workspaces and the keyboard layout appear on Umbriel where the compositor exposes them via its event stream.

## Bar widgets

Choose a continuous background, separate modules or a transparent panel in Appearance. The radius slider affects the bar, its modules and the active workspace. In the Widgets tab, click ↑ on a tile to share its background with the previous widget in the same column. Click again to separate them. The launcher, menus and settings follow the same radius. Set it to zero for square corners.

The media widget shows the current MPRIS artist and title. Left-click to pause or resume and right-click for track details and playback controls. The CAVA widget uses one shared spectrum for all monitors via PulseAudio or PipeWire's PulseAudio server. Remove the widget to stop the analyzer. The panel uses its own [CAVA configuration](default/cava.conf).

## Session lock

The NixOS panel module installs a separate Quickshell locker and the omarchy-lock PAM service. Bind `systemctl --user start omarchy-screen-lock.service` to a shortcut and the before-sleep hook. The service reports readiness once the compositor confirms the session lock. It requires the Wayland ext-session-lock protocol. It uses the panel wallpaper with blur and a solid fallback. Restarting the panel leaves the locker running.

## Settings

Edit [default/settings.json](default/settings.json) for the initial layout. In the settings window, start, center and end are relative to the panel edge. Drag a tile into the left, center or right column. The insertion line shows its new position. Click × to hide a tile and drag it back from the hidden list to restore it. Settings persist in `$XDG_STATE_HOME/omarchy-panel/state.json` (normally `~/.local/state/omarchy-panel/state.json`). Resetting the panel restores the configured theme and bar without clearing the wallpaper or history.

The settings UI is in [shell/settings/PanelSettings.qml](shell/settings/PanelSettings.qml). The palette applies to the panel and its own windows. Wallpaper selection draws a background layer on all outputs. It does not edit GTK, Qt, terminal, compositor or other desktop configuration. Leave wallpaper empty when another shell manages the background.

Import [nix/panel.nix](nix/panel.nix) in a NixOS configuration. The module installs commands without adding an autostart entry.

```nix
programs.omarchy-panel = {
  enable = true;
  settings = {
    theme = "Forest";
    wallpaperDir = "~/Pictures/Wallpapers";
    bar.height = 34;
    notifications = false;
  };
};
```

[default/themes.json](default/themes.json) contains the built-in palettes. Add a named palette through `programs.omarchy-panel.themes` with six-digit hex values for `background`, `foreground` and `accent`. Saved UI choices override defaults. Settings supplied through Nix are public store data.

PipeWire, UPower, BlueZ, NetworkManager, MPRIS and a hardware backlight enable their respective controls. The network controls list known wireless networks and NetworkManager VPN/WireGuard profiles. Ethernet takes precedence over Wi-Fi. The Wi-Fi icon shows four signal levels and the tooltip shows the network name and strength. Resource readings are snapshots, including NVIDIA utilization when nvidia-smi is present. Weather is disabled by default. Setting `weatherLocation` sends that location to wttr.in when opening the calendar. Notification history holds up to 50 text entries in memory only.

## Greeter

[greeter/](greeter/) builds separately with `nix-build greeter`. Running `omarchy-greeter` without greetd shows a read-only preview. The [NixOS module](nix/greeter.nix) is optional. It requires an explicit session command. The default compositor is Cage. Setting `output` uses a dedicated Sway configuration to keep only the chosen output active during login. If it is absent, the first active display is used. Use it only when switching to greetd as the display manager.

```nix
services.omarchy-greeter = {
  enable = true;
  output = "DP-1";
  session = [ "/run/current-system/sw/bin/start-umbriel" ];
  theme = "Ink";
};
```

The greeter shares the built-in palette definitions. It takes its own optional public wallpaper and theme from Nix and never reads a user's private preferences. Authentication is delegated to greetd. The chosen session executable must exist on the target system.

## Development

Run `node test.cjs` for layout, search and tray logic. The entry point is [shell/shell.qml](shell/shell.qml). [Launcher.qml](shell/Launcher.qml) contains only application search and selection. [Dashboard.qml](shell/Dashboard.qml) hosts the other pages.
