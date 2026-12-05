{ config, ... }:
{
  services.familytree = {
    enable = true;
    dataDir = "/srv/data/private/familytree";
    domain = "rodzina.jarzab.net.pl";
    port = 5050;
    envFile = config.age.secrets.familytree-env.path;
  };
}
