{
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix.url = "github:ryantm/agenix";

    musicbot = {
      url = "github:JanGawronski/musicbot";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    family-tree.url = "github:MATMANOFFICIAL/Drzewo-Rodziny";

    quartus.url = "github:jangawronski/quartus-prime-pro-flake";
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      agenix,
      musicbot,
      family-tree,
      quartus,
      ...
    }:
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree.override {
        settings.formatter.nixfmt.options = [ "--strict" ];
      };

      nixosConfigurations.server = nixpkgs.lib.nixosSystem {
        specialArgs = {
          hostname = "server";
        };
        modules = [
          ./configuration/configuration.nix
          agenix.nixosModules.default
          musicbot.nixosModule
          family-tree.nixosModules.default
          quartus.nixosModules.default
          { environment.systemPackages = [ agenix.packages.x86_64-linux.default ]; }
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              users.user = import ./home/user;
              users.matman = import ./home/matman;
              users.guest = import ./home/guest;
              backupFileExtension = "backup";
            };
          }
        ];
      };
    };
}
