{pi-lib, config, ...}: {
  config = pi-lib.mkRpi5 {
    username = "master-pi";
    hostname = "master-host";
    extraModules = [
      config.flake.modules.nixos.kube-master
    ];
  };
}
