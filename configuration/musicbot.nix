{ config, ... }: {
  services.musicbot = {
    enable = true;
    discordTokenPath = config.age.secrets.musicbot.path;
    audioDirectory = "/srv/data/public/musicbotaudio";
  };

  systemd.services.musicbot = {
    unitConfig.RequiresMountsFor = [ "/srv/data" ];
    bindsTo = [ "srv-data.mount" ];
  };
}
