{ config, lib, pkgs, ... }:
let
  cfg = config.programs.omarchy-panel;
  package = import ../default.nix { inherit pkgs; inherit (cfg) settings themes; };
in {
  options.programs.omarchy-panel = {
    enable = lib.mkEnableOption "Omarchy Wayland panel";
    settings = lib.mkOption {
      type = (pkgs.formats.json {}).type;
      default = {};
      description = "Overrides for default/settings.json.";
    };
    themes = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
      default = {};
      description = "Named palettes containing background, foreground and accent.";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ package ];
    security.pam.services.omarchy-lock = {};
    systemd.user.services.omarchy-screen-lock = {
      description = "Quickshell session lock";
      partOf = [ "graphical-session.target" ];
      restartIfChanged = false;
      serviceConfig = {
        Type = "notify";
        NotifyAccess = "all";
        TimeoutStartSec = "infinity";
        ExecStart = "${package}/bin/omarchy-lock";
        Restart = "on-failure";
        RestartSec = 1;
        UMask = "0077";
      };
    };
  };
}
