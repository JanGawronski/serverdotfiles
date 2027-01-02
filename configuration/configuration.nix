{ config, pkgs, ... }: {
  imports = [
    ./agenix.nix
    ./bootloader.nix
    ./btrbk.nix
    ./dconf.nix
    ./dynamiclinking.nix
    ./emergency-mode.nix
    ./experimental.nix
    ./firewall.nix
    ./fish.nix
    ./fonts.nix
    ./hardware-configuration.nix
    ./hostname.nix
    ./kernel.nix
    ./keymap.nix
    ./matrix.nix
    ./musicbot.nix
    ./mcp.nix
    ./networking.nix
    ./nextcloud.nix
    ./filegator.nix
    ./home-assistant.nix
    ./immich.nix
    ./crafty.nix
    ./data-disk.nix
    ./family-tree-website.nix
    ./pamsshd.nix
    ./quartus.nix
    ./root.nix
    ./rtkit.nix
    ./samba.nix
    ./ssh.nix
    ./stateversion.nix
    ./timezone.nix
    ./tor.nix
    ./unfree.nix
    ./user.nix
    ./vim.nix
    ./enshroudedserver.nix
    ./youtube-fetch.nix
    ./zoxide.nix
  ];

  environment.systemPackages = (import ./packages.nix { inherit pkgs; }).basePackages;
}
