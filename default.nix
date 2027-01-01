{ pkgs ? import <nixpkgs> {}, settings ? {}, themes ? {} }:
let
  lib = pkgs.lib;
  defaults = lib.importJSON ./default/settings.json;
  palettes = (lib.importJSON ./default/themes.json) // themes;
  config = lib.recursiveUpdate defaults settings;
  tools = with pkgs; [
    bash coreutils fontconfig imagemagick findutils gawk gnused procps curl
    systemd brightnessctl networkmanager cava
  ];
in
assert builtins.hasAttr config.theme palettes;
pkgs.stdenvNoCC.mkDerivation {
  pname = "omarchy-panel";
  version = "0.2.0";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./shell ./lock ./default ./bin ];
  };
  nativeBuildInputs = [ pkgs.makeWrapper ];
  dontBuild = true;
  installPhase = ''
    dir="$out/share/omarchy"
    mkdir -p "$out/bin" "$dir"
    cp -r shell lock default bin "$dir/"
    ln -s ${pkgs.nerd-fonts.symbols-only}/share/fonts/truetype/NerdFonts/Symbols/SymbolsNerdFont-Regular.ttf "$dir/default/symbols.ttf"
    cp ${pkgs.writeText "settings.json" (builtins.toJSON config)} "$dir/default/settings.json"
    cp ${pkgs.writeText "themes.json" (builtins.toJSON palettes)} "$dir/default/themes.json"
    patchShebangs "$dir/bin"
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/omarchy-panel" \
      --set OMARCHY_PATH "$dir" \
      --prefix PATH : "$dir/bin:${lib.makeBinPath tools}" \
      --run 'mkdir -p "''${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-panel"' \
      --add-flags "-n -p $dir/shell"
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/omarchy-panel-ctl" \
      --add-flags "-p $dir/shell ipc call panel"
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/omarchy-lock" \
      --set OMARCHY_PATH "$dir" \
      --prefix PATH : "${pkgs.systemd}/bin" \
      --add-flags "-n -p $dir/lock"
    for page in launcher settings; do
      makeWrapper "$out/bin/omarchy-panel-ctl" "$out/bin/omarchy-$page" --add-flags "toggle $page"
    done
  '';
}
