{ pkgs ? import <nixpkgs> {}, theme ? "Ink", themes ? {}, wallpaper ? null, session ? [] }:
let
  palettes = (pkgs.lib.importJSON ../default/themes.json) // themes;
  image = if wallpaper == null then "" else "file://${wallpaper}";
in
assert builtins.hasAttr theme palettes;
pkgs.runCommand "omarchy-greeter" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
  dir="$out/share/omarchy-greeter"
  mkdir -p "$dir/default" "$dir/greeter" "$out/bin"
  cp ${./shell.qml} "$dir/greeter/shell.qml"
  cp ${pkgs.writeText "themes.json" (builtins.toJSON palettes)} "$dir/default/themes.json"
  makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/omarchy-greeter" \
    --set QT_WAYLAND_DISABLE_WINDOWDECORATION 1 \
    --set QT_LOGGING_RULES "quickshell.service.greetd.debug=false" \
    --set OMARCHY_PATH "$dir" \
    --set PANEL_THEME ${pkgs.lib.escapeShellArg theme} \
    --set PANEL_GREETER_IMAGE ${pkgs.lib.escapeShellArg image} \
    --set PANEL_SESSION ${pkgs.lib.escapeShellArg (builtins.toJSON session)} \
    --add-flags "-n -p $dir/greeter"
''
