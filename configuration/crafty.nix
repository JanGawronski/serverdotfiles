{ ... }: {
  virtualisation.docker.enable = true;

  virtualisation.oci-containers = {
    backend = "docker";
    containers.crafty_container = {
      image = "registry.gitlab.com/crafty-controller/crafty-4:latest";
      autoStart = true;
      ports = [
        "127.0.0.1:8443:8443"
        "25565-25569:25565-25569/tcp"
      ];
      environment.TZ = "Europe/Warsaw";
      volumes = [
        "/srv/crafty/backups:/crafty/backups"
        "/srv/crafty/logs:/crafty/logs"
        "/srv/crafty/servers:/crafty/servers"
        "/srv/crafty/config:/crafty/app/config"
        "/srv/crafty/import:/crafty/import"
      ];
    };
  };

  services.nginx.virtualHosts."minecraft.jarzab.net.pl" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "https://127.0.0.1:8443";
      proxyWebsockets = true;
    };
  };
}
