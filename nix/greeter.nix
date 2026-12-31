{ config, lib, pkgs, ... }:
let
  cfg = config.services.omarchy-greeter;
  package = import ../greeter { inherit pkgs; inherit (cfg) theme themes wallpaper session; };
in {
  options.services.omarchy-greeter = {
    enable = lib.mkEnableOption "Standalone Omarchy greeter for greetd";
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
      command = "${pkgs.cage}/bin/cage -- ${package}/bin/omarchy-greeter";
    };
  };
}
