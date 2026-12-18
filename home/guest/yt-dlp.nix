{
  programs.yt-dlp = {
    enable = true;
    settings = {
      audio-format = "mp3";
      audio-quality = 0;
      sponsorblock-remove = "all";
      embed-thumbnail = true;
      embed-metadata = true;
      output = "%(title)s.%(ext)s";
    };
  };
}
