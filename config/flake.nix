{inputs, ...}: {
  imports = [
    inputs.flake-parts.flakeModules.modules
    inputs.treefmt-nix.flakeModule
  ];
  systems = import inputs.systems;
  perSystem = {pkgs, ...}: {
    devShells.default = pkgs.mkShellNoCC {
      packages = with pkgs; [qemu];
    };
    treefmt = import ../treefmt.nix;
  };
}
