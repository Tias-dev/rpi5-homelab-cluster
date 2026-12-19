{
  pi-lib,
  config,
  ...
}: {
  config = pi-lib.mkRpi5 {
    username = "slave-pi";
    hostname = "slave-host";
    addSdImage = false;
    extraModules = [
      config.flake.modules.nixos.kube-slave
      {
        master-node-address = "192.168.8.145";
        netboot.enable = true;
      }
    ];
  };
}
