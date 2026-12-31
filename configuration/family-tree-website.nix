{ config, ... }: {
  services.familytree = {
    enable = true;
    dataDir = "/srv/data/private/familytree";
    domain = "rodzina.jarzab.net.pl";
    port = 5050;
    secretKeyFile = config.age.secrets.familytree-jwt.path;
  };

  systemd.services.familytreewebsite = {
    unitConfig.RequiresMountsFor = [ "/srv/data" ];
    bindsTo = [ "srv-data.mount" ];
  };
}
