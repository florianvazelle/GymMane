{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.gymmane;
in
{
  options.services.gymmane = {
    enable = lib.mkEnableOption "GymMane, the self-hosted GymMane web app";
    package = lib.mkPackageOption pkgs "gymmane" { };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port to listen on.";
    };
    host = lib.mkOption {
      type = lib.types.str;
      default = "0.0.0.0";
      description = "Address to bind. `127.0.0.1` when it sits behind a reverse proxy.";
    };
    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open the port in the firewall.";
    };
    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = "/run/secrets/gymmane.env";
      description = ''
        File with more settings, such as `GYMMANE_PASSWORD=...`, kept out of the Nix store.
        See SELFHOST.md for every setting.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.gymmane = {
      isSystemUser = true;
      group = "gymmane";
    };
    users.groups.gymmane = { };

    systemd.services.gymmane = {
      description = "GymMane";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      environment = {
        GYMMANE_PORT = toString cfg.port;
        GYMMANE_HOST = cfg.host;
        GYMMANE_DATA = "/var/lib/gymmane";
      };
      serviceConfig = {
        ExecStart = lib.getExe cfg.package;
        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;
        User = "gymmane";
        Group = "gymmane";
        StateDirectory = "gymmane";
        Restart = "on-failure";
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
      };
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
  };
}
