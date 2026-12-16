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
      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [qemu];
      };
      treefmt = import ../treefmt.nix;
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
