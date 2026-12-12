{
  services.btrbk.sshAccess = [
    {
      key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPrQt30qeGLolpX7FeLyYI9oWr9SZr6jVcG7H0H6nBM0 Btrfs backup";
      roles = [
        "source"
        "info"
        "delete"
      ];
      extraArgs = [
        "--restrict-path"
        "/srv/data"
      ];
    }
  ];
}
