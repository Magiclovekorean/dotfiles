{
  description = "My NixOS flake";

  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland";
    };

    zen-browser = {
      url = "github:Magiclovekorean/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tmux-project-switcher = {
      url = "github:Magiclovekorean/tmux-project-switcher";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dlai-mcp = {
      url = "github:WilliamAxelC/deeplearning.ai-MCP-Server";
      flake = false;
    };

    workmux = {
      url = "github:raine/workmux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    strata = {
      url = "github:Magiclovekorean/strata-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    zen-browser,
    hyprland,
    tmux-project-switcher,
    spicetify-nix,
    dlai-mcp,
    workmux,
    strata,
    hex,
    ...
  }: let
    lib = nixpkgs.lib;

    # Override workmux to disable tests (upstream flaky test fails on current nixpkgs)
    workmuxNoTests =
      workmux
      // {
        packages =
          lib.mapAttrs (
            _system: pkgs:
              pkgs
              // {
                default = pkgs.default.overrideAttrs (old: {doCheck = false;});
              }
          )
          workmux.packages;
      };

    mkHost = host: let
      username = lib.trim (builtins.readFile ./hosts/${host}/username);

      gitName = lib.trim (builtins.readFile ./hosts/${host}/git-name);
      gitEmail = lib.trim (builtins.readFile ./hosts/${host}/git-email);
    in
      nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";

        specialArgs = {
          inherit zen-browser hyprland tmux-project-switcher workmuxNoTests strata hex dlai-mcp;
          workmux = workmuxNoTests;
          inherit username gitName gitEmail;
        };

        modules = [
          ./hosts/${host}/configuration.nix
          ./configuration.nix

          home-manager.nixosModules.home-manager

          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;

              sharedModules = [
                spicetify-nix.homeManagerModules.default
                hex.homeManagerModules.default
              ];

              extraSpecialArgs = {
                inherit zen-browser tmux-project-switcher spicetify-nix workmuxNoTests strata hex dlai-mcp;
                workmux = workmuxNoTests;
                inherit username gitName gitEmail;
              };

              users.${username} = import ./home.nix;

              overwriteBackup = false;
              backupFileExtension = "backup";
            };
          }
        ];
      };
    hosts = builtins.attrNames (
      lib.filterAttrs (
        name: type:
          type == "directory" && name != "example"
      ) (builtins.readDir ./hosts)
    );
  in {
    nixosConfigurations = nixpkgs.lib.genAttrs hosts mkHost;
  };
}
