{
  description = "Personal dotfiles for WSL (standalone Home Manager) and NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, nix-index-database, ... }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgsFor = system: nixpkgs.legacyPackages.${system};

      # Reusable Home Manager module (consumed directly by TheFurnace/nixos
      # and by the standalone WSL configurations below).
      homeModule = import ./modules/home {
        inherit self nix-index-database;
      };

      mkWslHome = { system ? "x86_64-linux", mutable ? false, extraModules ? [ ] }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor system;
          modules = [
            homeModule
            {
              targets.genericLinux.enable = true;

              dotfiles = {
                enable = true;
                username = "ferndq";
                homeDirectory = "/home/ferndq";
                inherit mutable;
                localPath = nixpkgs.lib.optionalString mutable "/home/ferndq/dotfiles";
                features.desktop.enable = false;
              };

              home.stateVersion = "25.11";
            }
          ] ++ extraModules;
        };
    in
    {
      # Consumed by TheFurnace/nixos (laptop) and any other NixOS/HM flakes.
      homeManagerModules.default = homeModule;

      # Direct WSL standalone configurations:
      #   home-manager switch --flake github:TheFurnace/dotfiles
      #   home-manager switch --flake ~/dotfiles#ferndq-dev
      homeConfigurations = {
        ferndq = mkWslHome { };
        ferndq-dev = mkWslHome { mutable = true; };
      };

      checks = forAllSystems (system:
        import ./modules/checks.nix {
          inherit home-manager homeModule mkWslHome;
          pkgs = pkgsFor system;
        });

      devShells = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.alejandra
              pkgs.nixd
            ];
          };
        });

      formatter = forAllSystems (system: (pkgsFor system).alejandra);
    };
}
