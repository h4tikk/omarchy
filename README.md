# Omarchy Panel

Standalone Wayland panel extracted from Omarchy (quattro, 79f3a4a). Requires Quickshell and a Wayland compositor with layer-shell. The active window title and window picker depend on foreign-toplevel support. The tray uses StatusNotifierItem.

## NixOS

Add the package to your existing NixOS configuration using the local checkout path.

```nix
environment.systemPackages = [
  (import /path/to/omarchy-panel { inherit pkgs; })
];
```

Run `omarchy-panel` inside a Wayland session. Autostart is left to the session. Running a second panel may reserve screen space twice.

## Development

- Edit the layout and clock in `shell/shell.qml`.
- The original panel implementation lives in `shell/plugins/bar/Bar.qml`.
- Run `node test.cjs` to test layout and tray logic.
- Build with `nix-build -I nixpkgs=/path/to/nixpkgs`.
