{
  description = "My NixOS flake";

  # Binary caches: t3code (from rodeyseijkens/t3code-nix) and llm-agents
  # (numtide/llm-agents.nix — pre-built from cache.numtide.com; follows would
  # break the cache).
  nixConfig = {
    extra-substituters = ["https://cache.numtide.com" "https://nix-t3code.cachix.org"];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "nix-t3code.cachix.org-1:3mn7I8R+lGi6NZfsVJl17eCOBOm0ukA79cGtuzUDqo8="
    ];
  };

  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixos-unstable";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      # no-follows on nixpkgs: this flake ships its own nixpkgs-unstable pin and
      # pre-built binaries from cache.numtide.com; follows would break the cache.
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

    workmux = {
      url = "github:raine/workmux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    t3code-nix = {
      url = "github:rodeyseijkens/t3code-nix";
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
    workmux,
    hex,
    t3code-nix,
    llm-agents,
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
          inherit zen-browser hyprland tmux-project-switcher workmuxNoTests hex t3code-nix llm-agents;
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
                inherit zen-browser tmux-project-switcher spicetify-nix workmuxNoTests hex t3code-nix llm-agents;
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
