{
  inputs,
  lib,
  ...
}: {
  imports = [
    inputs.flake-parts.flakeModules.modules
    inputs.treefmt-nix.flakeModule
  ];
  config = {
    systems = import inputs.systems;
    perSystem = {pkgs, ...}: {
      treefmt = import ../treefmt.nix;
      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [(python3.withPackages (ps: with ps; [scapy]))];
      };
    };
  };

  options.flake = {
    kernel = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      description = "Configuration's kernels";
    };
    images = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      description = "Configuration's images";
    };
    initrd = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      description = "Configuration's initrd";
    };
  };
}
