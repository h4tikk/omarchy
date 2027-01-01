{ config, lib, pkgs, ... }:
let
  cfg = config.services.omarchy-greeter;
  package = import ../greeter { inherit pkgs; inherit (cfg) theme themes wallpaper session; };
  sway = pkgs.sway-unwrapped;
  start = pkgs.writeShellScript "omarchy-login" ''
    msg=${sway}/bin/swaymsg
    trap '"$msg" exit' EXIT
    mapfile -t outputs < <("$msg" -r -t get_outputs | ${pkgs.jq}/bin/jq -r '.[] | select(.active) | .name')
    primary=${lib.escapeShellArg cfg.output}
    if [[ " ''${outputs[*]} " != *" $primary "* ]]; then
      primary="''${outputs[0]}"
    fi
    if [[ -n $primary ]] && "$msg" "focus output $primary"; then
      for output in "''${outputs[@]}"; do
        if [[ $output != "$primary" ]]; then
          "$msg" "output $output disable"
        fi
      done
    fi
    "$msg" workspace number 1
    ${package}/bin/omarchy-greeter
  '';
  kiosk = pkgs.writeText "omarchy-login.conf" ''
    default_border none
    focus_follows_mouse no
    for_window [app_id="^org[.]quickshell$"] focus
    xwayland disable
    exec ${start}
  '';
in {
  options.services.omarchy-greeter = {
    enable = lib.mkEnableOption "Standalone Omarchy greeter for greetd";
    output = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[a-zA-Z0-9._-]+");
      default = null;
      description = "Preferred login display. Fall back to the first active output when absent.";
    };
    theme = lib.mkOption { type = lib.types.str; default = "Ink"; };
    themes = lib.mkOption { type = lib.types.attrsOf (lib.types.attrsOf lib.types.str); default = {}; };
    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Public image copied to the Nix store for the login screen.";
    };
    session = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Absolute executable path and arguments for the authenticated session.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [{
      assertion = cfg.session != [] && lib.hasPrefix "/" (builtins.head cfg.session);
      message = "Set services.omarchy-greeter.session to an absolute session command.";
    }];
    services.greetd.enable = true;
    services.greetd.settings.default_session = {
      user = "greeter";
      command = if cfg.output == null then
        "${pkgs.cage}/bin/cage -- ${package}/bin/omarchy-greeter"
      else
        "${sway}/bin/sway --unsupported-gpu -c ${kiosk}";
    };
  };
}
