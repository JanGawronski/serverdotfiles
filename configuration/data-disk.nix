{
  fileSystems."/srv/data" = {
    device = "/dev/disk/by-label/data";
    fsType = "btrfs";
    options = [
      "nofail"
      "x-systemd.device-timeout=60s"
    ];
  };
}
