{
  description = "Heronite game launcher for NixOS, following the latest commit";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Latest commit on Heronite's main branch. `nix flake update` moves it.
    heronite-src = {
      url = "github:RafaelGoulartB/Heronite";
      flake = false;
    };
  };

  outputs =
    { self, nixpkgs, heronite-src }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      mkHeroniteUnwrapped =
        p:
        p.callPackage ./package.nix {
          src = heronite-src;
          rev = heronite-src.rev or "dirty";
          lastModifiedDate = heronite-src.lastModifiedDate or "19700101000000";
        };
      # What you install: the app inside an FHS env, so games launch on NixOS
      mkHeronite =
        p:
        p.callPackage ./package-fhs.nix {
          heronite-unwrapped = mkHeroniteUnwrapped p;
        };
    in
    {
      packages.${system} = rec {
        heronite = mkHeronite pkgs; # built from the latest commit, in an FHS env
        heronite-unwrapped = mkHeroniteUnwrapped pkgs;
        heronite-bin = pkgs.callPackage ./package-bin.nix { }; # latest release AppImage
        default = heronite;
      };

      overlays.default = final: prev: {
        heronite = mkHeronite final;
        heronite-bin = final.callPackage ./package-bin.nix { };
      };

      # NixOS module: `programs.heronite.enable = true;`
      nixosModules.default =
        { config, lib, pkgs, ... }:
        let
          cfg = config.programs.heronite;
        in
        {
          options.programs.heronite = {
            enable = lib.mkEnableOption "Heronite game launcher";
            release = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Use the latest release AppImage instead of building the latest commit.";
            };
          };
          config = lib.mkIf cfg.enable {
            environment.systemPackages = [
              (if cfg.release then pkgs.callPackage ./package-bin.nix { } else mkHeronite pkgs)
            ];
          };
        };
    };
}
