{
  self,
  inputs,
  ...
}: let
  inherit (inputs) deploy-rs;
in {
  config.flake = {
    checks = builtins.mapAttrs (system: deployLib: deployLib.deployChecks self.deploy) deploy-rs.lib;

    deploy = {
      nodes = {
        "master-host-lan" = {
          hostname = "192.168.8.146";
          profiles = {
            system = {
              user = "root";
              sshUser = "master-host";
              path = deploy-rs.lib."aarch64-linux".activate.nixos self.nixosConfigurations.master-host;
            };
          };
        };
      };
    };

    # deploy utility
    modules.homeManager.deploy = {system, ...}: {
      home.packages = [inputs.deploy-rs.packages.${system}.default];
    };
  };
}
