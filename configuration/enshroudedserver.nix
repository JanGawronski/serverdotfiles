{ pkgs, ... }:
{
  users.groups.enshrouded = { };

  users.users.enshrouded = {
    isSystemUser = true;
    group = "enshrouded";
    home = "/var/lib/enshrouded";
    createHome = true;
  };

  systemd.services.enshroudedserver = {
    description = "Enshrouded Dedicated Server";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    environment = {
      HOME = "/var/lib/enshrouded";
      WINEPREFIX = "/var/lib/enshrouded/server/.wineprefix";
      WINEDLLOVERRIDES = "winmm=n,b;OnlineFix64=n,b";
    };
    serviceConfig = {
      Type = "simple";
      User = "enshrouded";
      Group = "enshrouded";
      WorkingDirectory = "/var/lib/enshrouded/server";
      ExecStart = "${pkgs.wineWow64Packages.stable}/bin/wine enshrouded_server.exe";
      Restart = "always";
      RestartSec = "10s";

      # Opsec / hardening
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      ReadWritePaths = [ "/var/lib/enshrouded" ];
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = true;
    };
  };
}
