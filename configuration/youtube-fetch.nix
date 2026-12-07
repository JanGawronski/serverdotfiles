{ pkgs, ... }:
let
  python = pkgs.python3.withPackages (ps: [ ps.yt-dlp ]);
in
{
  systemd.services.youtube-fetch = {
    description = "Fetch new YouTube videos";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.ffmpeg-full ];

    serviceConfig = {
      Type = "oneshot";
      User = "user";
      WorkingDirectory = "/srv/data/private/user/youtube";
      Environment = "HOME=/home/user";
      ExecStart = "${python}/bin/python /srv/data/private/user/youtube/fetch-new.py --no-cookies";
      Nice = 19;
      CPUQuota = "100%";
    };
  };

  systemd.timers.youtube-fetch = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 03:00:00";
      Persistent = true;
    };
  };
}
