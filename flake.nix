{
  description = "thomass-macbook-pro: nix-darwin + home-manager + Homebrew";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Pinned Homebrew taps, managed declaratively
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-felixkratz = {
      url = "github:FelixKratz/homebrew-formulae";
      flake = false;
    };
    homebrew-nikitabobko = {
      url = "github:nikitabobko/homebrew-tap";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      home-manager,
      nix-homebrew,
      homebrew-core,
      homebrew-cask,
      homebrew-felixkratz,
      homebrew-nikitabobko,
    }:
    let
      username = "thomaslucking";
      system = "aarch64-darwin";
    in
    {
      darwinConfigurations."thomass-macbook-pro" = nix-darwin.lib.darwinSystem {
        inherit system;

        modules = [
          # ---- System-level (nix-darwin) ----
          {
            nixpkgs.hostPlatform = system;
            nix.settings.experimental-features = [
              "nix-command"
              "flakes"
            ];
            system.stateVersion = 6;
            system.primaryUser = username;
            users.users.${username}.home = "/Users/${username}";
            programs.fish.enable = true; # registers fish as a login shell
          }

          # ---- Homebrew (casks and formulae that Nix does not manage well on macOS) ----
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              enable = true;
              enableRosetta = false;
              user = username;
              # Adopt the existing Homebrew install instead of failing on it
              autoMigrate = true;
              mutableTaps = false;
              taps = {
                "homebrew/homebrew-core" = homebrew-core;
                "homebrew/homebrew-cask" = homebrew-cask;
                "felixkratz/homebrew-formulae" = homebrew-felixkratz;
                "nikitabobko/homebrew-tap" = homebrew-nikitabobko;
              };
            };
          }
          {
            homebrew = {
              enable = true;
              # "none" = never uninstall anything not listed here. Switch to "zap" only after a dry run.
              onActivation = {
                autoUpdate = false;
                upgrade = false;
                cleanup = "none";
              };
              taps = [
                "felixkratz/formulae"
                "nikitabobko/tap"
              ];

              # Top-level formulae only. Transitive deps install on their own.
              brews = [
                "felixkratz/formulae/sketchybar"
                "borders"
                "gh"
                "jj"
                "uv"
                "helix"
                "zellij"
                "btop"
              ];

              casks = [
                "nikitabobko/tap/aerospace"
                "kitty"
                "ghostty"
                "font-jetbrains-mono-nerd-font"
                "font-meslo-lg-nerd-font"
                "font-fira-code-nerd-font"
              ];
            };
          }

          # ---- User-level (home-manager) ----
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              users.${username} = import ./home.nix;
            };
          }
        ];
      };
    };
}
